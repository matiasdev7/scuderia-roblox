# SCUDERIA

A community-driven motorsport platform built on Roblox.

## Current status
**Pre-production / foundation validated.** The repository contains product, architecture, ADR, planning, risk, and operations documentation alongside an initial `rojo init` code scaffold (`default.project.json`, `aftman.toml`, and placeholder `src/` scripts). No gameplay systems are implemented yet, and Git version control has not yet been initialized in the local workspace.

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
- **Rojo 7.7.x** in a partially-managed workflow (filesystem/Git owns Luau source; Studio owns 3D place assets).
- **Rokit** (proposed migration from legacy Aftman) for pinned CLI tooling (`rojo`, plus proposed `selene`, `stylua`, and `lune`).
- **Git** for version control.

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
