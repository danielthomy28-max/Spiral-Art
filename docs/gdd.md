# Game Design Document: Spiral Drillers (working title)

Status: Draft v0.1. Phase 1 (pre-production). Every number here is a starting point to tune in playtests.

## 1. Pitch

A Roblox "steal" game themed on Gurren Lagann. Players dig straight down through the planet, layer by layer, mining ore for cash. Deeper layers hold rarer ore and pay more. Cash buys stronger drills, which dig deeper and boost the player's stats. At the end of every layer sits a boss. Bosses drop rare gear, and the rarest gear is the strongest. Each player also has a base where they store loot, run passive earners, and defend against other players who try to steal from them.

Theme in one line: **start small in the dirt, and drill until the planet is broken open.**

## 2. Design pillars

1. **Drill deeper.** Descending is the main reward. Every layer should feel like a new world.
2. **Rarity is exciting.** A 1% drop should make the player yell. Rare items must be visibly and mechanically better.
3. **Base as a second game.** Between digs, the player builds up a base, and other players can threaten it.
4. **Theme, not IP.** Gurren Lagann gives us the mood (spiral power, huge drills, "Drill it!" energy). We use original names and art, never copied characters, logos, or music.

## 3. Core loops

**Dig loop (minutes):** Equip a drill, enter the mine, dig ore, fill the backpack, return to the surface, sell or deposit, buy upgrades, go deeper.

**Boss loop (per layer, roughly 10 to 20 minutes):** Reach the layer's boss gate, fight the boss, get the guaranteed Descent Drill and rolled drops, unlock the next layer.

**Base loop (ongoing):** Deposit cash into the Vault. Place Gunmen (earner units) on Base Slots. They earn cash while the player is offline or digging. Defend the base against thieves. Steal from other bases when an opening appears.

**Meta loop:** Gear is the long-term goal. Collect rarer drills and Gunmen, reach deeper layers, and climb the leaderboards for depth and wealth.

## 4. The layers

Twelve layers, dirt to the planet's core. Each layer has an ore set, a value multiplier, a boss, and a depth range. The first three are the MVP vertical slice.

| # | Layer | Depth (studs) | Ore set (common to rare) | Value multiplier | Boss | MVP? |
|---|---|---|---|---|---|---|
| 1 | Topsoil | 0 to 150 | Dirt, Clay, Pebble | 1x | Mud Colossus | Yes |
| 2 | Bedrock Stone | 150 to 300 | Stone, Limestone, Flint | 2.5x | Stone Warden | Yes |
| 3 | Iron Strata | 300 to 450 | Iron, Coal, Tin | 6x | Iron Sentinel | Yes |
| 4 | Gold Seam | 450 to 600 | Copper, Silver, Gold | 15x | Gilded Basilisk | No |
| 5 | Crystal Hollows | 600 to 750 | Quartz, Amethyst, Crystal | 37x | Hollow Wyrm | No |
| 6 | Sapphire Deep | 750 to 900 | Sapphire, Azurite | 94x | Tide Titan | No |
| 7 | Ruby Reach | 900 to 1050 | Ruby, Garnet | 230x | Ember Colossus | No |
| 8 | Emerald Caverns | 1050 to 1200 | Emerald, Jade | 580x | Verdant Hydra | No |
| 9 | Diamond Core | 1200 to 1350 | Diamond, Platinum | 1,450x | Prism Lord | No |
| 10 | Obsidian Magma | 1350 to 1500 | Obsidian, Magma Shard | 3,600x | Magma Leviathan | No |
| 11 | Adamant Layer | 1500 to 1650 | Adamantite, Titanium | 9,000x | Adamant Golem | No |
| 12 | Spiral Core | 1650+ | Spiral Crystal (endgame) | 22,500x | Spiral Titan (final boss) | No |

The multiplier grows about 2.5x per layer, so the formula is `ore value = base value × 2.5^(layer − 1)`. Layer 1 Dirt is worth 1 cash. Spiral Crystal is worth about 22,500 cash before rarity.

Layer names, bosses, and palette are placeholders. They should be reviewed in the art pass.

## 5. Ore and rarity

Ore is dug from the ground at random. The chance of each ore type depends on the layer. Deeper layers push the mix toward rarer ore, but shallow ore never fully disappears.

