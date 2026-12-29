#!/usr/bin/env sh
# Records a coding agent's turn state (Claude Code, Codex) on the tmux window
# it runs in, as the @agent window option shown by window-status-format.
# Called from the agents' hooks:
#
#   agent_state.sh running|waiting|done|clear
#
# The hook payload arrives as JSON on stdin; drain it so the agent never
# writes into a closed pipe.

if [ -n "$TMUX_PANE" ]; then
  cat >/dev/null 2>&1
else
  # Claude Code background sessions run outside tmux: mark the pane showing
  # them through "claude attach <first 8 characters of the session id>"
  id=$(grep -o '"session_id": *"[0-9a-f-]*"' 2>/dev/null | head -n 1 | cut -d '"' -f 4 | cut -c 1-8)
  [ "${#id}" -eq 8 ] || exit 0
  tty=$(ps -axo tty=,command= | awk -v id="$id" \
    '$2 ~ /(^|\/)claude$/ && $3 == "attach" && index($4, id) == 1 { print $1; exit }')
  [ -n "$tty" ] || exit 0
  TMUX_PANE=$(tmux list-panes -a -F '#{pane_tty} #{pane_id}' 2>/dev/null |
    awk -v tty="/dev/$tty" '$1 == tty { print $2; exit }')
  [ -n "$TMUX_PANE" ] || exit 0
fi

case "$1" in
  running|waiting)
    tmux set -w -t "$TMUX_PANE" @agent "$1" ;;
  done)
    # a finished turn the user is already looking at needs no marker
    tmux if -F -t "$TMUX_PANE" '#{&&:#{window_active},#{session_attached}}' \
      "set -wu -t $TMUX_PANE @agent" \
      "set -w -t $TMUX_PANE @agent done" ;;
  clear)
    tmux set -wu -t "$TMUX_PANE" @agent ;;
esac

exit 0
