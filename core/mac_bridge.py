"""JSON-lines stdin/stdout bridge for the native macOS SwiftUI app."""

from __future__ import annotations

import asyncio
import json
import os
import sys
from pathlib import Path
from typing import Any, Optional

from core.agent import Agent
from core.setup_wizard import (
    PROVIDER_SPECS,
    has_configured_provider,
    is_placeholder_value,
    read_env_dict,
    upsert_env_vars,
)


def _emit(payload: dict[str, Any]) -> None:
    sys.stdout.write(json.dumps(payload, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def _keys_status(env_path: str | Path = ".env") -> list[dict[str, Any]]:
    file_env = read_env_dict(env_path)
    items: list[dict[str, Any]] = []
    for pid, label, env_var, hint in PROVIDER_SPECS:
        configured = True if env_var is None else not is_placeholder_value(file_env.get(env_var))
        items.append({
            "id": pid,
            "label": label,
            "env_var": env_var or "",
            "hint": hint,
            "configured": configured,
        })
    return items


def build_status_payload(agent: Agent, env_path: str | Path = ".env") -> dict[str, Any]:
    s = agent.status()
    provider = s["provider"]
    try:
        active_model = agent._router.get(provider).default_model
    except Exception:
        active_model = ""
    return {
        "event": "status",
        "provider": provider,
        "model": active_model,
        "providers_loaded": s["providers_loaded"],
        "routing": agent._cfg.get("routing", {}),
        "skills": s["skills"],
        "session_turns": s.get("session_turns", 0),
        "vector_chunks": s.get("vector_chunks", 0),
        "stream": agent._stream,
        "env_configured": has_configured_provider(env_path),
        "provider_specs": _keys_status(env_path),
    }


async def handle_command(
    agent: Agent,
    req: dict[str, Any],
    env_path: str | Path = ".env",
) -> None:
    cmd = req.get("cmd", "")
    req_id = req.get("id")

    try:
        if cmd == "status":
            payload = build_status_payload(agent, env_path=env_path)
            if req_id is not None:
                payload["id"] = req_id
            _emit(payload)
            return

        if cmd == "set_provider":
            provider = str(req["provider"])
            model = req.get("model") or None
            agent.set_provider(provider, model=model)
            payload = build_status_payload(agent, env_path=env_path)
            if req_id is not None:
                payload["id"] = req_id
            _emit(payload)
            return

        if cmd == "set_task":
            task = str(req["task"])
            routing = agent._cfg.get("routing", {})
            if task not in routing:
                raise ValueError(f"Unknown task '{task}'")
            agent.set_provider(routing[task])
            payload = build_status_payload(agent, env_path=env_path)
            if req_id is not None:
                payload["id"] = req_id
            _emit(payload)
            return

        if cmd == "save_settings":
            updates: dict[str, str] = {}
            default_provider = str(req.get("default_provider") or "").strip()
            if default_provider:
                updates["DEFAULT_PROVIDER"] = default_provider
            for k, v in (req.get("keys") or {}).items():
                val = str(v).strip()
                if val:
                    updates[str(k)] = val
            if updates:
                upsert_env_vars(updates, env_path=env_path)
                for k, v in updates.items():
                    os.environ[k] = v
            if "stream" in req:
                agent._stream = bool(req["stream"])
            agent.reload_router(provider=default_provider or None)
            payload = build_status_payload(agent, env_path=env_path)
            payload["saved"] = True
            if req_id is not None:
                payload["id"] = req_id
            _emit(payload)
            return

        if cmd == "clear_session":
            agent.clear_session()
            payload = build_status_payload(agent, env_path=env_path)
            if req_id is not None:
                payload["id"] = req_id
            _emit(payload)
            return

        if cmd == "reset_memory":
            agent.reset()
            payload = build_status_payload(agent, env_path=env_path)
            if req_id is not None:
                payload["id"] = req_id
            _emit(payload)
            return

        if cmd == "run_skill":
            skill_name = str(req.get("skill", "")).strip()
            args = dict(req.get("args") or {})
            res = await agent._registry.call(skill_name, args)
            _emit({
                "event": "skill_result",
                "id": req_id,
                "skill": skill_name,
                "success": res.success,
                "output": str(res.output if res.success else (res.error or "Failed")),
                "latency_ms": round(res.latency_ms, 1),
            })
            return

        if cmd == "chat":
            message = str(req.get("message", "")).strip()
            image: Optional[str] = req.get("image") or None
            if not message and not image:
                raise ValueError("Empty message")

            def _on_token(delta: str) -> None:
                _emit({"event": "token", "id": req_id, "delta": delta})

            result = await agent.run(
                user_input=message or "Describe this image.",
                image=image,
                stream=agent._stream if not image else False,
                on_token=_on_token if (agent._stream and not image) else None,
            )
            _emit({
                "event": "done",
                "id": req_id,
                "reply": result.reply,
                "provider": result.provider,
                "model": result.model,
                "tool_calls": [tc.get("tool", "") for tc in result.tool_calls],
                "latency_ms": round(result.latency_ms, 1),
                "input_tokens": result.input_tokens,
                "output_tokens": result.output_tokens,
                "was_streamed": result.was_streamed,
            })
            return

        if cmd == "bench":
            from LLM_Gateway.provider_router import BaseAdapter, Message, ProviderResponse

            sim = bool(req.get("sim", True))
            prompt = str(req.get("prompt") or "Explain threads vs asyncio in one sentence.")
            targets = [p for p in ("gemini", "openai", "anthropic", "groq") if p in agent.providers]

            async def _probe(name: str) -> dict[str, Any]:
                if sim:
                    idx = targets.index(name)
                    await asyncio.sleep(0.015 * (idx + 1))
                    return {
                        "provider": name,
                        "model": f"{name}-sim",
                        "latency_ms": round(15.0 * (idx + 1), 1),
                        "tokens": "16/22",
                        "status": "OK",
                    }
                try:
                    resp: ProviderResponse = await agent._router.get(name).chat(
                        [Message(role="user", content=prompt)], stream=False
                    )
                    return {
                        "provider": name,
                        "model": resp.model,
                        "latency_ms": round(resp.latency_ms, 1),
                        "tokens": f"{resp.input_tokens}/{resp.output_tokens}",
                        "status": "OK",
                    }
                except Exception as e:
                    return {
                        "provider": name,
                        "model": "-",
                        "latency_ms": 0.0,
                        "tokens": "-",
                        "status": f"ERR: {str(e)[:60]}",
                    }

            rows = await asyncio.gather(*(_probe(n) for n in targets))
            _emit({"event": "bench", "id": req_id, "rows": rows})
            return

        raise ValueError(f"Unknown command: {cmd}")
    except Exception as e:
        _emit({"event": "error", "id": req_id, "error": str(e)})


async def run_bridge_loop(config_path: str = "config.yaml", env_path: str = ".env") -> None:
    """Read newline-delimited JSON commands from stdin and emit JSON events on stdout."""
    agent = Agent(config_path=config_path)
    _emit(build_status_payload(agent, env_path=env_path))

    loop = asyncio.get_running_loop()
    while True:
        line = await loop.run_in_executor(None, sys.stdin.readline)
        if not line:
            break
        raw = line.strip()
        if not raw:
            continue
        try:
            req = json.loads(raw)
        except json.JSONDecodeError as e:
            _emit({"event": "error", "error": f"Invalid JSON: {e}"})
            continue
        await handle_command(agent, req, env_path=env_path)
