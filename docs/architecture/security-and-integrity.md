# Security and Competitive Integrity

## Trust boundary
Everything received from a client is untrusted, including UI selections, client timestamps, vehicle transforms (under client ownership), claimed lap completions, and requested rewards.

## Remote communication & validation
Verified Roblox network constraints:
- `RemoteEvent` and `UnreliableRemoteEvent` share an engine throttle of **~500 requests/second per client**.
- `UnreliableRemoteEvent` drops any payload exceeding **1,000 bytes** and offers no ordering or delivery guarantee—use it only for ephemeral telemetry/visual feedback, never for domain mutations.
- Never invoke `RemoteFunction:InvokeClient()` from the server (a malicious or disconnected client can yield indefinitely and leak server coroutines).

For every client-to-server `RemoteEvent` / `RemoteFunction`:
1. **Identity**: Use the server-supplied `player` parameter exclusively; never trust a `userId` inside the payload.
2. **Rate limit**: Apply per-player server-side token buckets or `os.clock()` cooldowns per action category.
3. **Schema & type validation**: Validate `typeof()`, string byte/character length, table depth, finite numbers (`x == x` and `math.abs(x) < math.huge` to block `NaN`/`Inf`), and reject unexpected keys.
4. **Authorization**: Verify contextual role permissions (e.g., team principal, championship organizer, official admin) against authoritative server state.
5. **Domain state**: Verify deadlines (`os.time()`), capacity, eligibility, and legal state transitions before mutating state.
6. **Safe errors**: Return structured, generic error codes to clients; log detailed diagnostics server-side without leaking internal state or other players' private data.

## Teleport & reserved-server authorization
Verified Roblox `TeleportService` security behavior:
- `TeleportService:GetLocalPlayerTeleportData()` (client-side) is **completely untrusted**.
- `Player:GetJoinData()` (server-side) is verified by Roblox as originating from your experience within 48 hours for that player—making it suitable for **immutable routing hints** (such as `eventId` / `championshipId`).
- **Rule**: A reserved race server must still authorize every arriving player against authoritative `DataStoreService` / `MemoryStoreService` state keyed by `game.PrivateServerId` and `player.UserId`. Unauthorized joiners must be rejected or routed to spectator mode (if permitted), never spawned onto the starting grid.

## Race integrity
Never accept a client-submitted lap time, sector split, or final finishing position as authoritative.

### Under Roblox Server Authority (Candidate A — Phase 1 spike)
- The server owns physics simulation (`Workspace.AuthorityMode = Enum.AuthorityMode.Server`); clients submit bounded inputs only.
- Exploiters cannot arbitrarily teleport or inject velocity.
- The server still enforces ordered checkpoint gates, pit/track boundaries, race start hold, and idempotent result recording.

### Under Client Network Ownership (Candidate B — fallback if needed)
- Because `BasePart:SetNetworkOwner(driver)` grants the client full control over assembly physics, the server must run layered plausibility validation:
  - strict sequential checkpoint/sector traversal (anti-shortcut);
  - server-clock (`os.clock()`) lap and sector timestamps with minimum physically achievable sector time bounds;
  - speed, acceleration, and per-step displacement bounds (`NaN`/`Inf` sanitization);
  - grid-start movement lock verification;
  - duplicate finish suppression.
- Thresholds must be calibrated against measured car physics and realistic 150–250 ms ping profiles to prevent false-positive disqualifications.
- Flagged anomalies should be logged with telemetry snapshots for review rather than relying on fragile instant bans during MVP.

## Official vs. community boundaries
- Community championship organizers may configure and manage only championships they own (or are delegated to administer).
- Community championships can never set `isOfficial = true`, modify global player profiles directly, or award global currency/prestige outside validated platform rules.
- Official championship creation requires server-verified studio/group admin privileges.

## Economy and ownership (Phase 4 — post-MVP)
Future purchases, prizes, salaries, and transfers must:
- execute exclusively on the server;
- verify current balance and eligibility inside `DataStore:UpdateAsync`;
- carry an `idempotencyKey` stored in a bounded recent-operations ledger to prevent double application on retry;
- never trust client-supplied prices, prize tiers, or amounts.

## UGC moderation & privacy compliance
- **Mandatory text filtering**: Every player-authored string visible to other players (team names, 3-character tags, championship names, descriptions) **must** pass server-side `TextService:FilterStringAsync(rawText, player.UserId, context)` followed by `GetNonChatStringForBroadcastAsync()` before persistence or broadcast. If Roblox text filtering errors, abort the write rather than storing unfiltered text.
- **Visual assets**: MVP restricts team emblems and colors to curated presets to avoid unmoderated decal abuse.
- **Right to Erasure (GDPR)**: Before public launch (Phase 5), implement a documented erasure handler/runbook for Roblox Right to Erasure requests covering `UserId` keys across player profiles, team rosters, and championship records (anonymizing historical result entries while preserving competitive standings integrity).