Every item, ore or gear, has one of six rarity tiers:

| Tier | Color (placeholder) | Ore drop weight (within layer) | Value multiplier | Gear stat budget |
|---|---|---|---|---|
| Common | Gray | 60% | 1x | 10 |
| Uncommon | Green | 25% | 1.5x | 15 |
| Rare | Blue | 10% | 3x | 22 |
| Epic | Purple | 4% | 6x | 32 |
| Legendary | Orange | 0.9% | 15x | 45 |
| Mythic | Red / gold | 0.1% | 50x | 60 |

Rarer ore is worth more cash. Rarer gear has more stat points (see section 6).

## 6. Drills (the core progression item)

Drills do three jobs. They dig, they fight, and they set how far you can go.

**Drill stats:**

| Stat | What it does | Notes |
|---|---|---|
| Dig Power | Ore hits per second while digging | Main speed stat |
| Drill Time | Seconds of continuous digging before overheating | Overheat forces a cool-down pause |
| Stamina | Size of the Spiral Energy pool; drains while digging and sprinting | Refills while idle |
| Damage | Melee damage against enemies and bosses | Lets the drill be a weapon |
| Luck | Multiplies ore rarity rolls (small effect) | Capped so it cannot skip layers |
| Depth Cap | Deepest layer the drill can enter | Set by the Descent Drill line only |

Drill stat budget: each drill has a total number of points that depends on its rarity (section 5). A Rare drill has about 22 points to spread across its stats. Higher rarity means a bigger budget and a higher ceiling. Each stat has a minimum and maximum so no single stat can dominate.

**Drill tiers by layer (bought with cash from the shop):**

| Drill | Unlocks depth | Cash price (approx.) | Stat focus |
|---|---|---|---|
| Rookie Drill | Layer 1 | Starting gear | Balanced |
| Mk I Auger | Layer 2 | 250 | Dig Power |
| Mk II Spiral Bore | Layer 3 | 2,000 | Drill Time |
| Mk III Spiral Lance | Layer 4 | 15,000 | Stamina |
| Mk IV ... | Layers 5 to 12 | Scales about 2.5x per layer | Rotates |

Shop drills are always Common or Uncommon. The Rare-and-up gear comes from bosses, so the shop is never the main source of top-end power.

**Descent Drill line:** Each boss drops a guaranteed Descent Drill. Using it on the boss gate unlocks the next layer's Depth Cap. This is the only way to change the Depth Cap. Descent Drills also carry stats, so they still matter for digging.

**Fusion (at the FUSE station):** Merge three items of the same kind, id, and rarity into one item of the next rarity. Mythic cannot be fused. A fused drill gets new stats rolled at the higher rarity's budget, so it is stronger. A fused Gunman keeps its id and gets the higher rarity, so its income rises. If one of the three was equipped or placed, the result takes its place. The server picks the three items; the player only chooses the kind (drill or Gunman).

## 7. Bosses and drop tables

Each layer ends in a boss. Bosses are placed at a gate at the bottom of the layer. The player needs a drill with enough Damage to win, though the Descent Drill ensures progress once the boss is beaten.

**Kill rewards (every boss):**
- **Guaranteed:** 1 Descent Drill (100%). This unlocks the next layer.
- **Bonus cash:** a fixed amount scaled to the layer's value.
- **Rolled drops:** 3 independent rolls on the boss's drop table. Each roll picks at most one item.

**Standard drop table (used by every boss, with a loot tier rarity shift per layer):**

| Roll result | Chance per roll | Item pool |
|---|---|---|
| No drop | 45% | nothing |
| Common / Uncommon gear | 30% | Gear of this layer's tier |
| Rare gear | 15% | Rare gear |
| Epic gear | 7% | Epic gear |
| Legendary gear | 2.5% | Legendary gear |
| Mythic gear | 0.5% | Mythic gear |

Bosses on deeper layers push the table toward higher rarity. For example, Layer 3 Iron Sentinel's Common and Uncommon results are mostly Iron-tier gear, and its Legendary result is Iron Legendary. Target effective rates for the rarest items:
- Legendary: about 1 in 13 kills (2.5% per roll, 3 rolls, so about 7.5% per kill)
- Mythic: about 1 in 67 kills (0.5% per roll, 3 rolls, so about 1.5% per kill)

