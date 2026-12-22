#!/usr/bin/env bash
# Free checks before any paid call: CLIs, login, model names, retirement
# dates, effort levels and the Gemini quota. Sends no prompt to any model.
# Usage: preflight.sh codex=<model>:<effort> [gemini=<model>]
# One line per vendor: OK, WARN or STOP, with the reason. Exit 1 on any STOP.
set -u
bad=0
for arg in "$@"; do
  case "$arg" in
    codex=*)
      spec="${arg#codex=}"; model="${spec%%:*}"; effort="${spec#*:}"
      if ! command -v codex >/dev/null 2>&1; then echo "CODEX: STOP not installed"; bad=1; continue; fi
      if ! codex login status >/dev/null 2>&1 < /dev/null; then echo "CODEX: STOP not logged in (codex login)"; bad=1; continue; fi
      codex debug models 2>/dev/null < /dev/null | python3 -I -c '
import datetime as d, json, sys
model, effort = sys.argv[1:3]
try:
    data = json.load(sys.stdin); rows = data["models"] if isinstance(data, dict) else data
except Exception:
    print("CODEX: WARN model list unavailable; the first pass will show if", model, "works"); sys.exit(0)
row = next((r for r in rows if r.get("slug") == model), None)
if row is None:
    names = ", ".join(r["slug"] for r in rows if r.get("visibility") == "list")
    print(f"CODEX: STOP {model} is not available. Listed: {names}"); sys.exit(1)
efforts = [e.get("effort") for e in row.get("supported_reasoning_levels") or []]
if efforts and effort not in efforts:
    print(f"CODEX: STOP {model} has no effort {effort}. It has: {efforts}"); sys.exit(1)
up = row.get("upgrade") or {}; end = up.get("retirement_at")
if end:
    when = d.datetime.fromisoformat(end.replace("Z", "+00:00")); now = d.datetime.now(d.timezone.utc)
    new = up.get("model")
    if when <= now: print(f"CODEX: STOP {model} retired on {end}; use {new}"); sys.exit(1)
    print(f"CODEX: WARN {model} {effort}, retires {end}; move to {new}"); sys.exit(0)
print(f"CODEX: OK {model} {effort}")' "$model" "$effort" || bad=1 ;;
    gemini=*)
      seat="${arg#gemini=}"
      case "$seat" in gemini-*) ;; *) echo "GEMINI: STOP $seat is not a Gemini model"; bad=1; continue ;; esac
      agy=$(command -v agy || true); [ -n "$agy" ] || agy="$HOME/.local/bin/agy"
      if [ ! -x "$agy" ]; then echo "GEMINI: STOP agy not installed"; bad=1; continue; fi
      if ! list=$("$agy" models 2>&1 < /dev/null); then echo "GEMINI: STOP agy models failed; run agy once in a terminal to sign in"; bad=1; continue; fi
      if ! printf '%s\n' "$list" | tr -cs 'A-Za-z0-9._-' '\n' | grep -qxF -- "$seat"; then
        echo "GEMINI: STOP $seat is not on this plan. Listed: $(printf '%s\n' "$list" | grep -oE 'gemini-[a-z0-9.-]+-high' | sort -u | tr '\n' ' ')"; bad=1; continue
      fi
      "$agy" usage --json 2>/dev/null < /dev/null | python3 -I -c '
import json, sys
seat, agy = sys.argv[1:3]
try:
    groups = json.load(sys.stdin)["command"]["data"]["groups"]
    b = next(g for g in groups if g["name"].startswith("Gemini"))["buckets"]
    left = {x["window"]: (x["remaining_fraction"], x.get("reset_time") or "unknown") for x in b}
    text = ", ".join(f"{int(v[0] * 100)}% of the {k} limit left" for k, v in left.items())
except Exception:
    print(f"GEMINI: WARN {seat}, quota unknown ({agy})"); sys.exit(0)
low = min(left.values(), key=lambda v: v[0])
if low[0] <= 0.01: print(f"GEMINI: STOP quota used up until {low[1]} (all Gemini models share it)"); sys.exit(1)
print("GEMINI:", "WARN low quota," if low[0] < 0.15 else "OK", f"{seat}, {text}, resets {low[1]} ({agy})")' "$seat" "$agy" || bad=1 ;;
    *) echo "PREFLIGHT: STOP unknown argument $arg"; bad=1 ;;
  esac
done
exit "$bad"
