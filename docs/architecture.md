# Architecture: Spiral Drillers

Status: Draft v0.1. Phase 2 (architecture). This doc turns the GDD (`docs/gdd.md`) into a technical plan. It covers layout, data, networking, and the systems that have to be right before content is added.

Roblox APIs were checked against the current best practices (updated 2026-12-10). Older patterns are listed under "Avoid" so nobody reaches for them by habit.

## 1. Principles

1. **Server owns the truth.** The server decides cash, drops, depth, Vault contents, steal results, and boss damage. The client sends requests and renders replies. This matches the rules in `CLAUDE.md`.
2. **Data before code.** Layers, ores, drills, drop tables, and Gunmen are plain Luau tables. Adding a layer should mean adding data, not editing logic.
3. **Two kinds of tuning.** Content that is fixed by design lives in Luau modules. Numbers we expect to tweak live in ConfigService (section 7). Each number has exactly one home.
4. **Use Roblox systems before writing our own.** Server Authority, the Input Action System, ConfigService, and TextService are built in. We build only what makes this game unique.
5. **Never trust the client, and never silently lose player data.** Every save is versioned, and failures are logged and retried.

## 2. Roblox systems we will use

| Need | Use | Avoid |
|---|---|---|
| Authoritative gameplay and movement checks | **Server Authority** (`Workspace.AuthorityMode = Server`) with client prediction for movement and digging feel | `BasePart:SetNetworkOwner()` for anti-cheat; server-side speed/teleport checks written by hand |
| Player input (dig, sprint, buy, steal, prompts) | **Input Action System** (`InputContext`, `InputAction`) in ReplicatedStorage | `ContextActionService:BindAction()` (being sunset); raw `UserInputService.InputBegan` for gameplay |
| Input prompts and layout | `UserInputService.PreferredInput` | `TouchEnabled` checks; `LastInputType` switching |
| Live tuning (prices, drop rates, offline cap, steal %) | **ConfigService** | Hard-coding tunables, or a DataStore used as a config |
| Player-written text (base names, signs) | **TextService** filtering | Unfiltered text, ever |
| Player save data | **DataStore** with `User_<UserId>` keys and `UpdateAsync` | Keys made from names; one shared key for many players |
| Global leaderboards (deepest layer, total cash) | **OrderedDataStore** | Custom per-friend `GetAsync` reads |
| Sounds | **Audio API** (`AudioPlayer`, `AudioEmitter`) | `Sound`, `SoundGroup`, `SoundEffect` |
| Character movement | Start with the default character. Evaluate **Character Controller Library** only if the default movement can't feel right | Editing `Humanoid.WalkSpeed` or `JumpPower` as the main speed system |
| Paid random items (future) | **PolicyService** check and numeric odds on every purchase | Paid random rolls with no policy check |

## 3. Project layout

Rojo maps `src/` to these services (see `default.project.json`):

| Folder | Roblox location | Runs as | Contents |
|---|---|---|---|
| `src/server/` | `ServerScriptService/Server` | Server | Authoritative systems (below) |
| `src/client/` | `StarterPlayer/StarterPlayerScripts/Client` | Client | UI, input, effects, camera |
| `src/shared/` | `ReplicatedStorage/Shared` | Both | Config data, types, shared utilities, the Input Action definitions |

Planned tree:

```
src/
  shared/
    Config/        -- static content as plain tables (layers, ores, drills, drops, gunmen)
    Types/         -- Luau type definitions (PlayerData, Drill, Ore, Boss, etc.)
    Util/          -- pure helpers (weighted random, rarity math, number formatting)
    Input/         -- InputContext and InputAction definitions
    Remotes/       -- remote names and payload definitions, one place
  server/
    init.server.luau   -- boot order only; no game logic here
    Data/          -- DataStore wrapper, schema versions, migrations, save queue
    Economy/       -- cash, sell, shop purchases, offline income
    Mining/        -- dig rolls, backpack, ore drops
    Bosses/        -- boss spawn, phases, damage, rewards
    Base/          -- Vault, slots, Gunmen income
    Steal/         -- steal flow, caps, shields
    Leaderboards/  -- OrderedDataStore writes and reads
    Net/           -- remote handlers: rate limits and input validation
    Config/        -- ConfigService wrapper with defaults and fallbacks
  client/
    init.client.luau   -- boot only
    UI/            -- panels, HUD, prompts (reads state, never owns it)
    Input/         -- binds InputActions to requests sent to the server
    Feedback/      -- effects, sounds, camera shake
```

Rules:
- Only `src/server/Net/` talks to remotes in the server. Other server modules are called by it, not by clients directly.
- Client modules never write game state. They send a request, then render the reply.
- A module in `src/shared/Config/` never reads the DataStore or ConfigService. It only returns data.
- `init` scripts only wire modules together. Logic lives in modules, so it can be tested.

## 4. Core server systems

Each system owns its own state. Other systems call its public functions and never reach into its tables.

