---
name: record
description: Records terminal sessions of Claude Code demos via tmux and asciinema. Starts a new tmux window with asciinema recording, stops recordings, lists them, and converts to GIF or MP4. Use when the user wants to record, capture, or demo a Claude Code session, or convert existing recordings.
argument-hint: "start [name] | stop | status | list | clean | gif <file> | mp4 <file>"
disable-model-invocation: true
allowed-tools: Bash(bash *)
---

# Record a Claude Code demo session

Run the recorder script based on the user's request. See [REFERENCE.md](REFERENCE.md) for prerequisites, directory inference, and troubleshooting.

- Script: `${CLAUDE_SKILL_DIR}/scripts/recorder.sh`
- Default action: `start`
- Default output: `.claude/recordings/` in the project root

## Actions

### start [name]
```bash
${CLAUDE_SKILL_DIR}/scripts/recorder.sh start $ARGUMENTS
```
A new tmux window named 'recorder' is created. Tell the user to switch to it with: `Ctrl-b n` (next window) or `Ctrl-b w` (window list).
When they exit Claude Code in that window, recording stops automatically and a GIF is generated.

### stop
```bash
${CLAUDE_SKILL_DIR}/scripts/recorder.sh stop
```

### status
```bash
${CLAUDE_SKILL_DIR}/scripts/recorder.sh status
```

### list
```bash
${CLAUDE_SKILL_DIR}/scripts/recorder.sh list
```

### clean
Reset stale state if a previous recording crashed without cleanup:
```bash
${CLAUDE_SKILL_DIR}/scripts/recorder.sh clean
```

### gif / mp4 <file>
```bash
${CLAUDE_SKILL_DIR}/scripts/recorder.sh gif <file>
${CLAUDE_SKILL_DIR}/scripts/recorder.sh mp4 <file>
```

## Custom output directory
Detect the user's intent and pass `--dir <path>`:
```bash
${CLAUDE_SKILL_DIR}/scripts/recorder.sh --dir ~/Desktop start my-demo
```

## Important
- The user MUST be in a tmux session BEFORE running /record start. If not, tell them: `tmux new-session -s work`
- Do NOT try to attach to tmux or switch windows yourself — just inform the user
- After stop, mention the generated files (.cast and .gif) and their location
