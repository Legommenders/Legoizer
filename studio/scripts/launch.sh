#!/usr/bin/env bash
# Standalone launcher: fetched from GitHub by the generated installation command.
set -euo pipefail
ACTION="${1:-help}"; [[ $# == 0 ]] || shift
PROJECT="$HOME/Legoizer"
BUNDLE=''
ENGINE=''
PROFILE=training
TORCH=auto
while [[ $# -gt 0 ]]; do
  case "$1" in
    --project) PROJECT="${2:?}"; shift 2 ;;
    --engine) ENGINE="${2:?}"; shift 2 ;;
    --bundle) BUNDLE="${2:?}"; shift 2 ;;
    --profile) PROFILE="${2:?}"; shift 2 ;;
    --torch) TORCH="${2:?}"; shift 2 ;;
    *) break ;;
  esac
done
fail() { echo "Legoizer: $*" >&2; exit 1; }
if [[ "$ACTION" == help || "$ACTION" == --help ]]; then
  echo 'Usage: bash legoizer-launch.sh install|train|run|status|logs|cancel|result --project /path [--engine /path/Legommenders] [--bundle /path/job.zip] [--profile training|studio] [--torch auto|cpu|cu128] [run-id]'
  echo 'install: install/update both sibling repositories and isolated environment; train: detached task; run: install/update then train.'
  exit 0
