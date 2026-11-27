# Setup tests

Run once, on the first machine, after `bootstrap.sh`. Each takes a few minutes.
Record the result in the table at the bottom.

## 1. Is `skills` in the global config read?
```bash
skills new wow skill-check          # creates ~/skills/wow/wow-skill-check/SKILL.md
mkdir -p /tmp/t1 && cd /tmp/t1 && git init -q && opencode
```
Ask: *"List the skills you have available."* `wow-skill-check` must be listed.

- **Pass:** keep decision 4 as is.
- **Fail:** fall back to per-skill links. Run
  `mkdir -p ~/.agents/skills && for d in ~/skills/wow/*/ ~/skills/wow/vendor/*/; do ln -sfn "$d" ~/.agents/skills/; done`
  and repeat. `skills status` accepts links that point into `~/skills`. Re-run the loop after
  adding a way-of-working skill (or add it to `scripts/sync.sh`).

Delete the test skill afterwards: `rm -r ~/skills/wow/wow-skill-check`.

## 2. What ID does a nested (vendored) skill get?
After `skills vendor update`, start opencode in `/tmp/t1` again and ask for the skill list.
Look at the vendored skills, e.g. `handoff`.

- **Listed as `handoff`:** keep the `vendor/` subfolders.
- **Listed as `vendor/handoff` or similar:** IDs include the path. Move vendored skills up one
  level (drop `vendor/` from every `dest` in `vendor.lock.json`), so IDs stay clean and
  permission patterns like `"react-*"` keep working.

Also check that `grill-me` and `handoff` are *not* offered automatically: they set
`disable-model-invocation: true`, so you load them by asking for them by name.

## 3. Are the tracked upstream versions current?
`vendor.lock.json` tracks fixed release tags (e.g. `v1.3.2` for mattpocock/skills). Check the
latest tags and move `track` forward if you want newer releases:
```bash
git ls-remote --tags https://github.com/mattpocock/skills.git | tail -3
git ls-remote --tags https://github.com/shadcn-ui/ui.git | grep -o 'shadcn@[0-9.]*$' | sort -V | tail -1
```

## 4. Project precedence
```bash
mkdir -p /tmp/t4 && cd /tmp/t4 && git init -q && echo '{}' > package.json
skills init
skills new project handoff          # same ID as Matt's vendored handoff
```
Give it a distinctive description, start opencode and ask which `handoff` skill it has.
The project version must win. Then delete `/tmp/t4`.

## 5. Is a linked global config read, and does the plugin load?
```bash
ls -l ~/.config/opencode/opencode.json     # must point to ~/skills/config/opencode.json
cd /tmp/t1 && opencode
```
Check: your provider and model work, MCP servers connect, `wow-skill-check` (test 1) is listed,
and any plugins you listed in `config/opencode.json` are active.

- **Fail** (settings missing): opencode doesn't follow the link. Fall back to a copy:
  replace the link with `cp ~/skills/config/opencode.json ~/.config/opencode/` and add the same
  `cp` to `scripts/sync.sh` after the pull (edits then go to the library file only).

## 6. Does opencode write to its global config?
Change something in the app that is saved globally (e.g. switch the default model or theme),
then run `git -C ~/skills status`.

- **Nothing changed:** fine.
- **`config/opencode.json` changed:** expected with a linked file. Commit it if you want it on
  every machine, or `git -C ~/skills checkout config/opencode.json` to undo. The timer will remind
  you if you forget. Theme and keybinds belong in `tui.json`, which stays per machine.

| Test | Date | Result | Action taken |
|---|---|---|---|
| 1 Global config read | | | |
| 2 Nested IDs | | | |
| 3 Upstream versions | | | |
| 4 Project precedence | | | |
| 5 Linked global config + plugin | | | |
| 6 Writes to global config | | | |
