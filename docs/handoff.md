# Handoff: Spiral Drillers

Read this file first, then `CLAUDE.md`, `docs/gdd.md`, and `docs/architecture.md`. This file is the current state and the work queue. Keep it up to date as you finish items.

## Repo and tools
- Repo: `C:\Dev\my-game`. Branch `main`, latest commit `6d35036`. Nothing has been pushed.
- Stack: Luau with `--!strict` in every module. Rojo 7.7.1 syncs `src/` into Roblox Studio. Tools are pinned in `rokit.toml`; run `rokit install` to get them.
- Format: `stylua src`. Lint: `selene src`. Sync: `rojo serve`. Tools live in `%USERPROFILE%\.rokit\bin`.
- Line endings are CRLF. Run `stylua src` before every commit.
- Tests run inside Play Server: `require(game:GetService("ServerScriptService").Server.Tests.TestRunner)(nil, 5)`. The last run was 240 passed, 0 failed.

## Architecture rules (from CLAUDE.md)
- The server is authoritative. The client sends requests and shows state.
- Never trust currency, stats, or positions from the client. Validate on the server.
- Player-written text goes through TextService filtering.
- No secrets in code or in the repo.
- Remote pattern: `Shared/Remotes/Names.luau` → `Validators.luau` → `Server/Net/Limits.luau` → `Server/Net/Router.luau` → `Remotes.luau`.
- Pure logic modules take injected clocks and RNG and return `(ok, reason)`. Each has a unit test.
- The save schema is version 3. A new save field needs a `Migrations` step and a version bump in `PlayerDefaults`.

## Working rules
- Keep moving through the build order without asking for permission to start a phase.
- Work on a branch per feature (`feat/<name>`). Commit, then `git merge --ff-only` into `main`.
- Ask before pushing, deleting a branch, or deleting files that hold work.
- If something blocks you, say what it is and why.
- After any change to server sync, the join path or a remote, run Play and check the console for `[Net] handler_error`. The unit tests do not run the sync path, and a broken `sync` once blanked the HUD for every player while all 259 tests passed.
- Commit messages: write the message to a file with UTF-8 without BOM, then `git commit -F <file>`. Inline `-m @'...'@` breaks on Windows.
- The commit trailer is `Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>` for commits so far. Ask which trailer to use from now on.

## Studio and Rojo
- Place: `throwaway-test.rbxl`, instance `a9567b25-1cbf-435c-a0c8-6dfebe8975f3`. Do not use the AutoRecovery copy.
- After any Rojo restart, the user must click **Connect** on the Rojo prompt in the throwaway-test window. Confirm Studio has your change before testing (read the module source inside Studio).
- You cannot click in Studio yourself. Anything that needs Play, a screenshot, or a click goes to the user.
- The place has a default SpawnLocation. World code moves it to (0, 0.5, 60). Leave it.
- The place has an unidentified Model named `moneymuve` that is not from this repo. Do not change it without asking.
- DataStore saves cannot be tested until the place is published. That needs the user.

## What is built (all on main)
1. Data layer, shared config, networking, DataService with a session lock, and migrations.
2. Mining and economy: `Mining`, `Economy`, `Ores`, `Drops`, `Drills`, `Gear` (stats rolled from a rarity budget), `Weighted`.
3. Bosses: `BossFight` (pure), `BossRoom` (respawn after 120 s; payout splits the bonus by damage; everyone online at the layer unlocks the next layer; contributors get a Descent Drill).
4. Base: `Base` (Vault, slots, Gunmen income, 7200 s offline cap). Gunmen: Scout (layer 1, $300) and Brawler (layer 2, $1500). Slots start at 4, max 12; slot N costs `250*(N-3)`.
5. Playable slice: ProximityPrompts on the world send requests; `Actions` holds the logic; `View` builds the state; `Hud` shows it.
6. Equip best drill; join notices; a pending-notice queue delivered when the client asks.
7. Map (`World.luau`, built at runtime under `Workspace.World`): floating island, dig pit with three terraces (one per layer), boss blocks, DRILLS (buy, equip), SELL (sell, Vault deposit and withdraw), FUSE (Gunmen hire, fusion pads), SPIRAL SHOP (Robux placeholder), and a showcase row of three pedestals. LIFT was removed; its space is the showcase.
8. Fusion (`Economy/Fusion.luau`, pure): three matching items (same id and rarity, not Mythic) become one of the next rarity. Drills get new stats at the higher budget. Gunmen keep their id and earn more. Equipped or placed items keep their place. The server picks the three; the client sends only `kind`.
9. Hideouts (`Base/Hideouts.luau`, pure): one of 8 plots per player per server. A saved plot (`data.hideout`) is reused if free. Each plot has 12 slot pads. The roof label reads "BASE 0N - Taken/Free" and shows no names. The buy-slot prompt sits at each plot; the client enables only the owner's. `RequestBuySlot` is refused with a notice when the player has no plot on this server.
10. Feedback (`Shared/Config/Feedback.luau`, `client/Fx/Effects.luau`): after each successful action, the server sends an `Effect` kind to the acting player, and the client plays a particle burst and a sound. The six sounds are free Creator Store audio. They load in Studio; nobody has listened to them.
11. HUD styling: rounded panels, cyan outline. A brand-new save gets a tip about the dig-then-sell loop.
12. Hideout houses: `ServerStorage.Templates.House` is a free cottage with its scripts removed. It lives in the place file only; Rojo does not sync ServerStorage. Without the template, the greybox house is used.