fi
[[ "$(uname -s)" == Linux ]] || fail 'Use Linux or WSL2.'
[[ "$PROJECT" == /* && "$PROJECT" != / ]] || fail '--project must be an absolute non-root path.'
case "$PROFILE" in training|studio) ;; *) fail 'Invalid profile' ;; esac
case "$TORCH" in auto|cpu|cu128) ;; *) fail 'Invalid torch flavor' ;; esac
ENGINE="${ENGINE:-${LEGOMMENDERS_ROOT:-$(dirname "$PROJECT")/Legommenders}}"
[[ "$ENGINE" == /* && "$ENGINE" != / && "$ENGINE" != "$PROJECT" ]] || fail '--engine must be a distinct absolute non-root path.'
export LEGOMMENDERS_ROOT="$ENGINE"
if [[ "$ACTION" == install || "$ACTION" == run ]]; then
  [[ $# == 0 ]] || fail "Unknown installation option: $1"
  for tool in curl tar git; do command -v "$tool" >/dev/null || fail "Missing $tool; ask your administrator to install it."; done
  if [[ -x "$PROJECT/.venv/bin/python" ]]; then
    "$PROJECT/.venv/bin/python" - "$PROJECT" <<'CHECK_JOBS'
import json, sys
from pathlib import Path
for path in (Path(sys.argv[1]) / 'studio/backend/workspace/runs').glob('*.json'):
    try:
        record = json.loads(path.read_text())
    except (OSError, ValueError):
        continue
    if record.get('status') not in ('pending', 'running'):
        continue
    pid = record.get('config', {}).get('worker_pid')
    if pid:
        try:
            fields = Path(f'/proc/{pid}/stat').read_text().rsplit(')', 1)[1].split()
        except OSError:
            continue
        if fields[0] == 'Z' or fields[19] != record.get('config', {}).get('worker_start'):
            continue
    raise SystemExit(f"Active task {record.get('run_id', path.stem)}: finish or cancel it before updates.")
CHECK_JOBS
  fi
  check_checkout() {
    local checkout="$1" branch="$2"
    [[ -e "$checkout" ]] || return 0
    [[ -e "$checkout/.git" ]] || fail "Existing directory is not a Git checkout: $checkout"
    [[ "$(git -C "$checkout" branch --show-current)" == "$branch" ]] || fail "Expected branch $branch in $checkout. Resolve it before updates."
    [[ -z "$(git -C "$checkout" status --porcelain --untracked-files=no)" ]] || fail "Local tracked files have changes in $checkout. Commit or stash before updating."
  }
  sync_checkout() {
    local checkout="$1" url="$2" branch="$3"
    if [[ -e "$checkout" ]]; then
      # Fetch the explicit repository, regardless of locally configured remotes.
      git -C "$checkout" fetch "$url" "$branch"
      git -C "$checkout" merge --ff-only --no-overwrite-ignore FETCH_HEAD
    else
      mkdir -p "$(dirname "$checkout")"
      git clone --branch "$branch" --single-branch "$url" "$checkout"
    fi
  }
  ENGINE_REF="${LEGOMMENDERS_REF:-master}"
  check_checkout "$PROJECT" main
  check_checkout "$ENGINE" "$ENGINE_REF"
  sync_checkout "$ENGINE" https://github.com/Legommenders/Legommenders.git "$ENGINE_REF"
  sync_checkout "$PROJECT" https://github.com/Legommenders/Legoizer.git main
  [[ -f "$ENGINE/trainer.py" && -f "$PROJECT/studio/backend/executor/job.py" ]] || fail 'Both split repositories must be published before installing.'
  export PYTHONPATH="$PROJECT:$ENGINE${PYTHONPATH:+:$PYTHONPATH}"
  SOURCE_REVISION="$(git -C "$PROJECT" rev-parse HEAD)"
  [[ -f "$PROJECT/studio/setup.sh" && -f "$PROJECT/studio/backend/executor/job.py" ]] || fail 'The main branch does not contain the launcher runtime yet. Publish the implementation first.'
  # uv and its managed Python live inside the chosen checkout, without sudo or shell-profile edits.
  if [[ ! -x "$PROJECT/.venv/bin/python" ]]; then
    PYTHON_BIN="${STUDIO_BOOTSTRAP_PYTHON:-}"
    if [[ -z "$PYTHON_BIN" ]] && command -v python3.11 >/dev/null; then PYTHON_BIN="$(command -v python3.11)"; fi
    if [[ -z "$PYTHON_BIN" ]]; then
      UV_BIN="$PROJECT/.tools/uv/uv"
      if [[ ! -x "$UV_BIN" ]]; then
        mkdir -p "$PROJECT/.tools/uv"
        curl --fail --location --retry 2 --output "$PROJECT/.tools/uv-install.sh" https://astral.sh/uv/install.sh
        UV_INSTALL_DIR="$PROJECT/.tools/uv" UV_NO_MODIFY_PATH=1 sh "$PROJECT/.tools/uv-install.sh"
      fi
      export UV_PYTHON_INSTALL_DIR="$PROJECT/.tools/python"
      "$UV_BIN" python install 3.11
      PYTHON_BIN="$("$UV_BIN" python find --managed-python 3.11)"
    fi
  else
    PYTHON_BIN="$PROJECT/.venv/bin/python"
  fi
  if [[ -x "$PROJECT/.tools/node/bin/node" ]]; then export PATH="$PROJECT/.tools/node/bin:$PATH"; fi
  if [[ "$PROFILE" == studio ]] && ! command -v node >/dev/null; then
    # Build-only Node is installed in the checkout. Existing Node is checked by setup.
    ARCH="$(uname -m)"; case "$ARCH" in x86_64) ARCH=x64 ;; aarch64) ARCH=arm64 ;; *) fail 'Unsupported Node architecture' ;; esac
    NODE_VERSION=v22.16.0
    NODE_DIR="$PROJECT/.tools/node"
    mkdir -p "$NODE_DIR"
    NODE_FILE="node-$NODE_VERSION-linux-$ARCH.tar.gz"
    curl -fL --retry 2 -o "$NODE_DIR/$NODE_FILE" "https://nodejs.org/dist/$NODE_VERSION/$NODE_FILE"
    curl -fL --retry 2 -o "$NODE_DIR/SHASUMS256.txt" "https://nodejs.org/dist/$NODE_VERSION/SHASUMS256.txt"
    (cd "$NODE_DIR" && awk -v name="$NODE_FILE" '$2 == name' SHASUMS256.txt | sha256sum --check --status)
    tar -xzf "$NODE_DIR/$NODE_FILE" --strip-components=1 -C "$NODE_DIR"
    export PATH="$NODE_DIR/bin:$PATH"
  fi
  if [[ "$TORCH" == auto ]]; then
    TORCH=cpu
    if command -v nvidia-smi >/dev/null && nvidia-smi -L >/dev/null 2>&1; then TORCH=cu128; fi
  fi
  # Reuse only an environment whose dependency inputs and torch flavor still match.
  FINGERPRINT="$(cd "$PROJECT" && { cat "$ENGINE/requirements.txt" "$PROJECT/constraints-python311.txt" studio/backend/requirements.txt; printf '%s' "$TORCH"; } | sha256sum | cut -d' ' -f1)"
  if [[ -x "$PROJECT/.venv/bin/python" && -f "$PROJECT/.legoizer-env" && "$(cat "$PROJECT/.legoizer-env")" == "$FINGERPRINT" ]] && "$PROJECT/.venv/bin/python" -m pip check; then
    echo 'Reusing matching Python environment.'
    if [[ "$PROFILE" == studio ]] && { [[ ! -f "$PROJECT/studio/frontend/dist/index.html" || ! -f "$PROJECT/.legoizer-frontend-revision" ]] || [[ "$(cat "$PROJECT/.legoizer-frontend-revision")" != "$SOURCE_REVISION" ]]; }; then
      (cd "$PROJECT/studio/frontend" && npm ci && npm run build)
    fi
  else
    bash "$PROJECT/studio/setup.sh" --python "$PYTHON_BIN" --torch "$TORCH" --profile "$PROFILE"
    printf '%s\n' "$FINGERPRINT" > "$PROJECT/.legoizer-env"
  fi
  REQUIRE_CUDA=(); [[ "$TORCH" != cu128 ]] || REQUIRE_CUDA=(--require-cuda)
  "$PROJECT/.venv/bin/python" "$PROJECT/studio/scripts/doctor.py" --profile "$PROFILE" "${REQUIRE_CUDA[@]}"
  if [[ "$PROFILE" == studio ]]; then
    printf '%s\n' "$SOURCE_REVISION" > "$PROJECT/.legoizer-frontend-revision"
    echo 'Restart any running Studio service to load the updated backend.'
  fi
  [[ "$ACTION" == run ]] || exit 0
  ACTION=train
fi
[[ -x "$PROJECT/.venv/bin/python" ]] || fail 'Run the installation command first.'
cd "$PROJECT"
case "$ACTION" in
  train) [[ "$BUNDLE" == /* && -f "$BUNDLE" ]] || fail 'Pass --bundle /absolute/path/job.zip'; exec .venv/bin/python -m studio.backend.executor.job train --bundle "$BUNDLE" "$@" ;;
  status|logs|cancel|result) exec .venv/bin/python -m studio.backend.executor.job "$ACTION" "$@" ;;
  *) fail "Unknown action: $ACTION" ;;
esac
