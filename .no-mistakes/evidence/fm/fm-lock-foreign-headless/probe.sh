#!/usr/bin/env bash
# Live probe: real Claude Code CLI, throwaway primary checkout, zero-token (unreachable API).
# usage: probe.sh <rev> <outdir>
set -u
REV=$1; OUT=$2; SRC={run-worktree}
T=$(mktemp -d "${TMPDIR:-/tmp}/fm-probe.XXXXXX"); H="$T/home"; CFG="$T/cfg"; mkdir -p "$H" "$CFG" "$OUT"
git -C "$SRC" archive "$REV" | tar -x -C "$H"
git -C "$H" init -q
mkdir -p "$H/state"
LOG="$OUT/hooks.log"; : > "$LOG"
# wrap each tracked hook command to record lock state before/after + rc; hook body unchanged
python3 - "$H/.claude/settings.json" "$LOG" <<'PY'
import json,sys
p,log=sys.argv[1],sys.argv[2]
s=json.load(open(p))
for ev,groups in s["hooks"].items():
    for g in groups:
        for h in g["hooks"]:
            c=h["command"]
            h["command"]=(f'L={log}; echo "[{ev}] pre lock=$(cat \\"$CLAUDE_PROJECT_DIR\\"/state/.lock 2>/dev/null || echo absent) cmd=${{0}}" >>$L; '
              f'( {c} ) 2>>$L.err; rc=$?; echo "[{ev}] post rc=$rc lock=$(cat \\"$CLAUDE_PROJECT_DIR\\"/state/.lock 2>/dev/null || echo absent)" >>$L; exit $rc')
json.dump(s,open(p,"w"),indent=1)
PY
run() { # name, extra env..., -- argv
  local name=$1; shift
  echo "=== $name" >>"$LOG"; echo "=== $name" >>"$LOG.err"
  echo "before: lock=$(cat "$H/state/.lock" 2>/dev/null || echo absent)" >>"$LOG"
  ( cd "$H" && env -i HOME="$HOME" PATH="$PATH" TERM=dumb CLAUDE_CONFIG_DIR="$CFG" ANTHROPIC_API_KEY=sk-dummy \
      ANTHROPIC_BASE_URL=http://127.0.0.1:1 "$@" ) >"$OUT/$name.stdout" 2>"$OUT/$name.stderr" </dev/null
  echo "claude rc=$?" >>"$LOG"
  sleep 2
  echo "after exit: lock=$(cat "$H/state/.lock" 2>/dev/null || echo absent); supervision procs=$(pgrep -f "$H/bin/fm-" | wc -l | tr -d ' ')" >>"$LOG"
  ls -A "$H/state" >"$OUT/$name.state-ls"
}
run foreign-p claude -p --dangerously-skip-permissions --agent autoharness:reflector "reflect"
run foreign-piped bash -c 'echo hi | claude'
# adversarial: stale lock from a dead holder must NOT be reclaimed by a foreign -p
echo 999999 > "$H/state/.lock"
run foreign-p-stale-lock claude -p "reflect"
rm -f "$H/state/.lock" "$H/state/.lock-session"
# control: firstmate's own marker takes the attended path
run marker-branch-p env FM_SUPERVISION_ACTOR=branch claude -p "hi"
echo "HOME_DIR=$H" >>"$LOG"
