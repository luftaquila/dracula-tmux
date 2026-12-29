#!/usr/bin/env bash
# setting the locale, some users have issues with different locales, this forces the correct one
export LC_ALL=en_US.UTF-8

DATAFILE="/tmp/.dracula-tmux-weather-data"
LAST_EXEC_FILE="/tmp/.dracula-tmux-weather-last-exec"
INTERVAL=1200
RETRY=60 # seconds between attempts while the API is failing

# Call weather script on interval to prevent exhausting remote API
# Globals:
#   DATAFILE
#   LAST_EXEC_FILE
#   INTERVAL
# Arguments:
#   show fahrenheit, either "true" (default) or "false"
#   show location, either "true" (default) or "false"
#   optional fixed location to query data about, e.g. "Houston, Texas"
#   hide errors, either "true" or "false" (default)
function main() {
  local _show_fahrenheit _show_location _hide_errors _location _current_dir _last _now
  _show_fahrenheit="$1"
  _show_location="$2"
  _location="$3"
  _hide_errors="$4"
  _current_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  _last=$(cat "$LAST_EXEC_FILE" 2>/dev/null || echo 0)
  _now=$(date +%s)

  if (((_now - _last) > INTERVAL)); then
    # The next attempt is due after RETRY unless this one succeeds
    printf '%s' "$((_now - INTERVAL + RETRY))" >"${LAST_EXEC_FILE}"
    # Run weather script in background to avoid blocking tmux status bar
    (
      _result=$("${_current_dir}/weather.sh" "$_show_fahrenheit" "$_show_location" "$_location" "$_hide_errors")
      # Only cache valid responses (must contain °)
      if [[ "$_result" == *°* ]]; then
        printf '%s' "$_result" >"${DATAFILE}"
        printf '%s' "$(date +%s)" >"${LAST_EXEC_FILE}"
      fi
    ) &>/dev/null &
    disown
  fi

  cat "${DATAFILE}" 2>/dev/null
}

main "$@"
