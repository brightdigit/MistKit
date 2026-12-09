---
name: project_agents_dir_canonical_claude_symlink
description: ".agents/ is the canonical in-repo agent directory and .claude is a relative symlink to .agents (mirroring CLAUDE.md -> AGENTS.md)"
metadata:
  node_type: memory
  type: project
---

All in-repo agent configuration — `skills/`, `docs/`, `memory/`, `hooks/`, `settings.json`, and `agent-notes.md` — lives under **`.agents/`**, and **`.claude` is a relative symlink to `.agents`** (git mode `120000`), matching the existing `CLAUDE.md -> AGENTS.md` convention.

**Why:** Previously, `.agents/skills/` held 12 skills while `.claude/` held `docs/`, `memory/`, `hooks/`, `settings.json`, `agent-notes.md`, 12 per-skill symlinks back to `../../.agents/skills/*`, and 1 unlinked skill (`fix-lint`) that non-Claude agents could not discover. Unifying under `.agents/` with `.claude -> .agents` eliminates the split and per-skill symlinks.

**How to apply:**
- Write new skills, docs, memory files, and hooks under `.agents/`.
- Keep `.gitignore` ignoring both `.agents/` and `.claude/` local runtime files (`settings.local.json`, `scheduled_tasks.lock`, `worktrees/`), since git checks ignore rules against the real `.agents/` path on disk.
- Reference `.agents/...` in scripts and hooks (e.g. `Scripts/lint.sh`, `.agents/settings.json`) so they work even on Windows checkouts with `core.symlinks=false`.
