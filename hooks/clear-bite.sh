#!/usr/bin/env bash
# clear-bite.sh — fired on Stop
# In badge mode: clears the iTerm2 badge. In terminal mode: no-op.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=config.sh
source "$SCRIPT_DIR/config.sh"

[ "${DISPLAY_MODE:-terminal}" = "badge" ] || exit 0

find_controlling_tty() {
  local pid=$$
  while [ "$pid" -gt 1 ]; do
    local tty_name
    tty_name=$(ps -p "$pid" -o tty= 2>/dev/null | tr -d ' ')
    if [ -n "$tty_name" ] && [ "$tty_name" != "??" ] && [ "$tty_name" != "?" ]; then
      echo "/dev/$tty_name"
      return 0
    fi
    pid=$(ps -p "$pid" -o ppid= 2>/dev/null | tr -d ' ')
  done
  return 1
}

tty_dev=$(find_controlling_tty)
if [ -n "$tty_dev" ] && [ -w "$tty_dev" ]; then
  printf '\e]1337;SetBadgeFormat=\a' > "$tty_dev"
fi
