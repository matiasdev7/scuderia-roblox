# Architecture Overview

## Guiding decision
Begin as a **Roblox-native modular monolith** in Luau (`--!strict`) with explicit domain boundaries and zero external backend servers (see [ADR 0001](../adr/0001-roblox-native-modular-monolith.md)). Split into external services only if a concrete, measured product requirement cannot be met by Roblox Cloud services.

## Runtime responsibilities

### Client (`StarterPlayerScripts/Client`)
- Input capture and presentation;
- Camera, HUD, menus, and local timezone formatting (`DateTime:FormatLocalTime`);
- Local audio/visual feedback and non-authoritative telemetry interpolation;
- Sending player intent to the server via validated remotes (or Roblox Input Action System if Server Authority is adopted).

The client is **never** trusted to decide permissions, team membership, championship state, official lap times, race results, or balances.

### Server (`ServerScriptService/Server`)
- Validates every remote request (schema, types, ranges, permissions, rate limits, domain state);
- Enforces roles, confirmation deadlines, and domain invariants;
- Filters all persisted user-generated text via `TextService:FilterStringAsync`;
- Coordinates race sessions and reserved-server routing;
- Observes/simulates race progression and publishes official results idempotently;
- Owns all `DataStoreService`, `OrderedDataStore`, `MemoryStoreService`, and `MessagingService` operations.

### Shared (`ReplicatedStorage/Shared`)
- Pure Luau types, constants, validation schemas, scoring calculators, and deterministic domain rules usable by both server, client (for UI preview/validation), and headless unit tests (`lune`).

## Verified Roblox platform services & constraints
Verified against official Roblox Creator Hub documentation (`create.roblox.com`) as of 2026-11-28:

| Service | Role in SCUDERIA | Verified Limits & Constraints |
| :--- | :--- | :--- |
| **`DataStoreService`** | Authoritative persistence for players, teams, championships, events, and official results. | Max **4 MB** per key; max **50 chars** for store name, scope, and key; **~6s per-key write cooldown**; request queues hold max **30 requests** before dropping (errors `301–306`); `UpdateAsync` consumes both read and write budgets; `ListKeysAsync` is strictly throttled (admin/GDPR only, never live UI); total storage scales at `500 MB + 1 MB × lifetime users`; `game:BindToClose` waits max **30 seconds**. |
| **`OrderedDataStore`** | Integer-only sorted views (e.g., leaderboards or lightweight numeric indices). | Stores **integers only**; **no versioning or metadata** (`DataStoreKeyInfo` is `nil`); `UpdateAsync` overwrites directly. |
| **`MemoryStoreService`** | Short-lived cross-server coordination (active race-session directory, `ReservedServerId` lookup, distributed locks/rate-control). | Request quota: `1000 + 120 × CCU` units/min; memory quota: `64 KB + 1.2 KB × CCU`; max **128 chars** key/sort-key, **32 KB** value, **100 MB / 1M items** per structure. Ephemeral — never a source of truth for permanent records. |
| **`MessagingService`** | Best-effort cross-server push notifications (e.g., "event lobby is now open", "standings refreshed"). | Max **1 KB** serialized payload; `600 + 240 × players` sent/min/server; `40 + 80 × servers` received/min/topic; `400 + 200 × servers` received/min/experience; `20 + 8 × players` subscriptions/server. **Best-effort only** — never authoritative. |
| **`TeleportService`** | Routing eligible drivers from Paddock Place to dedicated Reserved Race Servers. | `ReserveServer` / `ReserveServerAsync` / `ReservedServerAccessCode` are **DEPRECATED**. Use `HttpService:GenerateGUID(false)` with `TeleportOptions.ReservedServerId` + `TeleportService:TeleportAsync()`. Mutually exclusive with `VipServerId` / `ServerInstanceId`. Handle `TeleportInitFailed` with `retryOptions`. |
| **`RemoteEvent` / `UnreliableRemoteEvent` / `RemoteFunction`** | Client-server intent & state replication. | `RemoteEvent` & `UnreliableRemoteEvent` share ~**500 req/s/client** throttle; `UnreliableRemoteEvent` drops payloads **>1000 bytes** and is unordered (good for telemetry/VFX, never authoritative state). Avoid server→client `RemoteFunction` invokes (can hang indefinitely). |
| **`TextService`** | Mandatory UGC text filtering for team/championship names and descriptions. | Server-only `FilterStringAsync(text, userId, context)` + `GetNonChatStringForBroadcastAsync()`. Never persist or broadcast unfiltered user text. |

## Domain boundaries
Each domain owns its invariants, validation, and repository interface behind small cohesive Luau modules—never one monolithic `GameManager`:

- **MVP Domains**:
  - `Players` — profile metadata, team memberships, career summary references.
  - `Teams` — persistent team identity, roster slots, invitations, role permissions.
  - `Championships` — ruleset, calendar rounds, join codes, organizer permissions.
  - `Registrations` — team/driver entries per championship and approval state.
  - `Attendance` — per-event confirmation state, deadlines, reserve substitutions.
  - `Vehicles` — vehicle assembly definition, spawn, handling parameters.
  - `Racing` — session lifecycle, countdown, checkpoints, lap timing, plausibility/simulation validation.
  - `Results` — immutable official event results and idempotent publication.
  - `Standings` — deterministic points aggregation and tie-breakers per championship.
- **Post-MVP Domains (deferred)**: `Economy`, `Contracts`, `Headquarters`, `GlobalRankings`.

## Persistence strategy
See [ADR 0002](../adr/0002-datastore-aggregates-and-consistency.md) for the full design. Core principles:
1. **Aggregate-per-key boundaries**: Do not model relational joins across DataStore keys. Keep each aggregate self-contained and well under the 4 MB ceiling.
2. **Avoid single-key hot spots**: Because writing to the same key faster than ~6 seconds causes throttling and dropped requests, avoid funneling concurrent 20-player attendance clicks directly into unbuffered writes on a single Championship key. Separate per-event attendance state and coalesce writes or partition by team/event.
3. **Optimistic concurrency & idempotency**: Use `UpdateAsync` with a monotonic `schemaVersion` and `revision` counter. Consequential mutations (especially race result publication) require an `idempotencyKey` (e.g., `championshipId:eventId:attemptId`) checked inside the `UpdateAsync` callback so retries never double-award points.
4. **Immutable snapshots in results**: Race results embed immutable snapshots of participant `userId`, `teamId`, and filtered display/team names at grid lock so later roster changes never corrupt historical standings.
5. **No always-on cron server**: Scheduled event deadlines and race launches are evaluated lazily on demand against UTC timestamps (`os.time()`).
6. **Staging vs. Production isolation**: Use a dedicated **Staging Roblox Experience** (separate Universe ID) for development and integration testing so test runs can never touch production DataStores.

## Place topology & race-server model
See [ADR 0003](../adr/0003-multi-place-and-reserved-race-servers.md). Target topology is **two Places inside one Roblox Experience (Universe)**:
1. **Paddock Place (Start Place)** — social lobby, team/championship management, calendar, attendance, standings UI.
2. **Race Place (Sub-Place)** — lightweight circuit environment launched as a dedicated **Reserved Server** per race event via `TeleportOptions.ReservedServerId`.

For **Phase 1 (Racing Prototype)**, development runs directly in a single test place so driving physics, 20-car performance, and lap validation can be iterated rapidly without teleport overhead. Multi-place teleportation is integrated in **Phase 3**.

## Vehicle physics & networking strategy
See [ADR 0004](../adr/0004-vehicle-physics-and-race-integrity.md).
Official Roblox documentation confirms that **Server Authority** (`Workspace.AuthorityMode = Enum.AuthorityMode.Server`, `RunService:BindToSimulation()`, `RunService:SetPredictionMode()`, Input Action System) is now **Generally Available (GA)**. It eliminates client-owned teleport/speed exploits at the engine layer, but requires a shared deterministic simulation architecture and careful validation of rollback feel and CPU cost with 20 high-speed vehicles.

Rather than guessing on paper, **Phase 1 includes a mandatory technical spike** comparing:
- **Candidate A (Primary evaluation)**: Roblox **Server Authority** with client prediction/rollback.
- **Candidate B (Proven fallback)**: Traditional **Client Network Ownership** (`BasePart:SetNetworkOwner(driver)`) paired with server-observed checkpoints, timing, and kinematic plausibility validation.

No full racing features will be built until one model passes the Phase 1 latency and multi-car benchmark.

## Code organization & Rojo workflow
See [ADR 0005](../adr/0005-toolchain-rojo-luau-and-testing.md) and [Development Setup](../operations/development-setup.md).

SCUDERIA uses a **partially-managed Rojo workflow**:
- **Git + Rojo own all code** (`src/shared`, `src/server`, `src/client`);
- **Roblox Studio owns 3D assets** (circuits, vehicles, lighting, GUI templates if built visually), protected from sync deletion via `$ignoreUnknownInstances`.

Proposed code layout (create folders only when the corresponding vertical slice starts—never pre-populate empty stubs):

```text
src/
  client/        # Single LocalScript entrypoint + client controllers/UI
  server/        # Single Script entrypoint + domain services & repositories
  shared/        # Pure Luau types, constants, schemas, scoring/domain math
tests/           # Pure Luau unit tests (run via Lune)
docs/
  product/
  architecture/
  adr/
  planning/
  operations/
```
