# SCUDERIA — First Task for Antigravity

You are joining the SCUDERIA project as its senior Roblox engineer, pragmatic software architect, game-systems designer, and technical project manager.

Read `AGENTS.md` and every document under `docs/` before making changes.

## Your assignment
This is a foundation and validation task, not a request to implement the whole game.

1. Inspect the repository, operating environment, installed tools, and current project state.
2. Determine whether Roblox Studio, Rojo, Git, and any relevant testing tools are available. Do not claim a tool is installed unless you verify it.
3. Research current official Roblox documentation and Rojo documentation for the APIs and workflows relevant to:
   - DataStoreService and OrderedDataStore;
   - MemoryStoreService and MessagingService;
   - TeleportService and reserved servers;
   - RemoteEvents and RemoteFunctions;
   - network ownership and physics replication;
   - Luau typing and testing;
   - Rojo project configuration and synchronization.
4. Review the product scope and architecture. Identify contradictions, missing decisions, technical risks, and features that should be deferred.
5. Update the documentation where improvements are clearly justified.
6. Create ADRs for decisions that are important, non-obvious, and supported by evidence. Keep uncertain decisions marked Proposed.
7. Produce a prioritized implementation plan with dependencies, acceptance criteria, risks, and a smallest next vertical slice.

## Product constraints
SCUDERIA is a community-driven motorsport platform on Roblox:
- persistent teams independent of championships;
- official and community-created championships;
- event calendars and attendance confirmation;
- multiplayer races targeting up to 20 drivers, subject to validation;
- official results and standings;
- long-term team management, contracts, economy, vehicle development, and headquarters.

The initial MVP should prove the community-to-race loop. Do not implement the entire economy, contract market, headquarters progression, multiple vehicle categories, advanced weather, or complex race control yet.

## Engineering constraints
- Luau and Roblox-native services first.
- Modular monolith; no premature microservices.
- Server-authoritative business rules and official results.
- Treat all client input as untrusted.
- Do not assume DataStore supports relational queries or multi-key ACID transactions.
- MessagingService is not a source of truth.
- Do not assume client-owned vehicle physics is cheat-proof.
- Verify APIs and platform limits using current official sources.
- Do not invent APIs, limits, or performance numbers.
- Do not introduce external backend infrastructure without a concrete, documented reason.

## Important brand note
SCUDERIA is a common motorsport term and is used by existing organizations. Treat it as the current working title, not as a legally cleared or exclusive brand. Do not create branding that imitates an existing racing team or manufacturer.

## Do not do these things
- Do not implement gameplay during this first task.
- Do not generate a large amount of boilerplate without a clear purpose.
- Do not silently delete, rename, or overwrite existing work.
- Do not commit secrets, credentials, or production data.
- Do not claim tests or tools were run if they were not.

## Deliverables
Create or update:
- `README.md`;
- `AGENTS.md`;
- product and architecture documentation;
- ADRs for validated decisions;
- a phased implementation plan;
- a risk register;
- a concise `docs/operations/development-setup.md` describing the verified local workflow.

If the repository already contains useful files, preserve and integrate them instead of replacing them blindly.

## Final report
Summarize:
1. repository and environment findings;
2. tools actually verified;
3. documents created or changed;
4. architecture decisions and evidence;
5. top technical and product risks;
6. open questions requiring the owner's decision;
7. the smallest recommended next implementation task.

Be precise. Separate verified facts, recommendations, and assumptions.
