# MVP and Incremental Implementation Plan

## Product hypothesis
SCUDERIA's differentiator is not driving alone—it is the **community-to-race loop** connecting persistent teams, community-run championships, scheduled attendance, multiplayer racing, and trustworthy official standings.

## MVP objective
Prove that a small community can form persistent teams, create a championship, register drivers, confirm attendance for a scheduled round, launch a dedicated multiplayer race, and preserve accurate, tamper-resistant standings across sessions.

## MVP boundaries

### In MVP
- Basic player profile and team membership;
- Persistent teams (name/tag filtered via `TextService`, preset colors/emblem, principal + primary/reserve roster, invitations);
- Community-created championships with a deliberately small ruleset + join code;
- Event calendar (UTC timestamps, local display) and driver attendance confirmation (`Pending`, `Confirmed`, `Declined`, `Absent`, `ReplacedByReserve`);
- One original car + one original circuit (PC controls first);
- Multiplayer race targeting up to **20 drivers** (capped at measured safe capacity from Phase 1);
- Server-authoritative/validated lap tracking, timing, and finish order;
- Dedicated reserved race server flow (`TeleportOptions.ReservedServerId` + `TeleportAsync`);
- Immutable official race results + deterministic championship standings;
- Persistence across sessions with Staging/Production data separation.

### Explicitly out of MVP (deferred to Phase 4+)
- Transfer market, formal driver contracts, and salaries;
- Team treasury, sponsorships, and complete economy;
- Vehicle upgrades, R&D trees, and car setup tuning;
- Evolving headquarters;
- Multiple vehicle categories and multiple circuits;
- Practice/qualifying sessions, pit stops, tire/fuel strategy, damage, flags, weather;
- Mobile driving controls and elaborate spectator camera suites.

---

## Prioritized Incremental Implementation Plan (Vertical Slices)

> **Delivery rule:** Never build multiple slices in one pass. Each slice must be runnable, verifiable, and reviewed before starting the next.

### Phase 0 — Foundation & Toolchain
#### **Slice 0 (Smallest Immediate Next Task): Git, Toolchain & Rojo Hygiene**
- **Dependencies:** Owner approval of [ADR 0005](../adr/0005-toolchain-rojo-luau-and-testing.md).
- **Scope:**
  - Initialize Git repository and refine `.gitignore` (`*.rbxl`, `*.rbxlx`, `*.lock`, `sourcemap.json`).
  - Migrate `aftman.toml` → `rokit.toml` (`rojo@7.7.1`, `selene`, `stylua`, `lune`) and add minimal `stylua.toml` and `selene.toml`.
  - Clean up `default.project.json` (remove stock `Baseplate` and `Lighting` `Voxel` overrides; configure `$ignoreUnknownInstances` for Studio-managed assets).
  - Add `--!strict` to starter entrypoints and verify `rojo serve`, `rojo sourcemap`, `stylua --check`, `selene`, and a trivial `lune` smoke test.
  - Create private **`SCUDERIA [Staging]`** Experience in Roblox Studio (with separate Paddock + Race places ready for later phases).
- **Acceptance criteria:**
  - Clean `git status` with initial commit.
  - `rojo serve` connects cleanly to Studio without deleting Studio-created Workspace parts.
  - `stylua --check`, `selene`, and `lune` smoke test all exit `0`.
- **Key risks:** Studio plugin version mismatch with Rojo 7.7.1 (mitigate via `rojo plugin install`).

---

### Phase 1 — Racing Prototype (Single Test Place)
*Goal: Retire the #1 technical risk (multiplayer vehicle physics & race integrity) BEFORE investing in menus, DataStores, and community UI.*

#### **Slice 1A: Vehicle Physics & Networking Spike (ADR 0004 Gate)**
- **Dependencies:** Slice 0; owner choice of MVP vehicle archetype (Formula vs. GT).
- **Scope:**
  - Build one blockout original vehicle + simple test oval/circuit in Studio.
  - Prototype **Candidate A (Roblox Server Authority — `BindToSimulation` + Input Action System)** and test at 0 / 100 / 200 ms simulated ping and with up to 20 moving cars.
  - If Candidate A fails latency/CPU/rollback criteria, prototype **Candidate B (`SetNetworkOwner` + kinematic plausibility bounds)**.
  - Document measured benchmarks and update [ADR 0004](../adr/0004-vehicle-physics-and-race-integrity.md) to `Accepted`.
