#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${SCRIPT_DIR}/../../../.."
RECORDINGS_DIR="${RECORDER_DIR:-${PROJECT_DIR}/.claude/recordings}"
SESSION_NAME="recorder"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
DEFAULT_COLS=120
DEFAULT_ROWS=35

# Parse flags
COLS="$DEFAULT_COLS"
ROWS="$DEFAULT_ROWS"
while [[ "${1:-}" == --* ]]; do
  case "$1" in
    --dir)  RECORDINGS_DIR="$2"; shift 2 ;;
    --cols) COLS="$2"; shift 2 ;;
    --rows) ROWS="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

mkdir -p "$RECORDINGS_DIR"
STATEFILE="${RECORDINGS_DIR}/.recorder_state"

ensure_deps() {
  if ! command -v tmux &>/dev/null; then
    echo "Error: tmux is required but not installed."
    echo "Install with: brew install tmux"
    exit 1
  fi

  if ! command -v asciinema &>/dev/null; then
    echo "asciinema not found. Installing via brew..."
    if command -v brew &>/dev/null; then
      brew install asciinema
    elif command -v pip3 &>/dev/null; then
      pip3 install asciinema
    else
      echo "Error: Cannot auto-install asciinema. Install manually: brew install asciinema"
      exit 1
    fi
  fi
}

require_tmux_session() {
  if [[ -z "${TMUX:-}" ]]; then
    echo "Error: Not inside a tmux session."
    echo ""
    echo "The recorder needs tmux to open new windows/panes for recording."
    echo "Start a tmux session first, then run this command again:"
    echo ""
    echo "  tmux new-session -s work"
    echo ""
    echo "Or attach to an existing one:"
    echo ""
    echo "  tmux attach"
    exit 1
  fi
}

usage() {
  cat <<EOF
Usage: recorder <command> [options]

Commands:
  start [name]    Start a tmux session and record terminal via asciinema
  stop            Stop recording, convert to GIF, and close the tmux session
  status          Show if a recording is in progress
  list            List all recordings
  clean           Remove stale state file from a crashed session
  gif <file>      Convert a .cast file to GIF
  mp4 <file>      Convert a .cast file to MP4

Options:
  --dir <path>    Override recordings directory
  --cols <n>      Terminal columns for recording (default: $DEFAULT_COLS)
  --rows <n>      Terminal rows for recording (default: $DEFAULT_ROWS)

Environment:
  RECORDER_DIR    Directory for recordings (default: .claude/recordings/)
EOF
}

start_recording() {
  ensure_deps
  require_tmux_session

  local name="${1:-recording_${TIMESTAMP}}"
  local cast_file="${RECORDINGS_DIR}/${name}.cast"

  # Check if a recording is already running
  if [[ -f "$STATEFILE" ]]; then
    local old_cast
    old_cast=$(cat "$STATEFILE")
    # Verify the tmux window actually exists
    if tmux list-windows -F '#{window_name}' 2>/dev/null | grep -q "^${SESSION_NAME}$"; then
      echo "Error: A recording session is already running. Stop it first."
      echo "Current recording: ${old_cast}"
      exit 1
    else
      echo "Warning: Stale state file found (tmux window gone). Cleaning up."
      rm -f "$STATEFILE"
    fi
  fi

  # Check if tmux window name is already taken
  if tmux list-windows -F '#{window_name}' 2>/dev/null | grep -q "^${SESSION_NAME}$"; then
    echo "Error: A tmux window named '${SESSION_NAME}' already exists."
    echo "Close it first or use 'stop' / 'clean'."
    exit 1
  fi

  # Store state
  echo "$cast_file" > "$STATEFILE"

  # Build the command that runs in the new tmux window
  local script
  script="stty cols ${COLS} rows ${ROWS}; "
  script+="asciinema rec --stdin -c 'claude' '${cast_file}'"
  script+=" && echo 'Recording saved: ${cast_file}'"
  script+=" && { command -v agg &>/dev/null && echo 'Generating GIF...' && agg '${cast_file}' '${cast_file%.cast}.gif' && echo 'GIF saved: ${cast_file%.cast}.gif' || true; }"
  script+="; rm -f '${STATEFILE}'"
  script+="; echo 'Press any key to close...'; read -n1"

  # Create a new tmux window in the current session
  tmux new-window -n "$SESSION_NAME" "$script"

  echo "Recording started: ${cast_file}"
  echo "Terminal size: ${COLS}x${ROWS}"
  echo "A new tmux window '${SESSION_NAME}' has been created with Claude Code recording."
  echo "Switch to it with: Ctrl-b n (next window) or Ctrl-b w (window list)"
  echo ""
  echo "When you exit Claude Code in that window, recording stops automatically."
}

