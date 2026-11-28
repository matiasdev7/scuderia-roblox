# Game Design Document — Initial Scope

## 1. Championships
A championship is independent of any one team. A team may enter multiple championships, subject to each championship's rules.

### MVP championship ruleset (deliberately bounded)
To avoid premature complexity, the MVP championship configuration supports only:
- `name`, `description` (filtered via `TextService`), `season`, `visibility` (invite-code / public), and `organizerUserId`;
- `joinCode` for direct team registration without requiring a global search engine in MVP;
- race calendar: ordered list of rounds (`roundNumber`, scheduled UTC timestamp, `circuitId`, `lapCount`, `confirmationDeadlineUtc`);
- fixed single vehicle class (`mvp_gt_01` or `mvp_openwheel_01` — pending owner choice) and fixed single circuit;
- `maxTeams` and `maxDrivers` (capped at the validated race-server capacity, targeting up to 20);
- race-only format in MVP (practice and qualifying deferred until the core race loop is proven);
- simple configurable points table (default preset e.g. 25-18-15-12-10-8-6-4-2-1, plus deterministic tie-break: most wins → most 2nd places → earliest scored result);
- approval policy (`open_by_code` or `organizer_approval`) and reserve substitution toggle.

### Deferred championship rules (post-MVP)
- multi-category grids and custom eligible vehicle sets;
- qualifying formats (one-shot, knockout, sprint);
- steward/penalty adjudication workflows;
- drop-round / ballast / custom tie-break scripting.

### Official vs. community championships
Distinguish official championships administered by the platform from community-created championships. Community championships must not be able to alter global game data or grant themselves official status. Official organizer authority must be enforced server-side (e.g., Roblox Group rank or server-side allowlist).

## 2. Event scheduling and attendance
### Roblox scheduling constraint
Roblox does not provide an always-on background cron process when no servers are running. Therefore:
- all event times and confirmation deadlines are stored as **UTC Unix timestamps** and formatted locally on the client (`DateTime:FormatLocalTime`);
- confirmation deadlines are enforced lazily on every attendance/launch check by comparing `os.time()` against `confirmationDeadlineUtc`;
- race sessions are opened on demand by an authorized organizer (or automatically when the first eligible driver triggers launch within an approved pre-race window, if enabled).

### Event attendance states
- `Pending` — registered driver has not responded yet;
- `Confirmed` — driver confirmed participation before the deadline;
- `Declined` — driver explicitly opted out;
- `Absent` — driver did not join the race session before grid lock (recorded by race server);
- `ReplacedByReserve` — team principal swapped in an eligible reserve before grid lock.

Team principals can see the attendance status of their registered drivers. The server enforces confirmation deadlines, roster eligibility, and reserve substitution rules.

## 3. Teams
A team persists independently of a championship and contains:
- `ownerUserId` (Team Principal);
- roster slots: Primary Driver 1, Primary Driver 2, and optional Reserve Driver(s) (exact MVP roster cap to be confirmed by owner).

### Modeling rules
- Membership, permissions, and future contract status must be modeled separately.
- Roles are contextual: a Team Principal may also occupy a driver slot unless a championship explicitly forbids it.
- Leaving a team or renaming a team must **never** mutate historical race results or past championship standings. Results store immutable snapshots of `(userId, teamId, teamNameSnapshot)` at race lock time.

### Deferred team capabilities (post-MVP)
- full membership history log;
- custom livery decals and uniforms;
- team treasury and budgets;
- formal driver contracts and transfer market;
- headquarters and vehicle development.

## 4. Racing
### MVP race flow
1. **Event lobby / staging** — authorized participants arrive in the reserved race server; server verifies roster eligibility and spawns vehicles on grid slots (grid order: reverse standings, registration order, or random — pending owner decision for MVP without qualifying).
2. **Grid lock and countdown** — server locks the grid, spawns drivers into cars, holds controls during start lights, then releases at green.
3. **Race progression and lap tracking** — ordered server-observed sector/checkpoint progression and lap timing.
4. **Finish and result validation** — server records finish order, total race time, best valid lap, DNF/DNS states, and runs integrity checks.
5. **Result publication** — race server publishes an immutable, idempotent official result record to DataStore and updates championship standings.

### Disconnect and rejoin policy (to be validated in Phase 3)
- Before grid lock: a disconnected driver may rejoin the same reserved server via its stored `ReservedServerId`.
- After race start: owner decision needed on whether mid-race rejoins place the driver in spectator/pit-lane DNF or allow resuming on track.

### Deferred racing systems (post-MVP)
- practice and qualifying sessions;
- track-limits penalties, flags, safety car, pit stops, tire degradation, fuel, damage, and dynamic weather.

## 5. Vehicle handling and setup
Start with **one original vehicle** and a single stable handling model. The baseline should feel believable, readable, and consistent across 60–150 ms latencies rather than attempting a full hardcore simulator immediately.

### Deferred setup variables (post-MVP)
- front/rear aerodynamic balance;
- suspension stiffness and ride height;
- brake balance and tire pressure.

When introduced later, setup effects must be bounded, deterministic, and server-validated. Paid progression must never grant unfair competitive performance advantages.

## 6. Economy and progression — future (Phase 4)
Potential income: championship prizes, sponsorship rewards, performance bonuses.
Potential expenses: driver salaries, vehicle development, maintenance, headquarters upgrades.

Economy, contracts, and upgrades are strictly out of MVP. When implemented, all financial mutations must be server-authoritative, auditable, and idempotent.

## 7. Rankings
Keep distinct concepts separate in both UI and persistence:
- **Championship standings** (MVP) — driver and constructor points within a specific championship season;
- **Driver ranking** (post-MVP or basic MVP stat card) — cross-championship skill/rating metric;
- **Team / constructor ranking** (post-MVP) — aggregate team performance across eligible events;
- **Reputation / historical prestige** (post-MVP) — career trophies, titles, and community recognition.

Reputation is not the same as driving skill. Define global ranking formulas transparently before implementing global ratings.

## 8. Customization and moderation
- **MVP**: preset original team colors, accent patterns, and curated emblem IDs (safe by construction, zero unmoderated image uploads), plus server-filtered text (`TextService:FilterStringAsync`) for team names, short tags, and championship names/descriptions.
- **Post-MVP**: broader livery/uniform/headquarters customization only after moderation, asset validation, and reporting workflows are established.

## 9. Unresolved & resolved product decisions
- **Team membership cardinality (Resolved 2026-11-28):** 1 active team per player enforced in MVP, modeled as an array (`teamIds: { string }`) in `Players` so `1:N` can be enabled later without schema migration.
- **MVP community discovery (Resolved 2026-11-28):** Supports **both** `joinCode` and a bounded public directory (`PublicDirectory`) for `public` championships, plus `private` championships accessible only by `joinCode`.
- **Remaining open decisions (Phase 1 polish / Phase 3):**
  1. **MVP vehicle archetype:** Formula / open-wheel or GT / touring car for the final MVP car?
  2. **MVP grid order (without qualifying):** Registration order, reverse championship standings, or random?
  3. **Mid-race disconnect handling:** Permanent DNF + spectate on rejoin, or allow re-spawning in pit lane?
