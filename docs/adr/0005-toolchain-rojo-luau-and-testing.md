# ADR 0005: Toolchain, partially-managed Rojo workflow, Luau typing, and testing

- **Status:** Proposed
- **Date:** 2026-11-28

## Context
Environment inspection on 2026-11-28 verified:
- **Installed:** Roblox Studio, Git `2.55.0`, Rojo `7.7.1` (via Aftman `0.3.0`), Rokit `1.2.0`.
- **Workspace state:** Not yet a Git repo; contains `aftman.toml`, `default.project.json` (stock `rojo init` template with hardcoded `Baseplate` and `Lighting` `Voxel`), `sourcemap.json`, and placeholder `src/` scripts.
- **Not installed:** `selene`, `stylua`, `lune`, `luau-lsp`, `wally`.

Official Rojo documentation (`rojo.space`) now recommends **Rokit** (the modern successor to unmaintained Aftman) and uses `$ignoreUnknownInstances` to support **partially-managed** projects where programmers manage Luau code in Git/Rojo while 3D artists/builders author maps and vehicles in Roblox Studio.

## Decision
1. **Partially-managed Rojo 7.7.x workflow:**
   - **Git + Rojo own all Luau source code** (`src/shared`, `src/server`, `src/client`) via a single-script entrypoint per runtime (`init.server.luau`, `init.client.luau`) for deterministic bootstrap order and explicit dependency injection.
   - **Roblox Studio owns 3D place assets** (circuits, vehicle models, lighting, sound/visual instances).
   - Remove the stock `Baseplate` and `Lighting` overrides from `default.project.json` in Slice 0 and ensure Studio-authored containers are protected with `$ignoreUnknownInstances` so `rojo serve` never deletes tracks or car models.
2. **Migrate toolchain manifest from Aftman to Rokit:**
   - Replace `aftman.toml` with `rokit.toml` (Rokit `1.2.0` is already installed locally) pinning:
     - `rojo-rbx/rojo@7.7.1`
     - `Kampfkarren/selene` (Luau linter)
     - `JohnnyMorganz/StyLua` (formatter)
     - `lune-org/lune` (standalone Luau runtime for fast headless unit tests)
   - Do **not** add Wally/Pesde or third-party Luau frameworks (e.g., Knit) until a concrete need is demonstrated.
3. **Strict Luau typing (`--!strict`):**
   - All new `.luau` files start with `--!strict`.
   - Maintain up-to-date `sourcemap.json` (gitignored) for Luau LSP and static checks.
   - Evaluate Roblox's **New Luau Type Solver** (`Workspace.UseNewLuauTypeSolver`) in Slice 0; adopt if stable with our modules.
4. **Two-tier pragmatic test strategy:**
   - **Tier 1 — Headless pure-Luau unit tests (`tests/`, run via `lune`):** Test pure domain logic that has zero Roblox Engine runtime dependencies (championship points & tie-breakers, attendance deadline/state machine, remote payload validators, lap/sector plausibility math, DataStore serialization/migration helpers). Fast, deterministic, runnable in CI/CLI.
   - **Tier 2 — In-Studio / Staging integration tests:** Documented manual + scripted test checklists run in Roblox Studio Local Server (multi-client driving, remote security rejection tests) and the published Staging Experience (DataStore persistence, MemoryStore session locking, TeleportService reserved servers).

## Alternatives considered
1. **Fully-managed Rojo (everything including maps in `.rbxmx` files in Git):** Painful merge conflicts and slow diffs for 3D tracks and vehicle models in Roblox.
2. **Keep legacy `aftman.toml`:** Works today, but Aftman is superseded by Rokit (which is already installed on this machine).
3. **No headless unit tests (Studio-only testing):** Slow feedback loop for complex domain rules (points, tie-breakers, attendance transitions, idempotency) and makes automated regression checks impossible outside Studio.

## Consequences
### Positive
- Clean separation between version-controlled code and Studio-authored 3D assets.
- Automated formatting, linting, and fast pure-Luau unit tests with minimal toolchain footprint.
- Deterministic startup order via single server/client entrypoints and explicit module wiring.

### Trade-offs
- 3D assets (tracks/cars) live in `.rbxl` / Roblox Cloud (Team Create) rather than plain text in Git, requiring disciplined version snapshots/backups of the Staging and Production places.
- Pure-Luau modules tested under `lune` must keep Roblox-API adapters behind thin interfaces (which also improves modular monolith hygiene!).