### 4.1 Data
- Loads each player's save when they join, and saves on leave, on a timer, and on server shutdown (`game:BindToClose`).
- Key: `"User_" .. player.UserId`. Pass `{player.UserId}` as the `userIds` argument to `SetAsync` and return it from `UpdateAsync` callbacks. This keeps the data compatible with automated right-to-be-forgotten requests. That feature is in beta, so check it in the Creator Hub before relying on it.
- Every save includes `schemaVersion`. Migrations run in order when an old save loads.
- A session lock stops two servers from writing one player's data at once.
- If a load fails, the player is kept in a safe "read-only" state. Nothing is written over a failed load.
- Saves go through a queue so writes for one player never race.

### 4.2 Economy
- Owns cash. Cash is an integer. All arithmetic is done on the server.
- Sells ore from the backpack, buys drills and Gunmen, buys Base Slots, and pays boss bonuses.
- Offline income is calculated from the last-seen timestamp, capped by config, and applied once on rejoin.
- Every change goes through one function, `Economy.add(player, amount, reason)`, so we can log and audit cash.

### 4.3 Mining
- A dig request names a target the server validated: the player is in the right layer, close enough to the ore, and the drill isn't overheated.
- The server rolls the ore using the layer's weights and the drill's Luck, then adds it to the backpack.
- Drill Time overheat and Stamina drain are tracked on the server. The client shows a prediction, but the server decides.

### 4.4 Bosses
- One boss instance per layer gate. The boss's state (HP, phase) lives on the server.
- Damage comes from a drill's Damage stat, checked against the server's hit window.
- On defeat, the server grants the guaranteed Descent Drill, rolls the drop table three times, and pays the bonus cash, scaled by contribution.
- Contribution is tracked per player, so group fights reward each player fairly.

### 4.5 Base
- Vault stores cash. Withdraw and deposit are server calls.
- Base Slots hold Gunmen. Gunmen income is calculated on the server from the Gunman's layer and tier.
- Base names go through TextService before they are saved or shown.

### 4.6 Steal
- A steal starts only when the thief is inside a target's Hideout and the target's shield isn't active.
- The server runs the drill timer. The client shows a bar, but the server ends the steal and moves the cash.
- Limits (per Vault, per day) and the new-player window are enforced on the server.
- Every steal is written to a log so abuse can be traced.

### 4.7 Leaderboards
- OrderedDataStore keys for max depth, total cash earned, and Mythic count.
- Updated on save, not on every change, to stay within request limits.

## 5. Networking

Remotes are defined in one file, `src/shared/Remotes/`, so client and server agree on names and shapes.

Requests (client to server):

| Request | Payload | Server checks |
|---|---|---|
| `RequestDig` | target id | Player in the right layer, in range, drill not overheated, rate limit |
| `RequestSell` | none (sells whole backpack) | Backpack not empty |
| `RequestBuy` | item id | Item exists, affordable, allowed at the player's layer |
| `RequestDeposit` / `RequestWithdraw` | amount | Integer, positive, within balance |
| `RequestPlaceGunman` | gunman id, slot id | Owns the Gunman, owns the slot, slot empty |
| `RequestAttackBoss` | boss id | At the gate, drill Damage, rate limit |
| `RequestStealStart` / `RequestStealCancel` | target user id | Thief in range, shield off, limits |

Replies and updates (server to client):

| Event | Payload | When |
|---|---|---|
| `StateSync` | Full player state for the HUD | On join and after large changes |
| `StateDelta` | Only the fields that changed | After each small change |
| `Notify` | Message key and arguments | Results, warnings, steal alerts |

Rules:
- The client never sends cash, depth, drop results, or positions as truth. Positions are checked against the server's view with Server Authority.
- Each remote has a per-player rate limit. Requests above the limit are dropped and counted.
- Every payload is checked for type and range before use. A bad payload is ignored, never trusted.

## 6. Content model

Each content type is a table in `src/shared/Config/`.

```luau
--!strict
-- src/shared/Config/Ores.luau (example shape)
export type Ore = {
    id: string,
    name: string,
    layer: number,
    rarity: string,   -- "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic"
    baseValue: number, -- cash before rarity and layer multipliers
    weight: number,    -- relative weight within the layer
}
```

- **Layers:** id, name, depth range, ore list, boss id, multiplier. Layer multiplier is `2.5^(layer-1)` (see GDD section 4).
- **Rarity:** six tiers, each with a value multiplier and a gear stat budget (GDD section 5).
- **Drills:** id, layer unlocked, cash price, base stats, rarity. Gear stats come from the rarity budget.
- **Bosses:** id, layer, HP, phases, drop table reference, bonus cash.
- **Drop tables:** named tables of roll outcomes and chances. They must sum to 100%. A test checks this.
- **Gunmen:** id, rarity, income base, shop-buyable flag.

Start the data in the MVP layers only (1 to 3). Layers 4 to 12 are added as data later, with no code change.

## 7. Live tuning with ConfigService

ConfigService is for values we may want to change while the game is live. These are the candidates:

