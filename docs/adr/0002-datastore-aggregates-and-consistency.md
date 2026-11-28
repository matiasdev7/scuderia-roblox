# ADR 0002: DataStore aggregates, contention control, and consistency

- **Status:** Accepted (Approved by owner on 2026-11-28)
- **Date:** 2026-11-28

## Context
SCUDERIA's domain has natural relationships (Players ↔ Teams ↔ Championships → Events → Attendance → Results → Standings), whereas Roblox `DataStoreService` is a key-value document store with verified platform limits (`create.roblox.com`):
- Max **4 MB** per key; max **50 characters** for DataStore name, scope, and key.
- Per-key write cooldown of **~6 seconds**; exceeding limits queues up to **30 requests** per queue before dropping with error codes `301–306`.
- `UpdateAsync` counts against **both** read and write request budgets; `ListKeysAsync` is strictly throttled and unsuitable for live UI search/browsing.
- `OrderedDataStore` supports **integers only** and has **no versioning or metadata**.
- No multi-key ACID transactions; `game:BindToClose` has a hard **30-second** shutdown cap.
- Total storage scales at `500 MB + 1 MB × lifetime users`.

A naive relational-style layout or storing an entire active championship + all attendance clicks in one mutable key will cause write contention, throttling, and partial-update corruption.

## Decision
1. **Model explicit aggregate roots per DataStore key** (all keys ≤ 50 chars, e.g., short prefixes + compact IDs):
   - `Players` store → key `p_<userId>`: player profile, active team ID(s), lightweight championship references, career summary counters.
   - `Teams` store → key `t_<teamId>`: team identity (server-filtered name/tag, preset colors/emblem), `ownerUserId`, roster slots, pending invites, `revision`.
   - `Championships` store → key `c_<champId>`: ruleset, organizer ID, calendar metadata, registered team/driver roster, compiled standings summary, `revision`.
   - `EventAttendance` store → key `ea_<champId>_<round>`: per-round attendance map and reserve substitutions, isolated from the main championship config key to isolate write contention.
   - `EventResults` store → key `er_<champId>_<round>`: **immutable once finalized** official race result document with embedded participant snapshots (`userId`, `teamId`, `teamNameSnapshot`, laps, times, points, `idempotencyKey`).
   - `JoinCodes` store → key `jc_<code>`: maps a short uppercase join code to `champId` so community teams can join public or private championships in O(1) without `ListKeysAsync`.
   - `PublicDirectory` store → key `dir_open_champs`: bounded list (max 50 entries) of active `visibility = "public"` championships for MVP browsing; `visibility = "private"` championships are never added to this directory and are joinable strictly by `joinCode`.
2. **Use `UpdateAsync` with schema versioning and idempotency**:
   - Every aggregate includes `schemaVersion` and monotonic `revision`.
   - Consequential mutations (especially publishing official results and applying points to standings) carry an `idempotencyKey` checked inside `UpdateAsync`. If already recorded in `Championships.appliedEventKeys`, the callback returns `nil` (aborting write without double-counting).
3. **Mitigate the ~6-second per-key write cooldown**:
   - Separate `EventAttendance` from `Championships`.
   - On any server handling multiple attendance updates for the same round, coalesce pending mutations in memory and flush at most once every 6–8 seconds (or immediately on demand when idle), and retry `UpdateAsync` cleanly with bounded backoff on conflict.
4. **Accept eventual consistency across aggregates via immutable snapshots + reconciliation**:
   - Write order for race completion: (a) commit immutable `EventResults` (`er_<champId>_<round>`) first; (b) apply idempotent standings update to `Championships` (`c_<champId>`).
   - If step (b) fails (e.g., server crash or `BindToClose` timeout), the `EventResults` record already exists and can be reconciled/re-applied idempotently when the championship is next loaded in the Paddock.
5. **Isolate development/staging data from production**:
   - Use a dedicated **Staging Roblox Experience** (separate Universe ID) for all live DataStore/Teleport tests, plus a Studio scope guard (`dev_`) during local Studio runs.

## Alternatives considered
1. **Single mega-document per Championship (config + all rounds + all attendance + full lap telemetry):** Simple reads, but hits the ~6s per-key write limit under 20 concurrent attendance confirmations and risks growing toward the 4 MB ceiling.
2. **Using `ListKeysAsync` to power a public championship browser:** Violates official Roblox guidance due to strict throttling.
3. **External SQL database:** Premature operational complexity (rejected by [ADR 0001](0001-roblox-native-modular-monolith.md)).

## Consequences
### Positive
- Respects verified Roblox DataStore size, key-length, and per-key write limits.
- Race results are immutable, auditable, and resistant to duplicate points on retry.
- Team renames or roster departures never corrupt historical standings.

### Trade-offs
- Cross-aggregate invariants (e.g., player's `teamId` vs. team's roster list) can briefly drift if a server crashes mid-operation; requires lightweight self-healing checks on read (the Team aggregate is authoritative for roster membership).
- Public championship discovery in MVP relies on join codes (and optionally a single small curated/recent directory key) rather than full-text search.

## Resolved design decisions (2026-11-28)
- **Team membership cardinality:** Enforced as **1 active team per player** in MVP, but modeled in `Players` (`p_<userId>`) as `teamIds: { string }` (array) so expanding to `1:N` later requires zero schema migration.
- **Championship discovery:** Supports **both** `joinCode` (for public & private championships) and a bounded `PublicDirectory` key (`dir_open_champs`) for public championships; private championships (`visibility = "private"`) stay hidden from the public directory.
