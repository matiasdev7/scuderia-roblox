# Slice 1A Benchmark Runbook (ADR 0004 Gate — Completed)

> **Status:** **Completed on 2026-11-28 via Roblox Studio MCP.** Candidate A (`ServerAuthority`) passed all latency and 20-car CPU gates and is locked in [ADR 0004](../adr/0004-vehicle-physics-and-race-integrity.md).

## Prerequisites (Roblox Studio MCP)
1. Open the `scuderia` place in Roblox Studio with the **Roblox Studio MCP** server connected (Rojo is no longer used).
2. Confirm `Workspace.AuthorityMode = Enum.AuthorityMode.Server` and `CANDIDATE = "ServerAuthority"` in `ReplicatedStorage.Shared.Vehicles.VehicleConfig`.
3. Verify Output prints `[SCUDERIA] Server bootstrap ready` and `[SCUDERIA] Client bootstrap ready`.

## Recorded Benchmark Results (2026-11-28)

| Scenario | Candidate A (`ServerAuthority`) | Notes |
| :--- | :--- | :--- |
| **1 car @ 0 ms** (0 in / 0 out) | `stepAvg=0.04–0.05ms`, `p95=0.05–0.06ms`, `max=0.06–0.22ms` | Measured ping `42.4 ms`, `116 km/h`, `455.9` studs, `maxSnap=0.71` studs (`0` snaps > 1 stud). Smooth steering & acceleration. |
| **1 car @ 100 ms RTT** (50 in / 50 out) | `stepAvg=0.04–0.05ms`, `p95=0.05–0.06ms`, `max=0.17ms` | Measured ping `130.7 ms`, `117 km/h`, `436.7` studs, `maxSnap=1.54` studs (1 frame > 1 stud on outer barrier tap). |
| **1 car @ 200 ms RTT** (100 in / 100 out) | `stepAvg=0.04–0.05ms`, `p95=0.05–0.06ms`, `max=0.22ms` | Measured ping `227.0 ms`, `117 km/h`, `438.0` studs, `maxSnap=0.86` studs (`0` snaps > 1 stud). Smooth prediction under high ping. |
| **10 cars** (`BOT_COUNT = 9`) | `stepAvg=0.20–0.24ms`, `p95=0.27–0.38ms`, `max=0.34–0.62ms` | Server Heartbeat locked at `16.66 ms` avg (`60 Hz`). |
| **20 cars** (`BOT_COUNT = 19`) | `stepAvg=0.38–0.40ms`, `p95=0.48–0.53ms`, `max=0.62–0.85ms` | **20/20 cars moving**, **0 flipped cars**, Server Heartbeat `16.66 ms` avg (`60 Hz`, < 3% of `16.6 ms` budget). |
| **Exploit / Integrity** | Engine authoritative (`AuthorityMode.Server`) | Server owns physics & transform; client speedhacks/teleports blocked by engine. |

## Re-running via Studio MCP
- Use `settings().Network` (`InboundNetworkMinDelayMs` / `OutboundNetworkMinDelayMs`) during playtests (`start_stop_play`) to shape RTT to 0 / 100 / 200 ms.
- Toggle `BOT_COUNT` (`0`, `9`, `19`) in `ReplicatedStorage.Shared.Vehicles.VehicleConfig` via `multi_edit` and read `[SCUDERIA][Spike1A]` via `get_console_output`.
