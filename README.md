# SCUDERIA

A community-driven motorsport platform built on Roblox.

## Current status
**Slice 1A & Slice 1B completed via Roblox Studio MCP.** [ADR 0004](docs/adr/0004-vehicle-physics-and-race-integrity.md) is **Accepted** (`ServerAuthority` locked after 0/100/200 ms & 1/10/20-car benchmarks). Workflow migrated from Rojo to **Roblox Studio MCP** ([ADR 0005](docs/adr/0005-toolchain-rojo-luau-and-testing.md)). Slice 1B minimal race loop (server-authoritative sequential checkpoints, `os.clock()` timing, 5-light countdown semáforo, live HUD, and results table) is implemented and verified in Studio.

## Vision
SCUDERIA lets players create and participate in motorsport communities: persistent teams, independent championships, scheduled race events, attendance management, multiplayer races, and official competitive records.

The experience should feel like a traditional motorsport institution: prestigious, competitive, and community-driven—not merely a collection of disconnected races.

## Initial product loop
1. A player creates or joins a team.
2. An organizer creates a championship and configures its rules and calendar.
3. Teams register drivers for the championship.
4. Drivers confirm attendance for scheduled events.
5. Participants enter a dedicated race server and compete.
6. The server validates the event and records official results.
7. Championship standings and driver/team rankings update.

## Technology direction
- **Roblox Studio** for 3D authoring (tracks, vehicles, lighting), integration testing, and publishing.
- **Luau (`--!strict`)** for server, client, and shared game logic.
- **Roblox-native services** (`DataStoreService`, `OrderedDataStore`, `MemoryStoreService`, `MessagingService`, `TeleportService`, `TextService`) for persistence, coordination, matchmaking, and moderation.
- **Roblox Studio MCP** for direct live script authoring, playtesting, network latency simulation, and place management (Rojo retired per [ADR 0005](docs/adr/0005-toolchain-rojo-luau-and-testing.md)).
- **Rokit** for pinned CLI tooling (`selene`, `stylua`, `lune`).
- **Git** for version control (`src/` mirrors Studio scripts 1:1).

## Repository map
- `AGENTS.md` — persistent engineering rules and workflow for coding agents.
- `docs/product/` — product vision and game design (`vision.md`, `game-design.md`).
- `docs/architecture/` — system architecture, verified platform limits, and security (`overview.md`, `security-and-integrity.md`).
- `docs/adr/` — architecture decision records (`0001`–`0005`).
- `docs/planning/` — phased MVP implementation plan and risk register (`mvp-and-roadmap.md`, `risk-register.md`).
- `docs/operations/` — verified local environment and development workflow (`development-setup.md`).
- `prompts/` — task prompts for coding agents.
- `src/` — initial Rojo Luau scaffold (`client/`, `server/`, `shared/`).

## Important
The name **SCUDERIA** is a common motorsport term and is used by existing organizations and brands. Treat it as a working project name until trademark, Roblox experience-name, domain, and social-handle checks are completed. Do not imply legal exclusivity, and do not copy real-world liveries, logos, car designs, or circuit identities.