Adjust these numbers with playtest data. You asked for items down to a 1% drop rate. The Mythic number above (about 1.5% per kill) is the closest match, so tune from there.

**Boss notes:**
- Bosses have phases. Phase changes can add a new attack or reduce the boss's armor.
- Bosses never drop items that can break the economy, such as a gear item with 10x the stat budget of its tier.
- Each boss can be defeated solo or by a group. Rewards scale with contribution, not with the number of players. This keeps farming from turning into a group race.

## 8. The base (steal-style hub)

Each player has a plot called the **Hideout**. It is a private hub at the surface, reached by ladder or lift from the mines.

**Base features:**
- **Vault:** Stores cash deposited by the player. Only the owner can withdraw. The Vault can be raided (section 8.2).
- **Base Slots:** Gunmen units stand on these. The player starts with 4 slots and buys more with cash, up to 12.
- **Gunmen:** Earner units. Each Gunman produces cash per second based on its rarity and its Layer. Gunmen can also defend the base (see below).
- **Trophy Wall:** Shows bosses defeated, rare gear found, and depth reached. Visiting players can look but not take.
- **Forge:** Upgrades gear with cash. Upgrades can raise a single stat, never create a new stat.

**Gunmen rarity:** Gunmen follow the same six tiers as gear. Their income rate per second is `base income × layer value × tier multiplier`. Gunmen are obtained from:
- Boss drops (Rare and up).
- The Gunmen Shop, with a fixed price and no random roll. Shop Gunmen are Common only.

We keep the shop fixed-price on purpose. It avoids paid randomness, which has policy and trust issues (see section 12).

### 8.1 Income while offline

Gunmen earn while the player is offline, up to a cap. Start with a 2-hour cap and tune from there. The cap stops a player who is offline for a week from coming back with a fortune, and it keeps the economy stable.

### 8.2 Stealing

Stealing is the social hook of the game. Players can steal from other players' Vaults.

**How it works:**
1. The thief walks to another player's Hideout while that player is online or during a window set by the game.
2. The thief must drill into the Vault. A timed drill bar shows progress. Drill speed (Dig Power) lowers the time.
3. The owner gets an alert if they are online. They can run home and fight the thief.
4. On success, the thief takes a capped percentage of the Vault. Start with 15% per steal, and a max of 1,000 cash or 5% of the Vault, whichever is lower. Each Vault can be robbed at most 3 times per 24 hours. A protected window follows each robbery.

**Defense:**
- Gunmen placed on slots fire at thieves. The owner can see which Gunmen are guarding.
- Owners can buy Vault Locks, which add time to the drill bar.
- A thief who is knocked out drops some of the loot they carry.

**Guardrails:**
- Stealing never removes gear or Gunmen from a player. Only cash is stolen. This keeps the risk low and avoids sending players to a dead account.
- Players can opt out with a Hideout Shield setting, which lasts 1 hour after the player last left the base. Use this to prevent harassment.
- New players (first 30 minutes of play) cannot be stolen from.

Open question: whether Gunmen can be stolen. This makes the game more like Steal a Brainrot, but adds a lot of trade-off complexity. Decide in playtest. See section 13.

## 9. Economy and pacing targets

These targets should guide tuning. Test each one with a bot or playtest.

| Milestone | Target time | Target state |
|---|---|---|
| Tutorial complete | 5 minutes | Rookie Drill, first ore sold, first base slot placed |
| Layer 2 unlocked | 30 minutes | Defeated Mud Colossus, Mk I Auger bought |
| Layer 3 unlocked | 1.5 hours | Defeated Stone Warden, first Rare drill |
| Layer 5 unlocked | 6 hours | First Epic gear, 4+ Gunmen |
| Layer 10 unlocked | 30 hours | First Legendary gear |
| Layer 12 unlocked | 80+ hours | First Mythic gear, Spiral Titan |

Money targets:
- Cash income should double with each new layer unlock.
- A new drill should cost about 1 to 2 hours of income at its layer.
- Stealing should be a real risk but not a full wipe. The owner should not lose more than 15% of their Vault in one raid.

## 10. Player progression summary