## Work queue (in order)
Each item lists what to do, what to check, and whether it needs the user.

**Q1. Dig-loop tuning** (done: 1 s server dig cooldown; a new player's first Scout lands at about minute 2 to 4, inside the 10-minute goal)
- Tune ore values and drop rates in `Ores.luau`, `Drops.luau`, `Drills.luau`.
- Goal: a new player reaches their first Gunman and sells their first load within about 10 minutes of normal play.
- Report the numbers you measured. Update the tests that assert the old values.

**Q2. Label overlap** (done: short station signs and a narrower sign box; checked on screen)
- Gunmen hire labels at FUSE and the Sell/Deposit/Withdraw labels at SELL overlap at close range.
- Fix in `World.luau` (billboard size, offsets, or fewer labels). Keep the Info notices.

**Q3. Steal mechanic (build-order step 7)** (MVP built: `Steal/Steal.luau` rules with 13 tests, server flow in `init.server.luau`, steal prompt per plot. NOT yet tested with two players. The success path needs a victim older than 30 minutes, so test it with the new-player rule in mind. Gunmen defense, drill speed, and cross-server robbery are still to do)
- Read the steal section of `docs/gdd.md` first.
- `RequestStealStart` and `RequestStealCancel` already exist in `Names.luau`. Check `Limits.luau` and `Validators.luau` for them.
- Put the rules in a pure module with injected clock and RNG, and test it: who can steal from whom, how much, what the Vault protects, cooldowns, and cancellation.
- Server validates everything. The client only requests and shows progress.
- Needs a two-player test in Play to confirm.

**Q4. Leaderboards and TextService (step 8)** (in-server leaderstats done. Global board code is written in `Game/GlobalBoard.luau`, writing Wealth to the OrderedDataStore `GlobalWealth` on autosave, leave, and shutdown. It needs the user to register `GlobalWealth` in Creator Hub, set the stat to `Wealth`, turn on Active leaderboard, and publish. TextService has nothing to filter yet, since there is no player-written text)
- Add leaderboards from DataStore or OrderedDataStore. Read the current Roblox docs with the best-practices tool before you pick one.
- Any player-written text goes through TextService filtering.
- Needs the place to be published before the DataStore part can run.

**Q5. Input and UI polish (step 9)**
- Use the Input Action System (not `UserInputService` for gameplay) and the current UI guidance.

**Q6. Fused drill names**
- A fused drill keeps its original name even when its rarity rises. Pick a naming rule (for example, the new rarity prefix) and apply it in `Fusion` or `View`, with a test.

**Q7. Station models** (needs user approval before inserting)
- DRILLS, SELL, FUSE, and SPIRAL SHOP are still greybox.
- Search Creator Store for free models. The user must approve each insert, since inserting another creator's asset brings it into the place.

**Q8. Ore models** (needs user approval, same as Q7)
- Dig spots have no ore models yet.

## Blocked on the user (do not start these yourself)
- Publish the place so DataStore saves can be tested.
- Robux product IDs and what each should grant, for the Spiral Shop.
- What the three showcase pedestals should show.
- Listen to the six sound effects in `Shared/Config/Feedback.luau` and say which to swap.
- Confirm what the `moneymuve` model in the place is, and whether it can be removed.

## Known open issues
- Plot assignment is per server. A player on another server may get a different plot.
- Player2's own client was not checked for the buy prompt. Only Player1's was.
- The asset ID `rbxassetid://203785492` gave "Asset type does not match" warnings earlier. Not traced.
- Video references (for later polish): Blender scale and character modeling; ScreenGUI basics; particle emitter basics; sound effects by script; the mining simulator series. None have been watched.

## Design choices already made
- FUSE is the merge station described above.
- SPIRAL OUTPOST is now SPIRAL SHOP: Robux items, placeholder until the products exist.
- LIFT is gone. Its space is the showcase row.