- **Acceptance criteria:**
  - Measured server step time, visual smoothness at 150 ms ping, and max safe car count recorded.
  - Clear go/no-go decision recorded in ADR 0004.
- **Key risks:** Rollback snapping in wheel-to-wheel contact; 20-car server CPU spike.

#### **Slice 1B: Core Driving Feel, Camera & Minimal Race Loop**
- **Dependencies:** Slice 1A (locked physics model).
- **Scope:**
  - Refine handling for one original car on one original blockout circuit (PC keyboard controls + chase/cockpit camera + basic speed/lap HUD).
  - Server-observed sequential checkpoint gates, lap counter, server-clock (`os.clock()`) lap timing, grid spawn, start-lights hold, finish detection, and race results summary table.
  - Pure-Luau unit tests (`lune`) for checkpoint sequencing, lap/best-lap calculation, and finish ordering.
- **Acceptance criteria:**
  - 2–4 clients in Studio Local Server complete a 3-lap race from grid countdown to finish table with zero client-trusted timing.
  - Skipping a checkpoint or driving backward does not advance lap count.
  - Unit tests pass under `lune`.
- **Key risks:** Missed checkpoint triggers at high velocity (mitigate with segment/swept intersection or generous gate depth rather than thin `Touched` parts).

---

### Phase 2 — Persistent Community Core (Paddock Place)
*Goal: Prove persistent identities, teams, championships, and server-authoritative remote validation.*

#### **Slice 2A: Server Remote Gateway, Validation & DataStore Repository Layer**
- **Dependencies:** Slice 0; owner approval of [ADR 0002](../adr/0002-datastore-aggregates-and-consistency.md).
- **Scope:**
  - Shared schema validators, error codes, and server-side per-player rate limiter.
  - Thin `DataStoreService` wrapper supporting `UpdateAsync`, schema versioning, bounded retry/backoff, and Studio `dev_` scope guard.
  - `Players` basic profile load/save on join/leave + `BindToClose`.
  - Pure-Luau unit tests for payload validation, rate limiting, and schema serialization.
- **Acceptance criteria:**
  - Malformed, oversized, `NaN`/`Inf`, or spammed remote payloads are rejected cleanly without server errors.
  - Player profile persists across reconnects in Staging.
- **Key risks:** Accidental write-spam on join/leave; Studio API Services disabled locally.

#### **Slice 2B: Persistent Teams & Roles**
- **Dependencies:** Slice 2A; owner decision on team membership cardinality (1 vs. multiple teams).
- **Scope:**
  - Create team (with mandatory server-side `TextService:FilterStringAsync` + preset colors/emblem).
  - Invite player, accept/decline invite, assign Primary 1 / Primary 2 / Reserve slots, leave/kick, transfer ownership.
  - Minimal Paddock UI to exercise all team flows.
- **Acceptance criteria:**
  - Only the Team Principal can invite, assign slots, or kick; forged client requests from non-principals are rejected.
  - Unfiltered text is never saved if `TextService` fails.
  - Roster state survives server restart in Staging.
- **Key risks:** Cross-key drift between `Players` and `Teams` (mitigate by treating `Teams` as authoritative and self-healing stale player references on read).

#### **Slice 2C: Community Championships & Team Registration**
- **Dependencies:** Slice 2B.
- **Scope:**
  - Create championship with bounded MVP ruleset, generate unique `joinCode` (`JoinCodes` store), configure ordered calendar rounds (UTC timestamps) and points table.
  - Teams join via `joinCode` (open or organizer-approved) and nominate eligible drivers from their roster.
  - Enforce official vs. community separation (`isOfficial` locked server-side).
- **Acceptance criteria:**
  - Community organizer can create a championship, share a join code, and approve/register teams.
  - Community organizer cannot spoof official status or edit another organizer's championship.
  - Pure-Luau unit tests cover points rules, tie-breakers, and registration invariants.
- **Key risks:** Duplicate join code collisions (mitigate with `UpdateAsync` uniqueness check on `jc_<code>`).

---

### Phase 3 — Organized Competition Loop (End-to-End MVP!)
*Goal: Connect Paddock → Attendance → Reserved Race Server → Official Standings.*

