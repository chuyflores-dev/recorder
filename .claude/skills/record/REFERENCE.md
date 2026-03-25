# Record Skill Reference

## Prerequisites

The script handles dependency checks automatically:
- **tmux**: Required. The user MUST already be inside a tmux session. If not, the script will error and tell them how to start one. Do NOT attempt to start tmux yourself.
- **asciinema**: Auto-installed via brew (or pip3) if missing.
- **agg**: Optional, for GIF generation. If missing, GIF step is skipped. Install: `cargo install --git https://github.com/asciinema/agg`
- **ffmpeg**: Optional, for MP4 conversion. Install: `brew install ffmpeg`

## Output directory inference

By default, recordings go to `.claude/recordings/`. Override with `--dir <path>` when:

- The user specifies a path (e.g., "record to ~/Desktop") → use `--dir ~/Desktop`
- The user gives a name with a directory (e.g., "start /tmp/demo") → use the parent as `--dir` and the basename as the name
- The `RECORDER_DIR` env var is set → the script picks it up automatically, no `--dir` needed

## Terminal size

For consistent GIF/MP4 output, use `--cols` and `--rows` to control the recording terminal size:
```bash
scripts/recorder.sh --cols 120 --rows 35 start my-demo
```
Defaults: 120 columns, 35 rows.

## State management

The recorder tracks active sessions via a state file at `<recordings-dir>/.recorder_state`. This is project-scoped to avoid collisions when recording in multiple projects.

## Troubleshooting

### Stale state file
If the recorder claims a session is active but no tmux window exists:
```bash
scripts/recorder.sh clean
```
This removes the stale state file and lets you start a new recording.

### Recording window crashed
The `.cast` file is written incrementally. If the tmux window crashed, the recording up to that point is still saved. Run `list` to find it, then `gif` or `mp4` to convert.

### GIF generation failed
Retry manually:
```bash
agg recording.cast recording.gif
```
