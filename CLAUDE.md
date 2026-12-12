# My Roblox Game

## Stack
- Luau. Every module starts with `--!strict`.
- Rojo syncs `src/` to Roblox. Use Wally for packages.
- Tool versions are pinned in `rokit.toml`. Install them with `rokit install`.

## Architecture rules
- The server is authoritative. The client only sends requests.
- Never trust currency, stats, or positions sent by a client. Validate on the server.
- All player-written text must go through TextService filtering.
- No secrets (API keys, tokens) in code or in this repo.

## Folder map
- src/server -> ServerScriptService
- src/client -> StarterPlayerScripts
- src/shared -> ReplicatedStorage

## Commands
- Format: `stylua src`
- Lint: `selene src`
- Sync to Studio: `rojo serve`
