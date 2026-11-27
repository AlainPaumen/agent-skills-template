# Design decisions

The context this was designed for: one developer, several Linux machines, opencode V2,
GitHub, several languages and frameworks, other agents possibly later. The goals: manage
skills centrally, let them evolve separately from projects, and keep only relevant skills
active in each session. Change any decision that doesn't fit you; each one is independent
enough to swap.

| # | Decision | Outcome |
|---|---|---|
| 1 | Where project skills live | In the project repo, `.agents/skills/` |
| 2 | Where activation lives | A committed `opencode.json` per project |
| 3 | How stacks are chosen | Detected once by `skills init`; `skills status` reports drift |
| 4 | How way of working is activated | `~/skills/wow` in the global opencode config; per-skill links into `~/.agents/skills` if another agent is added |
| 5 | Keeping machines in sync | 15-minute systemd user timer: fast-forward pull + notifications; daily status check |
| 6 | Library layout | One flat folder per technology; small focused skills; `vendor/` subfolder; prefixes; no loose `.md` at source roots; `metadata.covers` version |
| 7 | Skills from others | Own fetch script + `vendor.lock.json`; weekly update PR merged by hand; pinned by commit; tags for version-tied skills; package-bundled skills (TanStack Intent) per project |
| 8 | Someone else's workflow skills | Vendor standalone utilities; the process (spec, tickets, implementation) is your own |
| 9 | Migration | Clean slate: archive old skills, empty global folders, leave existing projects untouched |
| 10 | Repos | Private library at `~/skills`; private `skills-archive` at `~/skills-archive` |
| 11 | Global opencode config and plugins | `~/.config/opencode/opencode.json` links to `config/opencode.json`; plugins pinned to exact versions and bumped through the weekly PR; secrets only through `{env:}`/`{file:}`, enforced by scans |

## Why

1. **Project skills in the repo.** They describe the code, so they must match the branch you
   have checked out and be changed in the same commit as the code. A central copy would
   describe the wrong version on feature branches. Rule: *if the skill would need to change
   when the code changes, it belongs in the repo.*
2. **Committed `opencode.json`.** Plain `opencode` just works on every machine, it only uses
   documented features, and "this project uses python" is a fact about the code. Stack folder
   names are treated as a stable API; `status` flags broken paths.
3. **Detect once + drift check.** Correct lists without a script rewriting committed files.
4. **Global config line.** One line, no symlinks inside skill folders, nothing writes into the
   library. Precedence comes out right: global config < project config < `./.agents/skills` last.
5. **Timer.** With several machines the real risk is unpushed edits; only a background job
   catches those. It never merges, commits or pushes.
6. **Layout.** One folder per technology matches what detection can see. Small skills keep
   context small, because the agent only sees descriptions until it loads a skill. Loose `.md`
   files at a source root would become skills.
7. **Vendoring.** The own script writes exactly where the layout wants; no telemetry, no preview
   features. Updates arrive as a reviewable PR, because skills are instructions and sometimes
   scripts that the agent will run. Package-bundled skills must match the installed library
   version, which no central copy can do.
8. **One owner for the process.** Two spec workflows active at once means the agent has to guess
   which one to follow, and your process shouldn't change because someone else ships a release.
   Standalone utilities are safe to track.
9. **Clean slate.** Only skills proven useful come back. Global folders must be emptied, otherwise
   old skills keep loading next to the library.
10. **Private repos.** Your global config (MCP servers, providers) lives in the library, and you
    can write anything without license questions about vendored skills.
11. **Global config in the library.** It holds the `wow` line, plugins, providers and MCP servers:
    all things that must match on every machine. Left in `~/.config` it would drift.

## Precedence (lowest → highest)
`.claude/skills` · `.agents/skills` (discovered) · `~/.config/opencode/skills` ·
`.opencode/skills` · explicit `skills` entries: global config (`~/skills/wow`, via the linked
`config/opencode.json`) → project config (`~/skills/stacks/*`, then `./.agents/skills` last).
