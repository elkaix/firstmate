#!/usr/bin/env bash
# Interactive primary in the same throwaway home the foreign -p runs left lock-free.
set -u
H=$1; E=$2
rm -f "$H/state/.lock" "$H/state/.lock-session"   # drop the marker-control's lock; foreign runs left none
LAB=$(mktemp -d "${TMPDIR:-/tmp}/fm-lab.XXXXXX"); mkdir -p "$LAB/tmux"; echo "$LAB" > "$E/interactive.lab"
echo "before interactive: lock=$(cat "$H/state/.lock" 2>/dev/null || echo absent)" > "$E/interactive.log"
env -u NO_MISTAKES_GATE -u FM_GATE_REFUSE_BYPASS -u FM_ROOT_OVERRIDE -u FM_STATE_OVERRIDE -u FM_DATA_OVERRIDE -u FM_CONFIG_OVERRIDE -u FM_PROJECTS_OVERRIDE \
  -u CLAUDE_PID -u CLAUDE_CODE_ENTRYPOINT -u CLAUDE_CODE_SESSION_ATTENDED -u CLAUDECODE -u CLAUDE_CODE_SESSION_ID -u CLAUDE_CODE_CHILD_SESSION -u FM_SUPERVISION_ACTOR \
  TMUX_TMPDIR="$LAB/tmux" tmux -L fm-lab new-session -d -x 200 -y 50 -s primary -c "$H" -e FM_HOME="$H" claude
