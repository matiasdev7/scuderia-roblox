# ADR 0003: Multi-place topology and reserved race servers

- **Status:** Proposed
- **Date:** 2026-11-28

## Context
SCUDERIA has two fundamentally different runtime workloads:
1. **Paddock / Community Hub:** Persistent social lobby where players manage teams, browse calendars, confirm attendance, and view standings (can safely host higher player counts, UI-heavy, low physics cost).
2. **Race Session:** Latency-sensitive multiplayer race targeting up to 20 drivers on a circuit with high-frequency physics, strict roster authorization, and deterministic start-to-finish lifecycle.

Running both in a single public server risks random non-participants filling slots, physics degradation from unrelated lobby activity, and complex multi-event isolation.

Official Roblox documentation (`create.roblox.com`, verified 2026-11-28) establishes two critical API facts:
- `TeleportService:ReserveServer()`, `ReserveServerAsync()`, and `TeleportOptions.ReservedServerAccessCode` are **DEPRECATED**.
- The modern, recommended API is generating a unique GUID with `HttpService:GenerateGUID(false)`, setting `TeleportOptions.ReservedServerId`, and calling `TeleportService:TeleportAsync()`. Reusing that `ReservedServerId` routes late joiners or reconnecting players to the same reserved server.
- `Player:GetJoinData()` is verified by Roblox on the server (within 48h, from your experience, for that player), whereas client-side `GetLocalPlayerTeleportData()` is untrusted. Still, `TeleportData` must never be trusted for mutable permissions or balances.
- Roblox has **no always-on background cron server** when no players are online.

## Decision
1. **Adopt a two-Place Universe topology** (within one Roblox Experience so DataStores, MemoryStore, and MessagingService are shared):
   - **Place 1 — Paddock (Start Place):** Community hub, teams, championships, attendance, standings, and race launch.
   - **Place 2 — Race Place (Sub-Place):** Lightweight racing environment hosting one event per reserved server (`MaxPlayers` sized for validated grid capacity + optional organizer/spectator slots).
   - *Phasing:* Keep **Phase 1 (Racing Prototype)** in a single standalone test place for fast iteration; introduce the two-place teleport flow in **Phase 3**.
2. **Use modern `TeleportOptions.ReservedServerId` + `MemoryStoreService` session registry**:
   - When an authorized organizer clicks **Open Race Lobby** (or an eligible driver triggers on-demand launch inside an approved event window), the Paddock server performs an atomic `MemoryStoreHashMap:UpdateAsync` (or `SortedMap:UpdateAsync`) keyed by `event_<champId>_<round>` to claim or reuse a single `reservedServerId = HttpService:GenerateGUID(false)` (TTL e.g. 2–4 hours). This prevents two Paddock servers from spawning duplicate race servers for the same event.
   - Store the reverse mapping `server_<reservedServerId> -> { champId, round, status, createdAt }` in `MemoryStoreService` (and persist `activeReservedServerId` on the event record if needed for longer recovery).
   - Teleport eligible players using `TeleportOptions.ReservedServerId = reservedServerId` and immutable routing hint `TeleportData = { champId = champId, round = round }`.
   - Listen to `TeleportService.TeleportInitFailed` and retry with bounded backoff using the provided `retryOptions`.
3. **Authorize every player on arrival in the Race Place**:
   - The Race Server identifies its event via `game.PrivateServerId` matched against `MemoryStoreService` (and cross-checked with `Player:GetJoinData()`).
   - It loads the authoritative `Championship` and `EventAttendance` from `DataStoreService` and verifies `player.UserId` is an eligible confirmed driver (or permitted reserve/organizer) before assigning a grid slot.
4. **Handle notifications, disconnects, and shutdowns safely**:
   - Optionally publish a `MessagingService` notification (`"event_lobby_opened"`, < 1 KB) so Paddock servers refresh UI immediately; Paddock UI also falls back to reading `MemoryStoreService` on demand (MessagingService is never the source of truth).
   - Register `game:BindToClose` in the Race Place to flush pending finalized results within Roblox's **30-second** shutdown cap, and clean up the active `MemoryStoreService` entry when the race concludes or aborts.

## Alternatives considered
1. **Single Place hosting both Paddock and Races:** Simpler in early prototypes (no teleport testing), but cannot isolate 20-car race physics/slots cleanly from casual lobby players and prevents independent `Workspace.AuthorityMode` or `MaxPlayers` tuning.
2. **Legacy `TeleportService:ReserveServer()` / `ReservedServerAccessCode`:** Deprecated in official Roblox documentation.
3. **External scheduler/cron to auto-start races:** Requires external infrastructure (rejected by [ADR 0001](0001-roblox-native-modular-monolith.md)) and still cannot keep an empty Roblox server alive without players.

## Consequences
### Positive
- Clean separation of social hub and high-performance racing server.
- Uses current non-deprecated Roblox APIs with atomic `MemoryStoreService` deduplication so duplicate race servers cannot be spawned for the same round.
- Supports authorized late-joins/rejoins via shared `ReservedServerId`.

### Trade-offs
- `TeleportService` cannot be tested in local Studio Play Solo; Phase 3 requires testing in the published **Staging Experience**.
- Requires explicit handling of empty/abandoned reserved servers and mid-race crashes (if a server crashes mid-race before finish, no official result is published and the organizer can re-open the round).

## Open questions
- Should only the championship organizer be allowed to open a race lobby in MVP, or should any confirmed driver be able to trigger it once the scheduled UTC start window opens?
- What is the disconnect/rejoin rule after race start (spectate/DNF vs. resume from pit lane)?