- **Stats** come from drills and gear. Gear stacks across slots: one drill, one Helmet (Armor), one Backpack (Carry Capacity), one Charm (Luck).
- **Backpack** sets how much ore a player can carry before going up to deposit. Backpack size scales with rarity.
- **Death:** Losing a fight drops 50% of the carried ore at the death point. Drills and gear are never lost.
- **Leaderboards:** Max depth, total cash, Mythic count, and most bosses defeated.

## 11. MVP vertical slice (first build target)

Build the smallest version that proves the loop is fun:
- Layers 1 to 3 only (Topsoil, Bedrock Stone, Iron Strata).
- Three bosses: Mud Colossus, Stone Warden, Iron Sentinel.
- Drill shop with Rookie Drill, Mk I Auger, Mk II Spiral Bore.
- Ore set for the three layers, with the rarity table from section 5.
- Gear: the drill rarity system plus drops from the three bosses.
- Base: Vault, 4 Base Slots, 2 Gunmen types (Common and Rare), passive income with the offline cap.
- Stealing: one basic steal flow with the 3-per-day cap. No defense buildings yet.
- Save data on DataStore (players keep cash, gear, and layer progress).

Not in the MVP: layers 4 to 12, the Forge, Gunmen trading, the Trophy Wall, leaderboards, the monetization shop, and the final art pass.

## 12. Monetization and policy (placeholder)

- **No paid randomness without disclosed odds.** Roblox requires that paid random items disclose their odds. Check the current policy in the Creator Hub before any paid random item ships. Our default: the boss drop table is free to play, and paid items are fixed-price.
- **Allowed early options:** Game passes for more Base Slots or a bigger Backpack, paid cosmetic drill skins, and a 2x offline income cap.
- **Avoid:** paid stat items, paid Gunmen rolls, and anything that gives paying players a permanent advantage in stealing.

## 13. Open questions

These are decisions I made so the doc is complete. Please confirm or change any of them.

1. **Can Gunmen be stolen?** I left them safe (cash only). Stealing them is more like Steal a Brainrot but adds trade-off complexity.
2. **Is the drill "Drill Time" stat about overheating?** I read it as seconds of continuous digging before a forced cool-down. Tell me if you meant something else.
3. **Are the layer names and boss names fine?** They are placeholders.
4. **How strong is the Gurren Lagann theme?** I read it as a mood: spiral power, huge drills, "Drill it!" energy. Should it go further, with mecha-style drill boss designs, lines of dialogue, or a sound design pass?
5. **Solo or co-op bosses?** I wrote that bosses scale for groups. Confirm whether you want that.
6. **Offline income cap:** 2 hours to start. Adjust as you like.

## 14. Technical notes (for Phase 2 architecture)

These map to the rules in `CLAUDE.md`.

- **Server authoritative.** The server owns cash, gear, layer progress, Vault contents, and every drop roll. The client only sends inputs (dig, buy, steal attempt) and displays what the server sends back.
- **Data-driven config.** Layers, ores, drills, drop tables, and Gunmen live in `src/shared/Config/` as plain Luau tables. Tuning should not need code changes.
- **Module layout (planned):**
  - `src/server/Economy/`: cash, sales, shop purchases, offline income
  - `src/server/Mining/`: dig rolls, backpack, ore drops
  - `src/server/Bosses/`: boss state, phases, rewards
  - `src/server/Base/`: Vault, slots, Gunmen income
  - `src/server/Steal/`: steal flow, caps, shields
  - `src/server/Data/`: DataStore wrapper with versioned saves
  - `src/client/UI/`, `src/client/Input/`: display and input only
  - `src/shared/Config/`, `src/shared/Types/`, `src/shared/Util/`
- **Filtering:** all player-typed text (names, base names, chat) goes through TextService.
- **Anti-cheat basics:** rate-limit remote calls, validate every input on the server, and never trust client-reported depth, cash, or drops.
- **Rounding:** store cash as integers in the smallest unit. Clamp all values at display time, not in storage.

## 15. Risks

- **Economy inflation:** Mythic gear and the 2.5x growth per layer could break the pacing. Watch cash income vs. drill prices in playtests.
- **Steal griefing:** Stealing can frustrate new players. The shield and the new-player window help, but watch the data.
- **Scope:** 12 layers, 12 bosses, and a base with stealing is a lot of content. The MVP in section 11 is the answer.
- **IP risk:** Gurren Lagann is a copyrighted anime. Keep the theme, but avoid its characters, logos, and music.
