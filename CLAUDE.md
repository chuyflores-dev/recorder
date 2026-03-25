# Recorder — Claude Code Skill

Terminal session recorder for Claude Code demos.

## Project structure

```
.claude/skills/record/
  SKILL.md          — Skill definition (slash command interface)
  REFERENCE.md      — Technical reference for Claude
  scripts/
    recorder.sh     — Main implementation (bash)
```

## Conventions

- All recording logic lives in `recorder.sh` — keep it as a single script
- SKILL.md is the interface Claude sees; REFERENCE.md has deeper context
- Recordings output to `.claude/recordings/` (gitignored)
- Shell script uses `set -euo pipefail` and POSIX-compatible patterns
- Dependencies are auto-detected and installed where possible
