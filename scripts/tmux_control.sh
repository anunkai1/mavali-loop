#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/.." && pwd)"
command="${1:-}"
campaign_path="${2:-}"

usage() {
  cat <<'EOF'
Usage:
  tmux_control.sh <campaign-spec.json>
  tmux_control.sh <start|status|logs|attach|stop> <campaign-spec.json>

Manage a Mavali Loop campaign in tmux.
If only a campaign path is provided, the default action is `start`.
EOF
}

if [[ $# -lt 1 ]]; then
  usage >&2
  exit 1
fi

case "${command}" in
  -h|--help|help)
    usage
    exit 0
    ;;
  start|status|logs|attach|stop|-h|--help|help)
    ;;
  *)
    campaign_path="${command}"
    command="start"
    ;;
esac

if [[ ! -f "${campaign_path}" ]]; then
  echo "campaign_missing path=${campaign_path}" >&2
  exit 1
fi

campaign_id="$(python3 - <<'PY' "${campaign_path}"
import json
import sys
from pathlib import Path
payload = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
print(payload["campaign_id"])
PY
)"

slug="$(printf '%s' "${campaign_id}" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g')"
session_name="${MAVALI_LOOP_TMUX_SESSION:-${SERVER3_MAVALI_LOOP_TMUX_SESSION:-${MAVALI_LOOP_TMUX_SESSION_PREFIX:-${SERVER3_MAVALI_LOOP_TMUX_SESSION_PREFIX:-mavali-loop}}-${slug}}}"
state_root="${MAVALI_LOOP_FALLBACK_STATE_DIR:-${SERVER3_MAVALI_LOOP_FALLBACK_STATE_DIR:-${repo_root}/.state/mavali-loop}}"
campaign_state_dir="${state_root}/${slug}"
log_path="${campaign_state_dir}/tmux.log"
loop_module="mavali_loop"

tmux_session_exists() {
  tmux has-session -t "${session_name}" 2>/dev/null
}

start_session() {
  mkdir -p "${campaign_state_dir}"
  if tmux_session_exists; then
    echo "already_running session=${session_name}"
    return 0
  fi
  local launch_cmd
  launch_cmd="$(printf "cd %q && env PYTHONPATH=%q python3 -u -m %s run %q 2>&1 | tee -a %q" "${repo_root}" "${repo_root}/src" "${loop_module}" "${campaign_path}" "${log_path}")"
  tmux new-session -d -s "${session_name}" "${launch_cmd}"
  echo "started session=${session_name} log=${log_path}"
}

show_status() {
  if tmux_session_exists; then
    echo "session=${session_name} running=yes"
  else
    echo "session=${session_name} running=no"
  fi
  env PYTHONPATH="${repo_root}/src" python3 -m "${loop_module}" status "${campaign_path}"
}

show_logs() {
  if [[ ! -f "${log_path}" ]]; then
    echo "log_missing path=${log_path}"
    return 0
  fi
  tail -n 100 "${log_path}"
}

attach_session() {
  exec tmux attach-session -t "${session_name}"
}

stop_session() {
  if ! tmux_session_exists; then
    echo "already_stopped session=${session_name}"
    return 0
  fi
  tmux kill-session -t "${session_name}"
  echo "stopped session=${session_name}"
}

case "${command}" in
  start)
    start_session
    ;;
  status)
    show_status
    ;;
  logs)
    show_logs
    ;;
  attach)
    attach_session
    ;;
  stop)
    stop_session
    ;;
  *)
    usage >&2
    exit 1
    ;;
esac