| Key | Used by | Why it's live |
|---|---|---|
| `offlineIncomeCapSeconds` | Economy | Balance |
| `stealPercentPerRaid` | Steal | Balance |
| `stealMaxCashPerRaid` | Steal | Balance |
| `stealsPerVaultPerDay` | Steal | Balance |
| `newPlayerProtectionSeconds` | Steal | Retention |
| `dropTierWeights` | Bosses | Balance (rare-item drop rate) |
| `sellPriceMultiplier` | Economy | Balance |
| `gunmenIncomeMultiplier` | Base | Balance |

Rules:
- Read the config once per server at start with `ConfigService:GetConfigAsync()`, wrapped in `pcall`. Fall back to the defaults in the Luau config module if it fails.
- Listen to `UpdateAvailable` and call `Refresh()` between activities, not in the middle of a steal or a boss fight.
- ConfigService has a 100-key limit. Group related numbers into one JSON value if we get close.
- Per-player experiments use `GetConfigForPlayerAsync` and are a later decision. Do not start an experiment until there is enough player data to read it.
- Only the server reads ConfigService. The client gets the values it needs through `StateSync`.

## 8. Data schema (v1)

```luau
--!strict
export type PlayerData = {
    schemaVersion: number,      -- starts at 1
    cash: number,               -- integer
    backpack: { [string]: number }, -- ore id to count
    backpackCapacity: number,
    drills: { DrillInstance },  -- owned drills
    equippedDrillId: string,
    gunmen: { GunmanInstance }, -- owned Gunmen
    slots: { string? },         -- slot index to gunman id, nil if empty
    slotCount: number,          -- owned slots, 4 to 12 (schema v2; v1 saves migrate to 4)
    hideout: number?,           -- last Hideout plot held, reused on join when free (schema v3; older saves have none)
    vaultCash: number,
    layerUnlocked: number,      -- deepest layer reached
    bossesDefeated: { [string]: number },
    lastSeenUnix: number,       -- for offline income
    stats: { steals: number, stolenFrom: number, mythicsFound: number },
    settings: { shieldEnabled: boolean },
}
```

- Item instances have a unique id, a rarity, and a rolled stat table, so two drills of the same type can differ.
- Save size is kept well below the DataStore limit. Backpack and owned items are stored as counts or compact arrays, not full copies.
- Migrations run in order from `schemaVersion` to the current version.

## 9. Security and safety

- **No client authority** over cash, drops, positions, or steal results (see section 5).
- **Rate limits** on every remote, with a warning counter for abuse.
- **TextService** on every player-written string, before storage or display.
- **Steal safeguards:** shield window, new-player protection, per-vault daily caps, and a log of every steal.
- **Paid random items** are out of scope for v1. Before adding any, check `PolicyService` for each player and show numeric odds before purchase.
- **No secrets** in code or repo. Any future Open Cloud key lives outside the repo.

## 10. Testing

- Pure modules in `src/shared/Util/` and the drop-table math get unit tests (`rbx-unit-test` skill). The first tests check: drop table sums to 100%, weighted rolls match their weights over many samples, the layer multiplier formula, and the rarity budget.
- Data migrations get a test per version step.
- Economy and steal limits get tests run against a mock Player.
- Playtests use the Studio play session and a second test account for steal.
- `stylua src` and `selene src` run before each commit. Pinned tools come from `rokit.toml`.

## 11. Manual setup steps (for you in Studio)

These can't be set from code, so you do them in Studio or the Creator Hub:
1. In Studio, select `Workspace` and set `AuthorityMode` to `Server` in Properties. This turns on Server Authority.
2. Set `Workspace.PlayerScriptsUseInputActionSystem` to `Enabled`.
3. In Creator Hub, enable ConfigService for the experience and add the keys from section 7.
4. Turn on the right-to-be-forgotten beta for the experience if it's available, and add the `User_{UserId}` template (scope global).
5. Enable DataStores and the Creator Hub data store for the experience before the first playtest with saves.

## 12. Build order (Phase 3 preview)

1. Data layer: DataStore wrapper, schema v1, session lock, save queue. Test with a mock player.
2. Shared config and types: MVP layers 1 to 3, ores, rarity, drills.
3. Net layer: remotes, rate limits, validation.
4. Mining and Economy: dig, backpack, sell, buy the first drills.
5. Bosses: layers 1 to 3, drop tables, Descent Drill gating.
6. Base: Vault, slots, Gunmen income, offline cap.
7. Steal: limits, shield, logs.
8. Leaderboards and TextService on base names.
9. Input, UI, and feedback polish.

Each step should be playable and testable before the next one starts.

## 13. Open questions

1. **Server Authority and digging.** Digging is mostly a server decision, so we may not need prediction for it. Confirm whether dig feedback should feel instant (predicted) or can wait for the server reply.
2. **Gunmen theft.** Still open from the GDD. Architecture supports either choice: the steal module only moves cash in the MVP.
3. **Leaderboard metrics.** Which ones matter most: depth, total cash, or Mythic count?
4. **Character movement.** Default character first, or commit to Character Controller Library from the start?

## 14. Decisions I made here

- Static content in Luau modules; live-tuned numbers in ConfigService. No value lives in both.
- Remotes in one shared file, so names can't drift between client and server.
- Steal moves cash only, in the MVP, so losing a steal never costs a player their gear.
- Session locking and versioned saves from the first build, not later.
