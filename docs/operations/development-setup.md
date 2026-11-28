# Development Setup & Local Workflow

> Last verified: **2026-11-28** on Windows (`E:\roblox\games\scuderia`).

## 1. Verified local environment

| Tool | Status | Verified Path / Version |
| :--- | :--- | :--- |
| **Roblox Studio** | Installed | `C:\Program Files\Roblox\Versions\version-8d7a1009c17e4ff8\RobloxStudioBeta.exe` |
| **Git** | Installed | `C:\Program Files\Git\cmd\git.exe` (`git version 2.55.0.windows.1`) — **workspace is not yet a Git repo (`.git` missing)** |
| **Rojo** | Installed | `C:\Users\Administrador\.aftman\bin\rojo.exe` (`Rojo 7.7.1`, matches `aftman.toml`) |
| **Rokit** | Installed | `C:\Users\Administrador\.rokit\bin\rokit.exe` (`rokit 1.2.0`) |
| **Aftman** | Installed | `C:\Users\Administrador\.aftman\bin\aftman.exe` (`aftman 0.3.0`) |
| **Cargo / Node / Python** | Installed | `cargo 1.93.1`, `node v24.12.0`, `python 3.14.6` |
| **Selene** (Luau linter) | Not installed | Proposed addition via Rokit |
| **StyLua** (Luau formatter) | Not installed | Proposed addition via Rokit |
| **Lune** (headless Luau runtime for unit tests) | Not installed | Proposed addition via Rokit |
| **Luau LSP** (type-check CLI / IDE) | Not installed | Recommended for IDE autocomplete & CI type checking |
| **Wally / Pesde** | Not installed | Not required yet (avoid adding external packages prematurely) |

## 2. Repository state on disk
The workspace already includes an initial `rojo init` scaffold:
- `default.project.json` — maps `src/shared` → `ReplicatedStorage/Shared`, `src/server` → `ServerScriptService/Server`, `src/client` → `StarterPlayer/StarterPlayerScripts/Client` (still contains default `Baseplate` and `Lighting` entries to be cleaned up in Slice 0).
- `aftman.toml` — pins `rojo = "rojo-rbx/rojo@7.7.1"`.
- `sourcemap.json` — generated locally and listed in `.gitignore`.
- `src/` — placeholder `Hello world` scripts.

## 3. Recommended one-time setup (Slice 0 — after owner approval)

### A. Initialize Git
```powershell
git init
git add .
git commit -m "chore: initial SCUDERIA foundation docs and Rojo scaffold"
```

### B. Standardize toolchain on Rokit (ADR 0005)
Official Rojo documentation recommends **Rokit** (already installed at `1.2.0`) over legacy Aftman:
```powershell
rokit init
rokit add rojo-rbx/rojo@7.7.1
rokit add Kampfkarren/selene
rokit add JohnnyMorganz/StyLua
rokit add lune-org/lune
rokit install
```
*(Once verified working, remove legacy `aftman.toml` so there is a single toolchain manifest.)*

### C. Install / update the Rojo Studio plugin
```powershell
rojo plugin install
```
Then restart Roblox Studio if it was already open.

## 4. Daily development loop (Partially-Managed Rojo)

1. **Generate sourcemap** (whenever files/folders under `src/` change, for Luau LSP):
   ```powershell
   rojo sourcemap default.project.json -o sourcemap.json
   ```
2. **Start live sync server**:
   ```powershell
   rojo serve default.project.json
   ```
3. **Connect from Roblox Studio**:
   Open the Staging `.rbxl` (or Studio Team Create Staging place) and click **Plugins → Rojo → Connect**.
4. **Run static checks & headless unit tests** (once installed in Slice 0):
   ```powershell
   stylua --check src tests
   selene src tests
   lune run tests/run.luau
   ```
5. **Run Studio integration tests**:
   Use Roblox Studio **Test → Local Server** (2–4+ simulated clients) for remote validation, multiplayer vehicle replication, and race-flow checks. Note: `TeleportService` reserved-server teleports cannot be tested in local Play Solo and must be tested in the published **Staging Experience**.

## 5. Development vs. Production data separation
- **Never** point local experiments or automated tests at the Production Roblox Experience.
- Maintain two separate Roblox Experiences (distinct Universe IDs):
  - **`SCUDERIA [Staging]`** — private/team-only experience for live DataStore, MemoryStore, MessagingService, and TeleportService integration tests.
  - **`SCUDERIA [Production]`** — live release experience, updated only from tested Git tags/releases.
- In Studio local playtests where API services are enabled, keep a safety guard (e.g., DataStore scope prefix `"dev_"` when `RunService:IsStudio()` is true) so accidental Studio runs never pollute live Staging/Production keys.
