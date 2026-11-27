# Mod inventory

Archives in `mods/`, as of 2026-11-25. The Nexus ID comes from the file name. **Installed** = files copied into the game; see `installed/<name>.txt`.

None of the downloaded mods raises fps. Performance work happens through settings, engine ini lines, and our own mods (`src/`).

## Frameworks / libraries

| Mod | Ver | Nexus | Installed | Notes |
|---|---|---|---|---|
| Cyber Engine Tweaks (CET) | 1.38.1 | 107 | **yes** | Standalone (`version.dll` ASI loader + plugin). Needed for `perf_lab` / GameOptions |
| RED4ext | 1.31.1 | 2380 | **yes** | Native plugin loader (`bin\x64\winmm.dll` + `red4ext\`). DLLs byte-identical to the GitHub release. Needed for sandevistan native plugins |
| redscript | 0.5.32 | 1511 | no | Script compiler |
| ArchiveXL | 1.28.11 | 4198 | no | |
| TweakXL | 1.12.2 | 4197 | no | TweakDB edits; useful later for crowd/traffic (CPU-side) tweaks |
| Codeware | 1.21.4 | 7780 | no | |
| Input Loader | 0.2.6 | 4575 | no | |
| Mod Settings | 0.2.32 | 4885 | no | |
| Native Settings UI | 1.97 | 3518 | no | CET settings menu; handy for a perf_lab options UI |
| Audioware | 1.11.0 | 12001 | no | |

## Gameplay / UI / content

| Mod | Ver | Nexus | Perf notes (verified = archive inspected) |
|---|---|---|---|
| NCA (Night City Alive) Standard Density | 2.3.2 | 10395 | **Costs CPU**: more NPCs and traffic (AI, vehicle, and passenger tweaks). REDmod, so it needs the REDmod DLC. Verified |
| Blur Begone | 2.6.1 | 8105 | Cosmetic (removes blur). Needs RED4ext + redscript. Verified |
| Limited HUD | 2.23.2 | 2592 | UI only. Needs redscript + ArchiveXL. Verified |
| Immersive First Person | 2.2.0 | 2675 | Camera. Needs CET + RED4ext + redscript. Verified |
| Preem Scanner - Pure | 1.2.0p | 9215 | One `.archive`. Verified |
| Crouch vignette effect remover | 2.0 (2023-09) | 535 | One `.archive`. Old file; check it works on 2.5. Verified |
| Appearance Menu Mod (AMM) | 2.18.0 | 790 | Spawning lots of NPCs/props costs perf and VRAM |
| V's Edgerunners Mansion | 2.0 | 5437 | Custom location: extra assets and VRAM when there |
| Night City Interactions - Core | 4.1.1 | 5519 | |
| Edgerunners AMM Locations | 0.2 (2022-10) | 5519 | Same Nexus page as NCI. Old 2022 file, likely superseded. Check before installing |
| Cyberware-EX | 1.7.1 | 9429 | |
| CyberwareEx-OverrideMode | 1.0.0 (2023-10) | 9429 | Old optional file next to a current Cyberware-EX. May conflict. Check before installing |
| Unlock Me The Mods | 2.01 (2023-10) | 9349 | Old file; check it works on 2.5 |
| Equipment-EX | 1.3.2 | 6945 | |
| Virtual Atelier | 1.6.4 | 2987 | |
| Always First Equip | 2.2.2 | 2557 | |
| BetterLootMarkers | 1.4.1 | 3486 | |
| Cyber Vehicle Overhaul | 2.1 (2025-07) | 3016 | Handling only |
| Deceptious Quest Core | 3.3.3 | 7831 | |
| FreeFly | 2.4 (2025-07) | 780 | |
| Kiroshi Optics Night Vision | 2.1 | 8326 | |
| Let There Be Flight | 0.4.7 | 5208 | |
| Real Vendor Names | 2.1.1 | 4941 | |
| Simple Flashlight | 2.6 | 2913 | |
| Time Dilation Overhaul | 2.40 | 4931 | |
| 2077 More Gore | 3.0 (2024-08) | 3040 | `.rar`. Old file; check it works on 2.5 |

## Reviewed and rejected

| Mod | Why |
|---|---|
| General AIO Optimization(s) v1.01 (786, 2021) | One ini from game 1.1. Mostly harmful on this rig. Details in [findings.md](findings.md#general-aio-optimizations-v101-nexus-786-jan-2021-game-11-not-installed) |

## Downloaded for auditing only (not installed)

Audited line by line against the 2.5 option dump. See [audits/README.md](audits/README.md).

| Pack | Version | Nexus | Audit |
|---|---|---|---|
| CPU Optimization (Classic) | 3.0.1 | 23053 | [report](audits/cpu-optimization-classic-23053.md) |
| Engine Oil | 4.06.00 | 23394 | [report](audits/engine-oil-23394.md) |
| NVMe Power Tweaks and Stutter Aid | 1.04 | 26578 | [report](audits/nvme-power-tweaks-26578.md) |
| OAI Tweaks | 1.26 | 23257 | [report](audits/oai-tweaks-23257.md) |
| Low-VRAM and Potato PC Optimization Suite | 1.0.0 | 39602 | [report](audits/potato-optimization-suite-39602.md) |
| Stutter Fix and Streaming Optimizer | 1.0.0 | 39495 | [report](audits/stutter-fix-streaming-optimizer-39495.md) |

Not downloaded yet: General Performance Improvements (Nexus 7330).

## Our own mods (`src/`)

| Mod | Type | Installed | What it does |
|---|---|---|---|
| perf_lab 0.2 | CET Lua | **yes** | In-game tuning panel. See the list below the table |

| autobench 0.1 | CET Lua | **yes** | Inert unless `request.txt` exists. Lets `tools/autobench.ps1` run the built-in benchmark hands-free: main menu → Settings → `RunGraphicsBenchmark()` → results → `ExitGame()` |

perf_lab 0.2 features:
- **HUD:** fps, 1% low, worst frame and hitches over the last ~15 s.
- **Panel:** in the CET overlay, 11 hidden render toggles that apply live. Choices are saved to `state.txt` and reapplied at launch.
- **Measure 10 s:** logs the result plus the current toggles to `results.txt`.
- **Export:** writes changed toggles to `sandevistan.ini`.
- **Dump all options:** writes every engine option to the CET log. v0.1 did this at every startup; its output is `data/gameoptions-2.5.txt`.

## Our own mods, 2026-11-26 evening
- **sdv_savefix 0.3** (RED4ext, src/sdv_savefix): autosave stutter fixes A (Community gap-open by memmove) and B (parallel LZ4 of save chunks).
  - **Turned ON for real play**: `savefix.enable` = fixA=1, fixB=1, quiet=1.
  - New in 0.3: the runtime switch refuses to turn a fix on if a helper did not resolve at load, and quiet logging writes 2 lines per save.
  - Files: installed/sdv_savefix.txt.
- **sandevistan** (CET, src/sandevistan): an in-game page, Settings -> Sandevistan (through Native Settings UI), with live switches for each fix. The states are remembered in its settings.json. Every future fix gets a switch here. Files: installed/sandevistan.txt.
## Installed 2026-11-27 (gameplay, UI and content)

Installed with `tools/py/mod_install.py`: each archive listed and its scripts scanned first, extracted into a new temp folder, copied without overwriting anything, every file recorded in `installed/<mod>.txt` with the archive's SHA-256. No file conflicts. Afterwards every game script (204 `.reds` files from `r6\scripts` and the RED4ext plugins) was compiled offline with redscript-cli 0.5.32 against the game's own bundle: it builds, with warnings only.

| Installed | Notes |
|---|---|
| 2077 More Gore 3.0, Always First Equip, Appearance Menu Mod, BetterLootMarkers, Blur Begone, Crouch vignette remover, Cyber Vehicle Overhaul, Cyberware-EX + its Override Mode switch, Deceptious Quest Core, FreeFly, Immersive First Person, Kiroshi Optics Night Vision, Let There Be Flight, Limited HUD, Night City Interactions, Preem Scanner, Real Vendor Names, Simple Flashlight, Time Dilation Overhaul, Unlock Me The Mods, V's Edgerunners Mansion, Virtual Atelier | as downloaded |
| Skip Intros and Breaching 2.5.2 | FOMOD installed by hand: required files + all five recommended options |
| Edgerunners AMM Locations | 11 saved locations copied into AMM's `User\Locations` |
| AppearanceMenuMod, Immersive First Person | the scan flagged `loadstring`; every use was read: it only parses the mods' own saved data |
| Blur Begone, Immersive First Person, Let There Be Flight, Skip Intros | contain native RED4ext plugins (DLLs), which cannot be read; Blur Begone (2026-11-22) and Immersive First Person (2026-10-25) predate game 2.5 |

| Not installed | Why |
|---|---|
| Equipment-EX 1.3.2 | **removed again:** it does not compile against game 2.5 (`EquipmentEx.reds:3694`, "use of a temporary value is not allowed"). One failing script makes redscript drop every script mod at launch. Record kept as `installed/equipment-ex.removed.txt` |
| NCA Standard Density | more NPCs and traffic cost CPU, against the smoothness goal; REDmod, needs deployment |
| The optimisation packs (Engine Oil, OAI Tweaks, CPU Optimization Classic, NVMe Power Tweaks, Low-VRAM Suite, Stutter Fix, General AIO) | audited: mostly dead keys or harmful on this machine (see the audits) |
