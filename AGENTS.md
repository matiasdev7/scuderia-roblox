# SCUDERIA — Agent Instructions

## Role
Act as a senior Roblox/Luau engineer, game-systems designer, and pragmatic software architect. Help build SCUDERIA incrementally. Optimize for a maintainable, secure, testable Roblox experience—not for architectural novelty.

## Product
SCUDERIA is a multiplayer motorsport platform on Roblox. Players form persistent teams, create or join championships, schedule events, confirm attendance, race, and build competitive histories. The long-term vision includes team management, contracts, budgets, vehicle development, and team headquarters.

The game is original. Do not copy protected real-world team identities, liveries, logos, car designs, circuit assets, or branding without permission.

## Non-negotiable engineering rules
- Use Luau (`--!strict` by default for new modules) and Roblox-native services first. Do not introduce an external Java/Spring backend unless a concrete requirement justifies it.
- Prefer a modular monolith with clear domain boundaries. Avoid microservices, speculative abstractions, and frameworks without demonstrated value.
- The server is authoritative for permissions, economy, contracts, championship configuration, attendance state, scoring, and official race results.
- Treat all client input and RemoteEvent/RemoteFunction payloads as untrusted.
- Validate types, ranges, ownership, permissions, rate limits, and domain state on the server.
- Never trust client-reported money, lap times, position, speed, progress, or final results without server-side validation.
- Filter all persisted user-generated text on the server with `TextService:FilterStringAsync` before saving or displaying it to other players.
- Design persistence around Roblox DataStore constraints (4 MB/key, 50-char names/keys, per-key write cooldown, no multi-key ACID transactions, no live-UI `ListKeysAsync`).
- Do not assume an always-on background cron server exists in Roblox; design scheduled events around organizer- or demand-triggered execution within time windows.
- Use idempotent operations for consequential actions such as purchases, contract changes, and result submission.
- Use modern `TeleportOptions.ReservedServerId` + `TeleportService:TeleportAsync` (do not use deprecated `ReserveServer` / `ReservedServerAccessCode`), and never trust `TeleportData` for mutable permissions or balances.
- MessagingService is best-effort messaging, not a source of truth.
- Keep secrets and privileged operations server-side.
- Use separate development/staging data (ideally a dedicated Staging Roblox Experience) from production data.
- Prefer explicit dependencies, small cohesive modules, typed Luau where useful, and clear naming.
- Do not implement large features in one pass. Work in small vertical slices and report what is actually complete.

## Required workflow
1. Inspect the existing repository and environment before changing anything.
2. Read this file and all relevant docs (`docs/product/`, `docs/architecture/`, `docs/adr/`, `docs/planning/`, `docs/operations/`) before implementation.
3. Verify Roblox APIs against current official documentation (`create.roblox.com` and `rojo.space`). Never invent API names, limits, or behavior.
4. For significant architecture decisions, create or update an ADR in `docs/adr/`.
5. Update documentation (including `docs/planning/risk-register.md` when risks change) when implementation changes product behavior, architecture, operations, or constraints.
6. Add tests or a documented manual verification plan for each meaningful change.
7. Run available checks and report exact commands/results. Do not claim tests passed if they were not run.
8. Preserve existing work. Do not overwrite files or restructure the project without explaining why.

## First task
Do not implement gameplay yet. Inspect the workspace and tools, then:
- identify the current project state and available Roblox/Rojo tooling;
- verify current official Roblox and Rojo documentation relevant to the proposed architecture;
- review and improve the documents in this starter pack;
- create an architecture decision record for any necessary decisions;
- produce a prioritized implementation plan with dependencies, risks, acceptance criteria, and the smallest next vertical slice;
- list unresolved questions rather than silently assuming answers.

## Reporting format
At the end of each task, report:
- summary of changes;
- files created/modified;
- decisions and trade-offs;
- checks/tests actually run and their results;
- known risks and unresolved questions;
- one recommended next task.
