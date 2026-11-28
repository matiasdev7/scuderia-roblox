# Development Setup & Local Workflow

> Last verified: **2026-11-28** on Windows (`E:\roblox\games\scuderia`). Migrated from Rojo to **Roblox Studio MCP** ([ADR 0005](../adr/0005-toolchain-rojo-luau-and-testing.md)).

## 1. Verified local environment

| Tool | Status | Verified Path / Version |
| :--- | :--- | :--- |
| **Roblox Studio + MCP** | Installed & Active | Direct live authoring, playtesting, network simulation, and place saves via **Roblox Studio MCP** |
| **Git** | Installed | `git version 2.55.0.windows.1` |
| **Rokit** | Installed | `rokit 1.2.0` — manages `rokit.toml` |
| **Selene** (Luau linter) | Installed & verified | `selene 0.32.0` (pinned in `rokit.toml`, configured via `selene.toml`) |
| **StyLua** (Luau formatter) | Installed & verified | `stylua 2.6.0` (pinned in `rokit.toml`, configured via `stylua.toml`) |
| **Lune** (headless Luau runtime) | Installed & verified | `lune 0.11.1` (pinned in `rokit.toml`, runs `tests/run.luau`) |
| **Wally / Pesde** | Not installed | Not required yet (avoid adding external packages prematurely) |

## 2. Repository & Studio mapping (Roblox Studio MCP)
Rojo is **not used**. Scripts are authored directly in Roblox Studio via MCP (`multi_edit` / `execute_luau`) and mirrored 1:1 in Git under `src/`:
- `src/shared/` ↔ `ReplicatedStorage.Shared`
- `src/server/` ↔ `ServerScriptService.Server` (`init.server.luau` ↔ `ServerScriptService.Server` Script)
- `src/client/` ↔ `StarterPlayer.StarterPlayerScripts.Client` (`init.client.luau` ↔ `StarterPlayer.StarterPlayerScripts.Client` LocalScript)
- `tests/` — pure-Luau headless unit tests executed via `lune run tests/run.luau`

## 3. Daily development loop (Roblox Studio MCP)
1. **Open the `scuderia` place in Roblox Studio** with the MCP server enabled.
2. **Edit/create scripts** via Roblox Studio MCP (`multi_edit`) and keep the corresponding `.luau` mirror in `src/` updated in Git.
3. **Run static checks & headless unit tests** (before every commit):
   ```powershell
   stylua --check src tests
   selene src tests
   lune run tests/run.luau
   ```
4. **Run Studio integration tests via MCP**:
   Use `start_stop_play`, `execute_luau`, `get_console_output`, and `settings().Network` (network latency shaping) to verify gameplay, Server Authority physics, checkpoints, and timing directly in Studio. Save the place with `save_place` (or `Ctrl+S`).

## 4. Development vs. Production data separation
- **Never** point local experiments or automated tests at the Production Roblox Experience.
- Maintain two separate Roblox Experiences (distinct Universe IDs):
  - **`SCUDERIA [Staging]`** — private/team-only experience for live DataStore, MemoryStore, MessagingService, and TeleportService integration tests.
  - **`SCUDERIA [Production]`** — live release experience, updated only from tested Git tags/releases.
- Keep a Studio safety guard (e.g., DataStore scope prefix `"dev_"` when `RunService:IsStudio()` is true) so accidental Studio runs never pollute live Staging/Production keys.