stop_recording() {
  if [[ ! -f "$STATEFILE" ]]; then
    echo "No recording in progress."
    exit 1
  fi

  local cast_file=""
  cast_file=$(cat "$STATEFILE")

  # Kill the recorder tmux window (not the whole session)
  tmux kill-window -t "$SESSION_NAME" 2>/dev/null || true
  rm -f "$STATEFILE"

  if [[ -n "$cast_file" ]]; then
    echo "Recording stopped: ${cast_file}"
    if [[ -f "$cast_file" ]] && command -v agg &>/dev/null; then
      echo "Generating GIF..."
      agg "$cast_file" "${cast_file%.cast}.gif"
      echo "GIF saved: ${cast_file%.cast}.gif"
    fi
  else
    echo "Recording stopped."
  fi
}

show_status() {
  if [[ -f "$STATEFILE" ]]; then
    local cast_file
    cast_file=$(cat "$STATEFILE")
    # Verify tmux window is actually alive
    if tmux list-windows -F '#{window_name}' 2>/dev/null | grep -q "^${SESSION_NAME}$"; then
      echo "Recording is active."
      echo "Output: ${cast_file}"
      echo "Switch to it: Ctrl-b w (window list) → select '${SESSION_NAME}'"
    else
      echo "Warning: State file exists but recorder window is gone."
      echo "Expected output: ${cast_file}"
      echo "Run 'clean' to reset, or check if the .cast file was saved."
    fi
  else
    echo "No recording in progress."
  fi
}

clean_state() {
  if [[ -f "$STATEFILE" ]]; then
    local cast_file
    cast_file=$(cat "$STATEFILE")
    rm -f "$STATEFILE"
    # Also kill orphaned tmux window if it exists
    tmux kill-window -t "$SESSION_NAME" 2>/dev/null || true
    echo "Cleaned up stale state."
    echo "Previous recording file: ${cast_file}"
    [[ -f "$cast_file" ]] && echo "The .cast file exists and can still be converted."
  else
    echo "Nothing to clean. No active state file."
  fi
}

convert_to_gif() {
  local file="$1"
  [[ -f "$file" ]] || file="${RECORDINGS_DIR}/${1}"
  if [[ ! -f "$file" ]]; then
    echo "Error: File not found: $1"
    exit 1
  fi
  if ! command -v agg &>/dev/null; then
    echo "Error: agg is required. Install with: cargo install --git https://github.com/asciinema/agg"
    exit 1
  fi
  agg "$file" "${file%.cast}.gif"
  echo "GIF saved: ${file%.cast}.gif"
}

convert_to_mp4() {
  local file="$1"
  [[ -f "$file" ]] || file="${RECORDINGS_DIR}/${1}"
  if [[ ! -f "$file" ]]; then
    echo "Error: File not found: $1"
    exit 1
  fi
  if ! command -v ffmpeg &>/dev/null; then
    echo "Error: ffmpeg is required. Install with: brew install ffmpeg"
    exit 1
  fi
  local gif_file="${file%.cast}.gif"
  [[ -f "$gif_file" ]] || convert_to_gif "$file"
  ffmpeg -i "$gif_file" -movflags faststart -pix_fmt yuv420p -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" "${file%.cast}.mp4" -y
  echo "MP4 saved: ${file%.cast}.mp4"
}

list_recordings() {
  if compgen -G "${RECORDINGS_DIR}/*.cast" >/dev/null 2>&1; then
    echo "Recordings in ${RECORDINGS_DIR}:"
    echo ""
    for f in "${RECORDINGS_DIR}"/*.cast; do
      local base="${f%.cast}"
      local size=$(du -h "$f" | cut -f1)
      local has_gif=""; [[ -f "${base}.gif" ]] && has_gif=" [GIF]"
      local has_mp4=""; [[ -f "${base}.mp4" ]] && has_mp4=" [MP4]"
      echo "  $(basename "$f") (${size})${has_gif}${has_mp4}"
    done
  else
    echo "No recordings found in ${RECORDINGS_DIR}"
  fi
}

case "${1:-}" in
  start)   start_recording "${2:-}" ;;
  stop)    stop_recording ;;
  status)  show_status ;;
  list)    list_recordings ;;
  clean)   clean_state ;;
  gif)     convert_to_gif "${2:?Usage: recorder gif <file.cast>}" ;;
  mp4)     convert_to_mp4 "${2:?Usage: recorder mp4 <file.cast>}" ;;
  *)       usage ;;
esac
