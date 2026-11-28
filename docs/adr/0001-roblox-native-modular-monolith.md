# ADR 0001: Start with a Roblox-native modular monolith

- **Status:** Accepted (Approved by owner on 2026-11-28)
- **Date:** 2026-11-28

## Context
SCUDERIA is an early-stage Roblox motorsport platform. Its core loop (teams → championships → scheduled attendance → multiplayer racing → official standings) and platform physics/networking constraints have not yet been validated in practice. Introducing an external backend (e.g., Java/Spring + external SQL database + auth bridge + hosting/ops) before proving the Roblox experience would add latency, secret-management risk (`HttpService` request budgets and API keys), deployment overhead, and dual-system failure modes with no demonstrated need.

## Decision
Build SCUDERIA as a **Luau (`--!strict`) modular monolith** backed exclusively by **Roblox-native cloud services** (`DataStoreService`, `OrderedDataStore`, `MemoryStoreService`, `MessagingService`, `TeleportService`, `TextService`), organized into cohesive domain modules with explicit interfaces.

Revisit an external service **only if** a concrete, measured requirement emerges that Roblox-native services cannot reasonably satisfy (for example: external web portal/Discord league sync via Open Cloud, cross-experience global full-text championship search at large scale, or complex relational analytics beyond DataStore + Open Cloud capabilities).

## Alternatives considered
1. **External Java/Spring + SQL backend from day one:** Gives relational queries and cron jobs, but introduces external hosting cost, `HttpService` rate-limit coupling (500 req/min/server), authentication bridging, latency, and operational burden before gameplay is validated.
2. **Distributed microservices from day one:** Premature operational and schema-coordination overhead for a small team.
3. **Roblox-native modular monolith (Recommended):** Zero external infra, native player identity (`UserId`), native UGC filtering, native reserved-server placement, and clean module boundaries that keep future extraction possible.

## Consequences
### Positive
- Single deployment target (Roblox Experience) and faster vertical-slice iteration.
- Native integration with Roblox identity, moderation (`TextService`), sessions, and reserved servers.
- Zero external server hosting or API-secret surface during MVP.

### Trade-offs & constraints
- Persistence must be designed around DataStore key-value limits and no multi-key ACID transactions (see [ADR 0002](0002-datastore-aggregates-and-consistency.md)).
- No always-on background cron process exists when servers are empty; scheduled events must be triggered lazily or by organizers (see [ADR 0003](0003-multi-place-and-reserved-race-servers.md)).
- Complex cross-championship search/filtering is limited in MVP (mitigated via invite/join codes and bounded directory keys).
- Module boundaries must be enforced deliberately through code review and pure-Luau domain separation.

## Follow-up
Validate the dependent architectural decisions before finalizing MVP architecture:
- [ADR 0002: DataStore Aggregates and Consistency](0002-datastore-aggregates-and-consistency.md)
- [ADR 0003: Multi-Place Topology and Reserved Race Servers](0003-multi-place-and-reserved-race-servers.md)
- [ADR 0004: Vehicle Physics and Race Integrity Strategy](0004-vehicle-physics-and-race-integrity.md)
- [ADR 0005: Toolchain, Rojo Workflow, Luau Typing, and Testing](0005-toolchain-rojo-luau-and-testing.md)
