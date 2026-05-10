# Mavali Loop

`mavali-loop` is a reusable bounded autonomous task runner for repo-scoped Codex campaigns.

It is designed for small to medium engineering campaigns where each task has:
- clear target paths
- explicit verification commands
- bounded retry behavior
- automatic state persistence
- optional commit/push on verified success

## Repository Layout

- `src/mavali_loop/runner.py`: main loop implementation
- `src/mavali_loop/__main__.py`: `python -m mavali_loop` entrypoint
- `scripts/codex_exec.sh`: default direct Codex executor
- `scripts/tmux_control.sh`: detached tmux launcher and controls
- `campaigns/examples/`: example campaign specs
- `tests/test_runner.py`: regression tests

## Campaign Spec Shape

- `campaign_id`
- `title`
- `summary`
- `repo_root` optional target git repo root; defaults to the loop repo root
- `default_max_attempts_per_task`
- `commit_prefix`
- `notify_prefix`
- `executor_cmd`
- `legacy_state_dirs`
- `allowed_dirty_paths`
- `tasks`

Each task defines:
- `task_id`
- `title`
- `summary`
- `guidance`
- `target_paths`
- `verification_commands`
- `on_success_commands`
- `on_failure_commands`

## Commands

- default detached launch:
  - `bash /home/architect/mavali-loop/scripts/tmux_control.sh /abs/path/to/campaign.json`
- explicit detached launch:
  - `bash /home/architect/mavali-loop/scripts/tmux_control.sh start /abs/path/to/campaign.json`
- tmux-backed status:
  - `bash /home/architect/mavali-loop/scripts/tmux_control.sh status /abs/path/to/campaign.json`
- tmux-backed logs:
  - `bash /home/architect/mavali-loop/scripts/tmux_control.sh logs /abs/path/to/campaign.json`
- stop the detached loop:
  - `bash /home/architect/mavali-loop/scripts/tmux_control.sh stop /abs/path/to/campaign.json`
- foreground debug run only:
  - `PYTHONPATH=src python3 -m mavali_loop run /abs/path/to/campaign.json`
- status without tmux helper:
  - `PYTHONPATH=src python3 -m mavali_loop status /abs/path/to/campaign.json`
- reset state/results:
  - `PYTHONPATH=src python3 -m mavali_loop reset-state /abs/path/to/campaign.json`

## Path Tokens

- `${ROOT}` resolves to the loop repo root
- `${REPO_ROOT}` resolves to the campaign target repo root
- `${QA_PYTHON}` prefers:
  - `<repo_root>/.venv/bin/python`
  - `<repo_root>/.venv/server3-qa/bin/python`
  - `<loop_repo>/.venv/bin/python`
  - `<loop_repo>/.venv/server3-qa/bin/python`
  - `python3`

## Environment Variables

Canonical names:
- `MAVALI_LOOP_STATE_DIR`
- `MAVALI_LOOP_FALLBACK_STATE_DIR`
- `MAVALI_LOOP_MAX_ATTEMPTS_PER_TASK`
- `MAVALI_LOOP_EXECUTOR_CMD`
- `MAVALI_LOOP_QA_PYTHON`
- `MAVALI_LOOP_TMUX_SESSION`
- `MAVALI_LOOP_TMUX_SESSION_PREFIX`
- `MAVALI_LOOP_NOTIFY_CHAT_ID`
- `MAVALI_LOOP_NOTIFY_TOPIC_ID`
- `MAVALI_LOOP_EXEC_ARGS`

Legacy compatibility names are still accepted for the old `SERVER3_MAVALI_LOOP_*` variables.

## Behavior

- processes tasks in listed order
- does not advance until the current task is complete
- retries the current task up to the configured attempt budget
- tracks explicit run states: `pending`, `running`, `paused`, `failed`, `completed`
- runs git status, verification, restore, commit, and push against `repo_root`
- requires a clean worktree before each attempt except explicitly allowlisted dirty paths
- preserves pre-existing allowlisted dirty paths during interrupted-run recovery
- treats `applied` and `no_change` as complete
- writes persisted state/results per campaign so runs can resume
- supports Telegram completion notification when configured

## Operational Default

Use `scripts/tmux_control.sh` by default. Foreground runs are mainly for local debugging because they stop with the caller session.
