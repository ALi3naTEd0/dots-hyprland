#!/usr/bin/env python3
"""Claude plan limits as JSON, for the bar widget.

Asks the Claude Code CLI (`claude -p /usage`: no model call, no tokens spent)
and reads the figures it leaves in ~/.claude.json. The CLI renews its own
login, so this never touches the credentials file.
"""
import json
import os
import shutil
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
STATE = os.path.join(HOME, ".claude.json")
MAX_AGE = 3600  # older than this is not "current usage", so report none


def out(windows=(), fetched=0, error="", installed=True):
    print(json.dumps({"installed": installed, "error": error,
                      "fetchedAt": fetched, "windows": list(windows)}))
    sys.exit(0)


def label(limit):
    kind = limit.get("kind") or ""
    if kind == "session":
        return "Session (5h)"
    if kind == "weekly_all":
        return "Week"
    model = (limit.get("scope") or {}).get("model") or {}
    name = model.get("display_name") if isinstance(model, dict) else model
    return f"Week · {name}" if name else kind.replace("_", " ").capitalize()


# Variables from a Claude session (if the shell was started from one) would
# point the CLI at that session's login instead of its own.
env = {k: v for k, v in os.environ.items() if not k.startswith(("CLAUDE", "ANTHROPIC"))}
env["PATH"] = f"{HOME}/.local/bin:" + env.get("PATH", "/usr/bin:/bin")
claude = shutil.which("claude", path=env["PATH"])
if not claude:
    out(installed=False, error="Claude Code is not installed")

error = ""
try:
    run = subprocess.run(
        [claude, "-p", "/usage", "--output-format", "json", "--no-session-persistence",
         "--strict-mcp-config", "--setting-sources", ""],
        cwd=HOME, env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=45)
    if run.returncode != 0:
        error = "Claude Code could not read the usage"
except subprocess.TimeoutExpired:
    error = "Claude Code did not answer"

try:
    with open(STATE) as f:
        cache = json.load(f)["cachedUsageUtilization"]
    fetched = int(cache["fetchedAtMs"])
    limits = cache["utilization"]["limits"] or []
except (OSError, ValueError, KeyError, TypeError):
    out(error=error or "No usage data; run `claude` and log in")

if time.time() - fetched / 1000 > MAX_AGE:
    out(error=error or "Usage data is out of date; run `claude` and log in")

out([{"label": label(l), "percent": l.get("percent") or 0,
      "severity": l.get("severity") or "normal", "resetsAt": l.get("resets_at") or ""}
     for l in limits], fetched, error)
