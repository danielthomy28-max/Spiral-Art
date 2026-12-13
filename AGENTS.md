# Agent instructions

This repo is a Roblox game (Luau, Rojo, Roblox Studio).

Before you change anything, read these in order:
1. `CLAUDE.md`: architecture rules and commands. These are binding.
2. `docs/handoff.md`: current state, the work queue, and what is blocked on the user.
3. `docs/gdd.md`: design. `docs/architecture.md`: architecture and save schema.

Rules that apply to every task:
- Server authority: the server validates every currency, stat, and position. The client only requests.
- Every module starts with `--!strict`. Run `stylua src` and `selene src` before committing.
- Work on a branch named `feat/<name>`. Commit, then `git merge --ff-only` into `main`.
- Do not push. Ask before deleting a branch or a file that holds work.
- You cannot run Roblox Studio. Anything that needs Play, a click, or a screenshot goes back to the user with exact steps.
- Do not insert Creator Store assets without the user's approval.
- Do not change the `moneymuve` model or the place's SpawnLocation except through code in `World.luau`.
- Keep personal information and credentials out of the repo, commits, and comments.
