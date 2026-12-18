#!/usr/bin/env python3
"""Log wall-clock time and token usage of every Claude Code prompt.

Used as a Claude Code hook (reads the hook's JSON on stdin):
    claude_usage_log.py start      -> UserPromptSubmit
    claude_usage_log.py stop       -> Stop
    claude_usage_log.py subagent   -> SubagentStop
Run by hand for a summary:
    claude_usage_log.py report [path/to/usage-log.jsonl]

Each finished prompt appends one JSON line to <project>/.claude/usage-log.jsonl.
Standard library only. The hook never blocks Claude: all errors are swallowed.
"""
import json
import os
import subprocess
import sys
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

KEYS = ("input_tokens", "output_tokens",
        "cache_creation_input_tokens", "cache_read_input_tokens")
STATE_DIR = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local" / "state") / "claude-usage"


def now():
    return datetime.now(timezone.utc)


def parse_ts(s):
    try:
        return datetime.fromisoformat(str(s).replace("Z", "+00:00"))
    except ValueError:
        return None


def project_root(data):
    return Path(os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd") or os.getcwd())


def state_file(session_id):
    return STATE_DIR / f"{session_id}.json"


def sum_usage(transcript, since=None):
    """Sum token usage of assistant messages in a transcript (optionally after `since`).

    One API response can span several transcript lines that repeat the same
    usage, so messages are de-duplicated by their message id.
    """
    totals = dict.fromkeys(KEYS, 0)
    models, seen = set(), set()
    try:
        f = open(transcript, encoding="utf-8")
    except (OSError, TypeError):
        return totals, models, 0
    with f:
        for line in f:
            try:
                entry = json.loads(line)
            except ValueError:
                continue
            if entry.get("type") != "assistant":
                continue
            msg = entry.get("message") or {}
            usage = msg.get("usage")
            if not usage:
                continue
            if since is not None:
                ts = parse_ts(entry.get("timestamp", ""))
                if ts is None or ts < since:
                    continue
            key = msg.get("id") or entry.get("requestId") or entry.get("uuid")
            if key in seen:
                continue
            seen.add(key)
            for k in KEYS:
                totals[k] += usage.get(k) or 0
            if msg.get("model"):
                models.add(msg["model"])
    return totals, models, len(seen)


def git_head(root):
    try:
        out = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=root,
                             capture_output=True, text=True, timeout=5)
        return out.stdout.strip() or None
    except (OSError, subprocess.SubprocessError):
        return None


def on_start(data):
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    state = {
        "start": now().isoformat(),
        "prompt": (data.get("prompt") or "")[:200],
        "git_start": git_head(project_root(data)),
        "subagent": dict.fromkeys(KEYS, 0),
        "subagent_calls": 0,
    }
    state_file(data["session_id"]).write_text(json.dumps(state), encoding="utf-8")


def load_state(session_id):
    try:
        return json.loads(state_file(session_id).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


def on_subagent(data):
    state = load_state(data["session_id"])
    path = data.get("agent_transcript_path")
    if state is None or not path:
        return
    totals, _, calls = sum_usage(path)
    for k in KEYS:
        state["subagent"][k] += totals[k]
    state["subagent_calls"] += calls
    state_file(data["session_id"]).write_text(json.dumps(state), encoding="utf-8")


def on_stop(data):
    if data.get("stop_hook_active"):
        return  # a Stop hook made Claude continue; the turn is not over yet
    state = load_state(data["session_id"])
    if state is None:
        return
    start = parse_ts(state["start"])
    end = now()
    totals, models, calls = sum_usage(data.get("transcript_path"), since=start)
    root = project_root(data)
    record = {
        "session_id": data["session_id"],
        "start": state["start"],
        "end": end.isoformat(),
        "wall_seconds": round((end - start).total_seconds(), 1),
        "prompt": state["prompt"],
        "models": sorted(models),
        "api_calls": calls,
        **totals,
        "subagent_api_calls": state["subagent_calls"],
        **{"subagent_" + k: v for k, v in state["subagent"].items()},
        "git_start": state.get("git_start"),
        "git_end": git_head(root),
    }
    log = root / ".claude" / "usage-log.jsonl"
    log.parent.mkdir(parents=True, exist_ok=True)
    with open(log, "a", encoding="utf-8") as f:
        f.write(json.dumps(record) + "\n")
    state_file(data["session_id"]).unlink(missing_ok=True)


def fmt_tokens(n):
    if n >= 1e6:
        return f"{n / 1e6:.2f}M"
    return f"{n / 1e3:.1f}k" if n >= 1e3 else str(int(n))


def fmt_time(s):
    h, rem = divmod(int(s), 3600)
    return f"{h}h{rem // 60:02d}m" if h else f"{rem // 60}m{rem % 60:02d}s"


def report(path):
    rows = defaultdict(lambda: defaultdict(float))
    with open(path, encoding="utf-8") as f:
        for line in f:
            r = json.loads(line)
            key = (r["start"][:10], r["session_id"][:8])
            agg = rows[key]
            agg["prompts"] += 1
            agg["wall"] += r["wall_seconds"]
            for k in KEYS:
                agg[k] += r.get(k, 0) + r.get("subagent_" + k, 0)
    header = f"{'date':<10}  {'session':<8}  {'prompts':>7}  {'wall time':>9}  {'input':>8}  {'cache rd':>8}  {'cache wr':>8}  {'output':>8}"
    print(header)
    print("-" * len(header))
    total = defaultdict(float)
    for (day, sess), agg in sorted(rows.items()):
        for k, v in agg.items():
            total[k] += v
        print(f"{day:<10}  {sess:<8}  {int(agg['prompts']):>7}  {fmt_time(agg['wall']):>9}  "
              f"{fmt_tokens(agg['input_tokens']):>8}  {fmt_tokens(agg['cache_read_input_tokens']):>8}  "
              f"{fmt_tokens(agg['cache_creation_input_tokens']):>8}  {fmt_tokens(agg['output_tokens']):>8}")
    print("-" * len(header))
    print(f"{'total':<10}  {'':<8}  {int(total['prompts']):>7}  {fmt_time(total['wall']):>9}  "
          f"{fmt_tokens(total['input_tokens']):>8}  {fmt_tokens(total['cache_read_input_tokens']):>8}  "
          f"{fmt_tokens(total['cache_creation_input_tokens']):>8}  {fmt_tokens(total['output_tokens']):>8}")


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode == "report":
        report(sys.argv[2] if len(sys.argv) > 2 else Path.cwd() / ".claude" / "usage-log.jsonl")
        return
    try:
        data = json.load(sys.stdin)
        {"start": on_start, "stop": on_stop, "subagent": on_subagent}[mode](data)
    except Exception as e:  # never block Claude Code
        print(f"claude_usage_log: {e!r}", file=sys.stderr)
    # print nothing on stdout: UserPromptSubmit output would be added to Claude's context


if __name__ == "__main__":
    main()
