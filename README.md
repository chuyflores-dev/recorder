# Recorder

A Claude Code skill for recording terminal sessions. Captures Claude Code demos via tmux + asciinema and converts them to GIF or MP4.

![Demo](assets/demo.gif)

## Features

- Record terminal sessions from inside Claude Code
- Automatic tmux window management
- Export to `.cast`, `.gif`, and `.mp4`
- Configurable terminal dimensions
- Auto-installs asciinema if missing

## Prerequisites

- **tmux** — you must be inside a tmux session (`tmux new-session -s work`)
- **asciinema** — auto-installed if missing
- **agg** (optional) — for GIF generation: `cargo install --git https://github.com/asciinema/agg`
- **ffmpeg** (optional) — for MP4 conversion: `brew install ffmpeg`

## Installation

Clone this repo into your project and the skill is available immediately:

```bash
git clone https://github.com/ChuyFlores/Recorder.git
cd Recorder
```

Or copy the `.claude/skills/record/` directory into any project's `.claude/skills/`.

## Usage

Inside Claude Code, use the `/record` slash command:

```
/record start [name]    # Start recording in a new tmux window
/record stop            # Stop the active recording
/record status          # Check if a recording is running
/record list            # List all saved recordings
/record gif <file>      # Convert .cast to GIF
/record mp4 <file>      # Convert .cast to MP4
/record clean           # Reset stale state from a crashed session
```

### Options

```
--dir <path>    Override output directory (default: .claude/recordings/)
--cols <n>      Terminal width (default: 120)
--rows <n>      Terminal height (default: 35)
```

### Environment variables

| Variable | Description |
|---|---|
| `RECORDER_DIR` | Override default recordings directory |

## How it works

1. `/record start` creates a new tmux window running `asciinema rec -c 'claude'`
2. You switch to that window and use Claude Code normally
3. When you exit Claude, the recording stops and a GIF is auto-generated
4. Use `/record stop` to end early, or `/record list` to browse recordings

## License

MIT
