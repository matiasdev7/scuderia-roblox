# ADR 0005: Toolchain, Roblox Studio MCP workflow, Luau typing, and testing

- **Status:** Accepted (Updated 2026-11-28: migrated live Studio sync from Rojo to **Roblox Studio MCP**)
- **Date:** 2026-11-28

## Context
SCUDERIA originally bootstrapped with a partially-managed Rojo 7.7.1 workflow (`default.project.json`). On 2026-11-28, the owner decided to retire Rojo completely and standardize all live Roblox Studio interaction on the **Roblox Studio MCP** server (`multi_edit`, `execute_luau`, `search_game_tree`, `start_stop_play`, `get_console_output`, `save_place`, and Roblox's built-in `rbx-network-simulator` / `rbx-perf-profiling` skills).

## Decision
1. **Roblox Studio MCP as the sole Studio integration layer (no Rojo):**
   - All script creation/editing, instance inspection, playtesting, network latency simulation, unit testing, and place saving in Roblox Studio are performed directly through the **Roblox Studio MCP** server.
   - `default.project.json`, `sourcemap.json`, the `rojo` entry in `rokit.toml`, and local `src/` / `tests/` mirrors are removed so Roblox Studio (cloud-versioned place) is the single source of truth for Luau code, while the Git repository holds product, architecture, ADR, and operational documentation (`docs/`).
   - Single-script entrypoint per runtime (`init.server.luau` → `ServerScriptService.Server`, `init.client.luau` → `StarterPlayer.StarterPlayerScripts.Client`) is preserved for deterministic bootstrap order.
2. **Lean Rokit CLI toolchain (`rokit.toml`):**
   - `Kampfkarren/selene@0.32.0` (Luau linter)
   - `JohnnyMorganz/StyLua@2.6.0` (formatter)
   - `lune-org/lune@0.11.1` (standalone Luau runtime for fast headless unit tests)
   - No Rojo, Wally, Pesde, or third-party Luau frameworks (e.g., Knit) until a concrete need is demonstrated.
3. **Strict Luau typing (`--!strict`):**
   - All `.luau` modules start with `--!strict`.
4. **Two-tier pragmatic test strategy:**
   - **Tier 1 — Headless pure-Luau unit tests (`tests/`, run via `lune`):** Test pure domain logic with zero Roblox Engine dependencies (vehicle dynamics, plausibility math, checkpoint sequencing, lap timing, finish ordering, championship points, attendance state machine).
   - **Tier 2 — Automated & manual Studio MCP integration tests:** Execute playtests directly in Roblox Studio via MCP (`start_stop_play`, `execute_luau`, `get_console_output`, `settings().Network` latency shaping) plus Staging Experience tests for DataStore/MemoryStore/TeleportService.

## Alternatives considered
1. **Keep Rojo 7.7.x (`rojo serve`):** Rejected by owner in favor of direct Roblox Studio MCP authoring and automated in-Studio playtesting/profiling without maintaining a separate Rojo sync daemon or plugin.
2. **Studio-only without Git mirror (`src/`):** Rejected—loses version history, `stylua`/`selene` static checks, and fast headless `lune` unit tests.

## Consequences
### Positive
- Zero Rojo plugin/port setup or sync conflicts; agents can edit scripts, run playtests, simulate network latency, inspect live Server/Client DataModels, and read Output logs in one loop.
- Keeps fast CLI formatting (`stylua`), linting (`selene`), and pure-Luau unit tests (`lune`) in Git.

### Trade-offs
- Changes to scripts must be kept in sync between local `src/` (Git) and Roblox Studio via MCP (`multi_edit`), and places saved via `save_place` / Studio `Ctrl+S`.
