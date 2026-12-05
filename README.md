# agent-skills template

A central library of agent skills for [opencode](https://opencode.ai), kept at `~/skills` on
every machine you work on. Manage skills in one place, let them evolve separately from your
projects, and give each session only the skills that project needs.

The design and the reasons behind each choice are in [docs/DECISIONS.md](docs/DECISIONS.md).

## Three layers

| Layer | Lives in | Active in | Wins over |
|---|---|---|---|
| **Way of working** | `~/skills/wow/` | every project (global opencode config) | — |
| **Stack** | `~/skills/stacks/<tech>/` | projects that list it in their `opencode.json` | way of working |
| **Project** | the project repo's `.agents/skills/` | that project only (listed last) | everything |

Skills you take from others sit in a `vendor/` subfolder of their layer and are pinned in
`vendor.lock.json`. Never edit them: put your own rules in a `*-house-rules` skill next to them.

```
~/skills/
  wow/                     wow-* skills + vendor/
  stacks/<tech>/           <prefix>-* skills + vendor/
  config/opencode.json     global opencode config (linked from ~/.config/opencode/)
  detect.json              how `skills init` recognises stacks
  vendor.lock.json         upstream skills, pinned by commit
  bin/skills               the CLI (Python 3.9+, standard library only)
  scripts/                 bootstrap.sh, sync.sh, hooks/pre-commit (secret scan)
  systemd/                 15-minute sync timer
  templates/               SKILL.md, project AGENTS.md
  docs/                    documentation (never put .md files at a source root)
```

Requirements: Linux with a systemd user session (cron works too), git, Python 3.9+,
the [GitHub CLI](https://cli.github.com/), and opencode V2.

## Quick start

**1. Make your own private copy.** Click **Use this template → Create a new repository**, name it
`agent-skills` and make it **private** (your global config, including MCP servers, will live in it).
Or from the command line, plus an empty private repo for old skills:
```bash
gh auth login                      # include the `workflow` scope when asked
gh repo create agent-skills --private --template AlainPaumen/agent-skills-template
gh repo create skills-archive --private --add-readme
```

**2. Let the weekly update job open pull requests.** In your new repo:
*Settings → Actions → General → Workflow permissions* → tick
**Allow GitHub Actions to create and approve pull requests**.

**3. Set up your first machine.**
```bash
gh repo clone <you>/agent-skills ~/skills
bash ~/skills/scripts/bootstrap.sh <you>
```
The bootstrap script clones the archive, puts `skills` on your PATH, activates the secret-scan
hook, links `~/.config/opencode/opencode.json` to the library (merging your existing settings in
first and backing up the old file), enables the sync timer and shows old skills you could archive.

**4. Fetch the upstream skills and commit.**
```bash
cd ~/skills
skills vendor update               # review what it fetched, then:
git add -A && git commit -m "Initial vendor fetch and machine config" && git push
```

**5. Run the checks in [docs/SETUP-TESTS.md](docs/SETUP-TESTS.md).** They take a few minutes and
confirm that your opencode version behaves the way this design assumes.

**More machines:** steps 3 and a `skills status` afterwards.

### Clean slate (optional)
`skills archive` shows every skill in your global skill folders and in existing projects;
`skills archive --apply` copies them all to `~/skills-archive`, then empties the global folders so
old skills stop loading next to the library. Projects are only copied, never changed.

## Daily use
| I want to… | Command |
|---|---|
| Set up a new project | scaffold the code, then `skills init` → review, commit `opencode.json` and `AGENTS.md` |
| Write a skill | `skills new wow commits` · `skills new react forms` · `skills new project deploy` |
| See if anything needs attention | `skills status` (also runs daily from the timer) |
| Pull upstream updates now | `skills vendor update` → review `git diff` → commit |
| Add an upstream skill | add an entry to `vendor.lock.json`, `skills vendor update <name>`, review, commit |
| Add or change a global plugin, provider or MCP server | edit `~/skills/config/opencode.json`, commit, push |
| Bump plugin pins now | `skills plugins update` → review → commit |
| Archive old skills | `skills archive` (dry run) → `skills archive --apply` |

Start opencode from the project folder that holds `opencode.json`, so `./.agents/skills` resolves.
Projects are looked for under `~/repos`; set `SKILLS_PROJECTS_DIR` (colon-separated) to change that.

### Naming
- Way of working: `wow-<name>`
- Stack: `<stack>-<name>`, except python which uses `py-<name>`
- Project: no prefix (reusing a stack skill's name is a deliberate override)
- Vendored: upstream name, unchanged

### When to write a skill
When you've corrected the agent on the same thing twice, or caught yourself re-explaining
something. Prefer small, focused skills: the agent only sees descriptions until it loads one,
so the description must say what the skill does and when to use it.

### Moving a skill up a layer
A skill starts in a project. When a second project wants it (`skills status` lists
"promotion candidates"), make it generic, move it to `stacks/<tech>/` with the prefix,
and delete it from the projects.

Skills that a component registry installs into projects (for example a shadcn registry whose
components bring their own skills) are the exception: they travel with the component code, so
`status` doesn't offer them for promotion. It recognises them by `metadata.origin` in their
frontmatter (e.g. `origin: "@acme"`), or by a name prefix listed under `registry_skills` in
`detect.json`. Point the registry items' `target` at `.agents/skills/` so they rank like project skills.

## Global config, plugins and secrets
`~/.config/opencode/opencode.json` is a link to `~/skills/config/opencode.json`, so the
way-of-working skills, plugins, providers, MCP servers and permissions are the same on every
machine and versioned in git. Keep that file plain JSON (no comments): the scripts rewrite it.

**Plugins** go in `"plugins"` (the V2 key) and are always pinned to an exact version
(`"some-plugin@1.2.3"`). A bare name stays on whatever each machine first installed; a range or
`@latest` updates itself without review. A plugin is code that runs inside opencode, so bumps
arrive through the weekly PR with links to the release notes. A project can switch a global
plugin off with `"plugins": ["-<plugin-id>"]` in its own config.

**Secrets never go in the library.** Provider keys added through opencode's login flow live in
opencode's own credential store, not in the config. Anything else uses a placeholder:
```jsonc
"apiKey": "{env:SOME_API_KEY}"
"headers": { "Authorization": "{file:~/.config/opencode/secrets/github-mcp}" }
```
Keep `~/.config/opencode/secrets/` per machine with `chmod 600`. `skills setup-global`,
`skills status` and the pre-commit hook all refuse literal keys and tokens.
For local MCP servers use commands on your PATH or `npx`, not `/home/<you>/...` paths.

## Updates
- **Your machines:** the timer fast-forwards `~/skills` every 15 minutes and notifies you about
  conflicts, unpushed commits or old uncommitted edits. It never merges, commits or pushes.
  Log: `~/.local/state/agent-skills/sync.log`.
- **Upstream skills and plugins:** a GitHub Action runs every Monday and opens (or refreshes) one
  PR, "Update vendored skills and plugins", with warnings for new shell commands, scripts, URLs
  and tool permissions. Merge it and every machine picks it up. To move to a new upstream release,
  change `track` in `vendor.lock.json`. Set the repository variable `SKILLS_UPDATES` to `off` to
  pause it.
- **Package-bundled skills (e.g. TanStack Intent):** not vendored. Each project runs
  `npx @tanstack/intent@latest install`; `init` and `status` remind you.

## What's included by default
`vendor.lock.json` starts with a few skills from
[mattpocock/skills](https://github.com/mattpocock/skills) (grilling, handoff, prototyping,
bug diagnosis, retros, domain modelling) and the official
[shadcn/ui skill](https://ui.shadcn.com/docs/skills). Nothing is copied into this template: they
are fetched from their own repos, under their own licenses, when you run `skills vendor update`.
Remove the entries you don't want.

## License
MIT for the scripts and docs in this repository; see [LICENSE](LICENSE).
