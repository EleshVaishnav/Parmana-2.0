"""Parmana — Markdown Skill Loader (SKILL.md compatible).

Discovers markdown skill files under ./skill_packs/ (or ~/.parmana/skills):
- `skill_packs/<name>/SKILL.md` and `skill_packs/*.md`
- Frontmatter `run:` defines a parameterized shell command skill registered directly into SkillRegistry.
- Markdown body defines a reusable skill playbook accessible via `get_skill_playbook`.
"""

from __future__ import annotations

import logging
import shlex
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Optional

import yaml

from Skills.mac_actions import run_shell
from Skills.registry import Skill, SkillParam, SkillRegistry, registry

logger = logging.getLogger(__name__)


@dataclass
class MarkdownSkillSpec:
    name: str
    description: str
    instructions: str
    path: Path
    run_template: Optional[str] = None
    params: list[dict[str, Any]] = field(default_factory=list)


def _split_frontmatter(raw: str) -> tuple[dict[str, Any], str]:
    text = raw.lstrip("\ufeff")
    if not text.startswith("---"):
        return {}, raw.strip()
    parts = text.split("\n---", 1)
    if len(parts) != 2:
        return {}, raw.strip()
    fm_text = parts[0][3:].strip()
    body = parts[1].strip()
    try:
        meta = yaml.safe_load(fm_text) or {}
        if not isinstance(meta, dict):
            meta = {}
    except Exception:
        meta = {}
    return meta, body


def discover_md_skills(skills_dir: str | Path = "skill_packs") -> list[MarkdownSkillSpec]:
    dirs = [Path(skills_dir)]
    if str(skills_dir) == "skill_packs":
        user_dir = Path.home() / ".parmana" / "skills"
        if user_dir.exists():
            dirs.append(user_dir)

    candidates: list[Path] = []
    for root in dirs:
        if not root.exists():
            continue
        for child in sorted(root.iterdir()):
            if child.is_dir():
                skill_file = child / "SKILL.md"
                if skill_file.exists():
                    candidates.append(skill_file)
            elif child.is_file() and child.suffix.lower() == ".md":
                candidates.append(child)

    specs: list[MarkdownSkillSpec] = []
    for path in candidates:
        raw = path.read_text(encoding="utf-8", errors="replace")
        meta, body = _split_frontmatter(raw)
        default_name = path.parent.name if path.name.upper() == "SKILL.MD" else path.stem
        name = str(meta.get("name") or default_name).strip().replace("-", "_")
        desc = str(meta.get("description") or f"Markdown skill loaded from {path.name}").strip()
        run_cmd = meta.get("run")
        params_cfg = meta.get("params") or []
        specs.append(
            MarkdownSkillSpec(
                name=name,
                description=desc,
                instructions=body,
                path=path,
                run_template=str(run_cmd).strip() if run_cmd else None,
                params=list(params_cfg) if isinstance(params_cfg, list) else [],
            )
        )
    return specs


def load_md_skills(
    skills_dir: str | Path = "skill_packs",
    target_registry: Optional[SkillRegistry] = None,
) -> list[MarkdownSkillSpec]:
    reg = registry if target_registry is None else target_registry
    specs = discover_md_skills(skills_dir)
    playbooks: dict[str, MarkdownSkillSpec] = {s.name: s for s in specs}

    for spec in specs:
        if spec.run_template:
            skill_params = []
            for p in spec.params:
                if isinstance(p, dict) and p.get("name"):
                    skill_params.append(
                        SkillParam(
                            name=str(p["name"]),
                            type=str(p.get("type", "string")),
                            description=str(p.get("description", "")),
                            required=bool(p.get("required", False)),
                            default=p.get("default", ""),
                        )
                    )

            template = spec.run_template

            async def _runner(_tpl: str = template, **kwargs: Any) -> str:
                safe_args = {k: shlex.quote(str(v)) for k, v in kwargs.items()}
                try:
                    cmd = _tpl.format(**safe_args)
                except KeyError as e:
                    return f"Missing skill argument: {e}"
                return await run_shell(command=cmd)

            reg.register(
                Skill(
                    name=spec.name,
                    description=f"[SKILL.md] {spec.description}",
                    params=skill_params,
                    handler=_runner,
                    tags=["md_skill"],
                    timeout=30.0,
                )
            )

    if playbooks:
        names_list = ", ".join(sorted(playbooks.keys()))

        def get_skill_playbook(skill_name: str = "") -> str:
            """Load instructions for a SKILL.md playbook or list available SKILL.md skills."""
            key = (skill_name or "").strip().replace("-", "_")
            if not key:
                return "\n".join(
                    f"- {s.name}: {s.description} ({s.path})" for s in specs
                )
            spec = playbooks.get(key)
            if not spec:
                return f"Unknown SKILL.md '{skill_name}'. Available: {names_list}"
            return f"# {spec.name}\n{spec.description}\n\n{spec.instructions}"

        reg.register(
            Skill(
                name="get_skill_playbook",
                description=f"Read full instructions for a local SKILL.md skill ({names_list}).",
                params=[
                    SkillParam(
                        "skill_name",
                        "string",
                        f"Skill name ({names_list}), or empty to list all.",
                        required=False,
                        default="",
                    )
                ],
                handler=get_skill_playbook,
                tags=["md_skill", "playbook"],
            )
        )

    logger.debug(f"Loaded {len(specs)} markdown skill(s) from {skills_dir}")
    return specs


LOADED_MD_SKILLS = load_md_skills()
