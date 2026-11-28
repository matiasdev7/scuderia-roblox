# ADR 0004: Vehicle physics ownership and race integrity strategy

- **Status:** Proposed (Decision gated on Phase 1 technical spike)
- **Date:** 2026-11-28

## Context
SCUDERIA aims to run competitive multiplayer races with up to **20 drivers** where standings and rankings are taken seriously. Vehicle physics architecture is the single highest technical risk in a Roblox racing game because it governs driving feel, latency tolerance, server CPU budget, collision stability, and cheat resistance.

Official Roblox documentation (`create.roblox.com`, verified 2026-11-28) now offers **two viable architectural models**:

1. **Roblox Server Authority (Now Generally Available / GA):**
   - Enabled via `Workspace.AuthorityMode = Enum.AuthorityMode.Server` (automatically enables Streaming and Next-Gen Replication).
   - Server owns physics simulation; clients submit inputs through the **Input Action System** and run local **client-side prediction + rollback** via shared ModuleScripts bound to `RunService:BindToSimulation()`, with `RunService:SetPredictionMode(vehicleModel, Enum.PredictionMode.On)` for high-speed vehicles.
   - Eliminates client-side teleport, speedhack, and velocity-injection exploits at the engine layer.
   - Constraints: must be architected from the ground up; rollback state stored in Attributes is limited to the first **64 attributes** per Instance (max **50-char** names and string values); mispredictions during dense wheel-to-wheel 20-car collisions and server physics CPU load must be benchmarked.

2. **Traditional Client Network Ownership + Server Plausibility Validation:**
   - Server assigns `BasePart:SetNetworkOwner(driver)` when a player enters a vehicle.
   - Zero input latency for the local driver and lower server physics CPU load; well-understood in Roblox racing games.
   - Major security trade-off: the driver's client has full authority over the vehicle's physical transform and velocity (vulnerable to speedhacks, teleports, `NaN`/`Inf` flinging, and gravity exploits).
   - Requires server-side checkpoint sequencing, server-clock lap timing, kinematic plausibility bounds (max speed/accel/displacement), and collision-group tuning (e.g., optional ghosting/non-colliding fallback if flinging cannot be fully contained).

## Decision
**Do not commit blindly to either physics model on paper.** Execute a **time-boxed Phase 1 technical spike (Slice 1A)** building one minimal original drivable vehicle on a simple test oval/circuit and benchmarking **both** candidates (starting with Server Authority) against objective pass/fail criteria:

### Spike evaluation criteria
1. **Driving feel under latency:** Responsive steering, throttle, and braking at simulated **0 ms, 100 ms, and 200 ms** round-trip latency (Studio Incoming Replication Lag).
2. **Multi-car scaling:** Stable server Heartbeat/physics step time (target `< 16.6 ms` frame budget, no catastrophic physics throttling) with **10 and 20 active vehicles** moving at race speed.
3. **Wheel-to-wheel contact & rollback stability:** Acceptable visual behavior when two cars run side-by-side or touch (no violent teleport-snapping or infinite fling loops).
4. **Anti-exploit baseline:** Verification of how reliably teleporting, speed boosts, and checkpoint skipping are blocked or detected.

### Selection rule
- **Prefer Candidate A (Roblox Server Authority)** if it meets the 20-car CPU budget and delivers clean driving/rollback feel at 100–200 ms latency—because engine-level physics authority is dramatically stronger for competitive motorsport integrity.
- **Fall back to Candidate B (Client Network Ownership + Server Plausibility Validation)** if Server Authority causes unacceptable misprediction jitter during high-speed cornering/collisions or exceeds server CPU budget at 20 cars.

Once Slice 1A completes, update this ADR to `Accepted` with measured benchmark numbers and lock the chosen vehicle architecture for the remainder of Phase 1+.

## Alternatives considered
1. **Pure Server Network Ownership (`SetNetworkOwner(nil)`) without Server Authority prediction:** Rejected—unplayable steering input lag at >80 ms ping.
2. **Client-owned physics with client-reported lap times:** Rejected—trivial to exploit and violates core competitive integrity rules.

## Consequences
### Positive
- Prevents costly mid-project rewrite (Server Authority cannot be bolted on casually after building client-owned vehicle code).
- Grounds the hardest technical decision in measured Roblox Studio / Staging telemetry rather than assumptions.

### Trade-offs
- Adds a focused spike before full Phase 1 driving polish begins (small upfront investment that retires the #1 project risk early).