#### **Slice 3A: Event Calendar, Attendance Confirmation & Reserve Substitution**
- **Dependencies:** Slice 2C.
- **Scope:**
  - Client local-time display (`DateTime:FormatLocalTime`) of UTC schedule & deadlines.
  - Driver confirms/declines attendance (`Pending` → `Confirmed` / `Declined`) before `confirmationDeadlineUtc`.
  - Team Principal substitutes an eligible Reserve Driver (`ReplacedByReserve`).
  - Write-coalesced `EventAttendance` persistence to respect the ~6s per-key DataStore cooldown.
- **Acceptance criteria:**
  - Server rejects confirmations after `confirmationDeadlineUtc` (`os.time()`).
  - 10–20 simultaneous confirmations do not drop writes or trigger 301–306 queue errors.
  - Unit tests verify all attendance state transitions and deadline enforcement.
- **Key risks:** Concurrent write contention on a single round's attendance key.

#### **Slice 3B: Reserved Race Server Allocation & Authorized Teleport Flow**
- **Dependencies:** Slice 1B + Slice 3A; owner approval of [ADR 0003](../adr/0003-multi-place-and-reserved-race-servers.md).
- **Scope:**
  - Organizer (or approved window trigger) allocates a single `ReservedServerId` (`HttpService:GenerateGUID(false)`) stored atomically in `MemoryStoreService`.
  - Paddock teleports eligible participants via `TeleportService:TeleportAsync` with `TeleportInitFailed` retry handling.
  - Race Place reads `game.PrivateServerId`, loads authoritative roster/attendance from DataStore, authorizes joining players, and spawns verified drivers onto the grid.
  - Best-effort `MessagingService` notification to Paddock servers that the lobby is open.
- **Acceptance criteria:**
  - Two concurrent launch clicks from different Paddock servers produce **only one** reserved server.
  - Unregistered players cannot spawn onto the race grid even with tampered client state.
  - Verified end-to-end in the published **Staging Experience**.
- **Key risks:** `MemoryStoreService` TTL expiry or orphaned session key after server crash.

#### **Slice 3C: Idempotent Result Publication & Championship Standings**
- **Dependencies:** Slice 3B.
- **Scope:**
  - At race finish (or grid timeout), Race Server writes immutable `EventResults` (with team/driver name snapshots and `idempotencyKey`), then applies points to `Championships` standings via `UpdateAsync`.
  - Reconciliation check in Paddock if a race finished while standings update failed.
  - Standings UI (Drivers & Constructors) + Race History view in Paddock.
  - Return-to-Paddock teleport flow.
- **Acceptance criteria:**
  - Re-running result publication with the same `idempotencyKey` never doubles points.
  - Renaming a team or removing a driver after the race does not alter historical race results or points.
  - Standings survive full server restart and match pure-Luau scoring unit tests.
- **Key risks:** Race server closing before DataStore write finishes (mitigate with `BindToClose` within 30s budget + immediate write at race finish rather than waiting for shutdown).

---

### Phase 4 — Management Systems (Post-MVP)
- Driver contracts, durations, release clauses, and transfer history.
- Server-authoritative team treasury, prize payouts, salaries, and idempotent financial ledger.
- Bounded vehicle setup & R&D development (strictly non-pay-to-win).
- Team headquarters & sponsorships.
- Additional vehicles, circuits, practice/qualifying, and race-control systems (penalties, pits, weather).

### Phase 5 — Release Readiness (Pre-Public Launch)
- Onboarding & first-time driver tutorial.
- Moderation tooling, abuse reporting, and GDPR Right to Erasure runbook/handler.
- Dedicated exploit red-team testing (remote fuzzing, physics tampering, teleport spoofing).
- 20-player load & latency testing on live Staging servers (including low-end PC & initial mobile UI readiness).
- Telemetry/analytics, closed beta with a real test league, and balancing.

---

## MVP Exit Criteria
MVP is complete when a real community playtest in Staging executes the full loop with zero manual database intervention:
1. Players create persistent teams and assign rosters.
2. An organizer creates a championship and shares its join code.
3. Teams register drivers and drivers confirm/decline attendance (including at least one reserve substitution).
4. Eligible drivers teleport into a single dedicated reserved race server (unauthorized users blocked).
5. Drivers complete a multiplayer race with server-validated timing and finish order.
6. Official results publish idempotently, standings update accurately, and all records survive rejoining.
7. Invalid or forged remote calls cannot alter permissions, rosters, attendance, or official results.
