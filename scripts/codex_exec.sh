#!/usr/bin/env bash
set -euo pipefail

mode="${1:-new}"
if [[ "${mode}" != "new" && "${mode}" != "resume" ]]; then
  echo "Usage: $0 [new|resume] [thread_id]" >&2
  exit 2
fi
if (($# > 0)); then
  shift
fi

thread_id=""
if [[ "${mode}" == "resume" ]]; then
  thread_id="${1:-}"
  if [[ -z "${thread_id}" ]]; then
    echo "thread_id is required in resume mode" >&2
    exit 2
  fi
  shift
fi

if (($# > 0)); then
  echo "Unknown arguments: $*" >&2
  echo "Usage: $0 [new|resume] [thread_id]" >&2
  exit 2
fi

CODEX_BIN="${CODEX_BIN:-codex}"
if ! command -v "${CODEX_BIN}" >/dev/null 2>&1; then
  echo "codex binary not found: ${CODEX_BIN}" >&2
  exit 127
fi

EXEC_COMMON_ARGS=()
if [[ -n "${MAVALI_LOOP_EXEC_ARGS:-}" ]]; then
  read -r -a EXEC_COMMON_ARGS <<<"${MAVALI_LOOP_EXEC_ARGS}"
fi
if [[ -n "${CODEX_MODEL:-}" ]]; then
  EXEC_COMMON_ARGS+=(-m "${CODEX_MODEL}")
fi
if [[ -n "${CODEX_REASONING_EFFORT:-}" ]]; then
  EXEC_COMMON_ARGS+=(-c "model_reasoning_effort=\"${CODEX_REASONING_EFFORT}\"")
fi

if [[ "${mode}" == "resume" ]]; then
  exec "${CODEX_BIN}" exec resume --dangerously-bypass-approvals-and-sandbox "${EXEC_COMMON_ARGS[@]}" --json "${thread_id}" -
fi

exec "${CODEX_BIN}" exec --dangerously-bypass-approvals-and-sandbox --color never "${EXEC_COMMON_ARGS[@]}" --json -
