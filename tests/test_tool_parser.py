"""Tests for multi-format tool call parsing and stripping in core.agent."""

from core.agent import _parse_tool_calls, _strip_tool_calls


def test_parse_fenced_json_tool_call():
    text = (
        "Let me look that up.\n"
        "```json\n"
        '{"tool": "web_search", "args": {"query": "Parmana AI harness"}}\n'
        "```"
    )
    calls = _parse_tool_calls(text)
    assert calls == [{"tool": "web_search", "args": {"query": "Parmana AI harness"}}]


def test_parse_xml_tool_call():
    text = '<tool name="calculator"><args>{"expression": "2 + 2", "mode": "evaluate"}</args></tool>'
    calls = _parse_tool_calls(text)
    assert calls == [{"tool": "calculator", "args": {"expression": "2 + 2", "mode": "evaluate"}}]


def test_parse_plain_json_with_nested_args():
    text = 'Calling tool: {"tool": "calculator", "args": {"expression": "x**2 - 4", "mode": "solve"}}'
    calls = _parse_tool_calls(text)
    assert calls == [{"tool": "calculator", "args": {"expression": "x**2 - 4", "mode": "solve"}}]


def test_parse_deduplicates_identical_calls():
    text = (
        '```json\n{"tool": "web_search", "args": {"query": "test"}}\n```\n'
        '```json\n{"tool": "web_search", "args": {"query": "test"}}\n```'
    )
    calls = _parse_tool_calls(text)
    assert len(calls) == 1


def test_strip_tool_calls_removes_markup():
    text = 'Here is the plan.\n```json\n{"tool": "calculator", "args": {"expression": "1+1"}}\n```'
    assert _strip_tool_calls(text) == "Here is the plan."
