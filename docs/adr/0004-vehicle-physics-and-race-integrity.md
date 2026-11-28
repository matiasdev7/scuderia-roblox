# ADR 0004: Vehicle physics ownership and race integrity strategy

- **Status:** **Accepted — Candidate A (`ServerAuthority`) locked** (verified via Slice 1A Studio MCP benchmark on 2026-11-28)
- **Date:** 2026-11-28

## Context
SCUDERIA aims to run competitive multiplayer races with up to **20 drivers** where standings and rankings are taken seriously. Vehicle physics architecture is the single highest technical risk in a Roblox racing game because it governs driving feel, latency tolerance, server CPU budget, collision stability, and cheat resistance.

Official Roblox documentation (`create.roblox.com`, verified 2026-11-28) offers **two viable architectural models**:

1. **Roblox Server Authority (Generally Available / GA):**
   - Enabled via `Workspace.AuthorityMode = Enum.AuthorityMode.Server` (automatically enables Streaming and Next-Gen Replication).
   - Server owns physics simulation; clients submit inputs through the **Input Action System** and run local **client-side prediction + rollback** via shared ModuleScripts bound to `RunService:BindToSimulation()`, with `RunService:SetPredictionMode(vehicleModel, Enum.PredictionMode.On)` for high-speed vehicles.
   - Eliminates client-side teleport, speedhack, and velocity-injection exploits at the engine layer.
   - Implementation note verified in Studio: under `AuthorityMode.Server`, Roblox automatically creates `Player.InputContexts` (`CharacterContext`, `CameraContext`, `TransformerContext`, `VehicleContext`), so custom contexts (`RacingContext`) must be parented into the existing `InputContexts` folder rather than creating a duplicate or returning early.

2. **Traditional Client Network Ownership + Server Plausibility Validation (Fallback):**
   - Server assigns `BasePart:SetNetworkOwner(driver)` when a player enters a vehicle.
   - Lower server physics CPU load, but driver's client has full authority over vehicle transform/velocity (requires defensive kinematic plausibility heuristics).

## Slice 1A Measured Benchmark Results (2026-11-28, Roblox Studio MCP)

Executed on `SpikeTrack` with `Workspace.AuthorityMode = Enum.AuthorityMode.Server`, `CANDIDATE = "ServerAuthority"`, `RunService:BindToSimulation()`, and `settings().Network` latency shaping:

| Scenario | Measured Ping | Server Step `avg` | Server Step `p95` | Server Step `max` | Driving Feel / Rollback & Stability |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **1 car @ 0 ms** (0 in / 0 out) | 42.4 ms | `0.04–0.05 ms` | `0.05–0.06 ms` | `0.06–0.22 ms` | Crisp steering & acceleration (`116 km/h`, `455.9` studs). `maxSnap = 0.71` studs (`0` snaps > 1 stud). |
| **1 car @ 100 ms RTT** (50 in / 50 out) | 130.7 ms | `0.04–0.05 ms` | `0.05–0.06 ms` | `0.17 ms` | Smooth prediction (`117 km/h`, `436.7` studs). `maxSnap = 1.54` studs (1 frame > 1 stud on outer barrier tap). |
| **1 car @ 200 ms RTT** (100 in / 100 out) | 227.0 ms | `0.04–0.05 ms` | `0.05–0.06 ms` | `0.22 ms` | Smooth prediction (`117 km/h`, `438.0` studs). `maxSnap = 0.86` studs (`0` snaps > 1 stud). |
| **10 cars** (`BOT_COUNT = 9`) | Local | `0.20–0.24 ms` | `0.27–0.38 ms` | `0.34–0.62 ms` | Server Heartbeat locked at `16.66 ms` avg (`60 Hz`), zero physics throttling. |
| **20 cars** (`BOT_COUNT = 19`) | Local | `0.38–0.40 ms` | `0.48–0.53 ms` | `0.62–0.85 ms` | **20/20 cars moving**, **0 flipped cars**, Server Heartbeat `16.66 ms` avg (`60 Hz`); sim script < 3% of 16.6 ms budget. |

## Decision
**Adopt Candidate A — Roblox Server Authority (`Workspace.AuthorityMode = Enum.AuthorityMode.Server`)** for SCUDERIA Phase 1+!

Candidate A decisively passed every Spike 1A gate:
- **20-car CPU budget:** `0.38–0.40 ms` average / `0.50 ms` p95 (`max 0.85 ms`) with locked `60 Hz` server Heartbeat—well below the `16.6 ms` frame budget.
- **Latency & rollback feel:** Smooth client prediction with `< 1` stud frame error at `0 ms` and `200 ms` simulated RTT (`227 ms` measured ping), and clean barrier contact at `100 ms` RTT.
- **Competitive integrity:** Engine-level physics authority prevents client speedhacks, teleports, and velocity injection by design, complemented by server-side ordered checkpoint gates and `os.clock()` lap timing (Slice 1B).

Candidate B (`ClientOwnership`) is **not needed** and will not be pursued unless a future live-server Staging playtest reveals an unexpected regression.

## Alternatives considered
1. **Pure Server Network Ownership (`SetNetworkOwner(nil)`) without Server Authority prediction:** Rejected—unplayable steering input lag at >80 ms ping.
2. **Client-owned physics (`ClientOwnership`) + plausibility heuristics:** Deferred/not selected—unnecessary given Server Authority met the 20-car budget and 200 ms latency criteria cleanly, and avoids false-positive tuning on high-G cornering/wall contact.

## Consequences
### Positive
- Engine-enforced physics authority for competitive multiplayer motorsport up to 20 cars.
- Shared deterministic `VehicleDynamics` kernel runs identically on Server and Client prediction via `BindToSimulation()`.
- Retires the #1 technical risk (R-01) before building race loops, DataStores, and community systems.

### Trade-offs
- All future vehicle input extensions must go through the Input Action System (`Player.InputContexts.RacingContext`) and keep rollback state within the 64-attribute / 50-char limits.
- Must still validate real multi-player wheel-to-wheel contact across internet connections in the Staging Experience (Phase 5 / early league test).
