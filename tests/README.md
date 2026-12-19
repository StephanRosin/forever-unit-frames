# Running the offline tests

Run these commands from the addon directory with Bash and Lua 5.1.

| Command | Scope |
| --- | --- |
| `tests/run` | Quick checks for startup, frames, combat, settings and the wiki |
| `tests/run --list` | Available topics and file counts |
| `tests/run @focus` | Focus visibility and highlighting |
| `tests/run -j 4 @auras @party` | Aura and party tests, with overlaps run once |
| `tests/run @cells @buffs` | Raid cells, indicators and buff tracking |
| `tests/run aura_container` | Files whose names contain `aura_container` |
| `tests/run -j 4 --all` | Every test file, as run by `tools/release` |

Combine topics and filename fragments in one invocation. A selector that matches
nothing fails the run. For changes to shared code, include the relevant topics
or run the full suite. Use a single invocation with up to four workers to keep
memory bounded.

New `tests/test_*.lua` files join the full run automatically. In `groups.lua`,
a topic stem such as `raid_cell` includes `test_raid_cell.lua` and
`test_raid_cell_*.lua`. The quick run uses exact names. It also checks that
every test belongs to at least one topic.
