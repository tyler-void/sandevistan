# Findings

## Hardware: what limits fps

- **The GPU is power-limited, not thermal-limited.** It runs at ~99% load with NVIDIA's software power cap active for the whole benchmark.
  - In the stock PredatorSense mode it draws ~80–84 W.
  - In the higher-power mode it draws ~90 W (95 W peak), and core clock sits around 1525 MHz.
  - It never hit thermal throttling (77 °C max).
- **PredatorSense mode is worth +12% avg fps**, with the same game settings (run 1 → 2).
  - That mode also overclocks VRAM from 6820 to 7180 MHz.
  - The mode has switched back to default by itself at least once, so check it before each run.
- **VRAM:** 5.6–5.9 GB of 6 GB used during the benchmark with High textures.
  - The game sizes its texture memory to fit the VRAM it has, so this is partly by design.
  - It is still the limit to watch when adding frame generation or heavy mods. Textures → Medium is the fallback.
- **Display:** the ultrawide runs at 99 Hz over HDMI from the NVIDIA GPU. That is the fast path, so keep it.
  - The same monitor also has a DisplayPort link that goes through the Intel iGPU, which adds overhead.
  - G-Sync over this HDMI connection is unlikely.
- **Windows:** Memory Integrity (HVCI) is on, which costs a little in CPU-bound scenes. Resizable BAR is on.
- **No MSI Afterburner / RTSS.** They conflict with Valorant's Vanguard anti-cheat. Use PredatorSense for power and clocks.

### Reading PredatorSense state

PredatorSense is a Store app, and its service is `PSSvc` in `C:\Program Files\Acer\PredatorSense Service`. Its current state can be read (not set) from the registry:

| Key | Value | Seen |
|---|---|---|
| `HKLM\SOFTWARE\OEM\PredatorSense\Overclock` | `CurrentOperationMode` | 1 = stock, 5 = the mode used for run 2 |
| same | `CurrentGPUMode` | 0 = GPU OC Normal |
| `HKLM\SOFTWARE\OEM\PredatorSense\FanControl` | `CurrentFanMode` | 0 = Auto, 1 = used with mode 5 |
| `HKLM\SOFTWARE\OEM\PredatorSense` | `Turbo_Button_status` | 0 = off |

Change modes in the app, not by writing these keys. The service controls the hardware, and the registry just reflects its state.

**The registry isn't a reliable record of what mode a run used.** Right after runs 2 and 4 it read 1 / 0 (stock), but the GPU log shows the higher-power mode was on during both. To identify the mode, use the GPU log:
- VRAM clock **7180 MHz** and ~90 W = higher-power mode.
- VRAM clock **6820 MHz** and ~80 W = stock.

## How the game's config works

- **User settings:** `%LOCALAPPDATA%\CD Projekt Red\Cyberpunk 2077\UserSettings.json`
  - The game rewrites this file on exit, so edit it only while the game is closed.
  - Each option stores both `"value"` and `"index"` (the value's position in that option's list of allowed values). Update both.
- **Allowed values per option** are listed in `<game>\r6\config\settings\platform\pc\options.json`. Some options have no Medium:
  - `GlobaIlluminationRange` (CDPR's spelling): High / Ultra only.
  - `ColorPrecision`: Medium / High only.
  - `VolumetricCloudsQuality`: Off / Medium / High / Ultra.
- **Benchmark output:** `Documents\CD Projekt Red\Cyberpunk 2077\benchmarkResults\benchmark_<date>_<time>\`
  - `summary.json` holds the hardware, upscaler/frame-gen/RT state and avg/min/max fps. It does **not** include the advanced graphics settings, so record those yourself.
  - `frames.csv` has one row per frame: frame time in ms, plus per-frame-gen columns. The header names 7 columns but rows carry 6 values.
  - The run folder is created when the run starts. `summary.json` appears when it ends.
- **Engine ini layering:** `<game>\engine\config\base\*.ini` is overridden by `<game>\engine\config\platform\pc\*.ini`.
  - Vanilla example: `base\rendering.ini` sets `[LevelOfDetail] DecalsHideDistance = 30`, and `platform\pc\rendering.ini` overrides it to `40.0`.
  - An extra `.ini` dropped into `platform\pc\` is how ini mods work. The section is the path and the key is the last part: `[Developer/FeatureToggles]` + `DistantFog = false`.
  - A key that isn't in the dump does nothing. Check every key against `data/gameoptions-2.5.txt` before trusting it.
- **CET (Cyber Engine Tweaks) `GameOptions`** reads and changes the same engine options at runtime. Use it to find and A/B options without restarting, then put the winners in an ini.

## Goals: look good, feel good, stock power (decided 2026-11-25)

- **No Turbo for normal play.** Turbo forces fans to max ("Fan control has been disabled in Quiet & Turbo mode") and was used only for runs 2 and 4. Tune everything for stock power (~80 W). Run 3 (54.1 fps) is the reference.
- **Image quality matters as much as fps.** After the first settings pass, the user still saw:
  - pixelated tree leaves
  - pixelated shadows
  - pixelated smoke

  Cause and fix for each:
  - **Shadows:** I had lowered Cascaded Shadows Resolution and Local Shadow Quality to Medium. Both are back to High.
  - **Smoke and fog:** I had lowered Volumetric Fog Resolution to Medium. It's back to High.
  - **Film grain:** it adds per-pixel noise that reads as pixel crawl on foliage and smoke. Now off.
  - **Leaves:** foliage is alpha-tested with dithering, and DLSS Quality reconstructs it from 2293x960. Only a higher internal resolution really fixes it. Open.
- The engine has **no hidden option** for shadow-map resolution, low-res particles or foliage dithering. These are menu-level only.

## Display and feel

- Over HDMI the monitor offers only **3440x1440 @ 100 / 60 / 50 Hz**.
  - NVIDIA does VRR (G-SYNC Compatible) over HDMI only with HDMI 2.1 VRR. This monitor's HDMI 2.0 FreeSync doesn't qualify.
  - So 50–65 fps on a fixed 100 Hz means tearing with V-Sync off, or uneven pacing with V-Sync on.
- **Fix A, no hardware change:** in-game Frame Generation (FSR) + V-Sync On. That's ~50 rendered fps shown as a steady 100. It costs some latency, which Reflex offsets.
- **Fix B, better if it works:** DisplayPort. It allows 165 Hz + VRR.
  - The monitor's DP input is already cabled, but it hangs off the Intel iGPU side (USB-C/TB).
  - PredatorSense reports `discrete_gpu_support=1`, so a discrete-GPU (MUX) mode exists. Whether it routes the USB-C DP to the NVIDIA GPU is untested.
  - Check: NVIDIA Control Panel → "Set up G-SYNC" appears.

## Engine digging (2026-11-25, offline)

**Graphics quality presets are not data.**
- A WolvenKit CLI search of all 32 archives (61 GB) found no render or quality preset tables and no engine config ini.
- So what each menu level actually sets (shadow-map resolution, fog grid, SSR samples) is presumably compiled into the exe.
- That makes "Medium+" profiles a native (RED4ext) job, unless the hidden settings below work.

**Crowd and population budgets are data**, in `base\gameplay\community\`. Extracted with WolvenKit CLI and converted CR2W → JSON. They are C2dArray tables, so they can be modded as an archive without native code. The exe references `population_settings.csv` and the profile names directly (`ConsoleNextGenPerf`, `SettingNameEmporiumHandheld`, …).

`crowd_settings.csv`: one row per profile. PC uses the menu's CrowdDensity value (Low/Medium/High). Consoles use hard-coded platform rows.

| SettingName | VehDensity | VehDensity mounted | PedDensity | PedDensity mounted | PedMaxStubs | PedSpawnRange | VehSpawnRange | VehMaxStubs |
|---|---|---|---|---|---|---|---|---|
| Low | 0.1 | 0.05 | 0.01 | 0.005 | 100 | 65 | 165 | 80 |
| Medium | 0.10 | 0.06 | 0.015 | 0.01 | 225 | 85 | 185 | 90 |
| High | 0.17 | 0.1 | 0.035 | 0.02 | 450 | 85 | 200 | 200 |
| Psycho (no PC menu entry) | 0.5 | 0.4 | 0.050 | 0.04 | 500 | 90 | 220 | 250 |
| ConsoleNextGenPerf (PS5/XSX perf) | 0.13 | 0.065 | 0.022 | 0.005 | 300 | 85 | 165 | 100 |
| ConsoleNextGenQualityEP1_SteamDeck | 0.08 | 0.04 | 0.01 | 0.005 | 100 | 65 | 165 | 80 |
| EmporiumHandheld (likely Switch 2) | 0.125 | 0.0585 | 0.008 | 0.003 | **30** | 65 | 145 | **40** |
| EmporiumDocked | 0.125 | 0.0585 | 0.008 | 0.003 | 30 | 75 | 160 | 40 |

`population_settings.csv` (MaxAttached / MaxUnattached / LowQualityMaxAttached / MaxLoadedCrowdAppearancesThreshold):
- Low 100/20/100
- Medium 175/30/125
- High 400/50/300
- Psycho 500/80/500
- PS5/XSX 250/32/(250|100)
- SteamDeck 100/20/100/**30**
- EmporiumHandheld 100/20/100/30

`crowd_presets.csv` holds per-district density presets: Badlands 0.01, Pinch 0.05, Dogtown 0.08, Low 0.1, Medium 0.20, High 0.5, Psycho 0.8, Max 1.0, plus mounted (driving) variants. Its own comments say the Min* columns are multipliers tied to `crowd_settings.csv`.

Mod ideas (CPU vertical, data-only):
1. **"Console / handheld crowd budget on PC":** replace the Low row with CDPR's own SteamDeck or EmporiumHandheld values. These budgets were tuned by CDPR for weak CPUs.
2. **A new "Handheld" CrowdDensity menu value:** add a row plus an options.json value, if the engine matches rows by name (to be verified live).

Measure with a crowd gameplay route: the built-in benchmark hides CPU cost. Psycho crowds already exist as a mod (Nexus 7159).

**Hidden in-game settings variables.**
- The exe's in-game config var name table has 37 names, right before `E:\R6.Release\dev\src\common\redConfig\include\inGameConfigVar.hpp`.
- Four of them are defined in no `options.json` (pc, steamdeck, winGDK; 338 options total):
  - `FSR`: probably the old FSR 1.0 option.
  - **`LocalShadowsMapUpdatesPerFrame`**
  - **`LocalShadowsResolution`**
  - **`StaticResolutionScaling`**
- Each name occurs exactly once in the exe, so the engine probably binds these by table index, not by string compare elsewhere. That fits "defined in options.json, it gets read; undefined, an internal default applies". Unproven.
- Related strings show the engine throttles local shadow-map refreshes and that some content can lift the throttle:
  - `IncreaseLocalShadowmapUpdates` / "Increase Local Shadowmap Updates"
  - `CRenderNode_RenderLocalShadowMaps`
- Related engine option: `Rendering/HiResEntityCustomShadowmapSize = -1`.
- Live experiment (needs the game, and no Valorant running):
  1. Back up `r6\config\settings\platform\pc\options.json`.
  2. Define the three vars in `/graphics/advanced`. Try int first (e.g. LocalShadowsMapUpdatesPerFrame 1..8, LocalShadowsResolution 256..2048), then string_list.
  3. Check via CET `Game.GetSettingsSystem():GetVar("/graphics/advanced", name)` that they register.
  4. A/B with autobench plus screenshots in a lamp-heavy scene.
- If the probe is inconclusive, Ghidra on the name table's xrefs gives the real types and defaults.

**Live probe results (2026-11-25, `tools/probe-settings.ps1`):**
- **Vanilla:** `/graphics/advanced` registers 17 vars, the visible menu settings. The three hidden vars are not registered.
  - Querying an unregistered var via `GetVar` crashes the game with an engine assert: `Could not find in-game config var 'LocalShadowsMapUpdatesPerFrame' in group '/graphics/advanced'` (`redConfig\src\inGameConfigGroup.cpp(76)`).
  - Vanilla never hits this assert, so **the game itself does not query them on PC**. They are dormant.
  - Safe probing: list the group with `ss:GetGroup(path):GetVars(true)` (or `HasVar`) before calling `GetVar`.
- **With definitions injected** into `options.json`, the group has 20 vars. All three register as `Int` with the injected value, range and step. The game starts and exits normally.
- **Hazard:** on exit the game writes every registered var into `UserSettings.json`. If the definitions are later removed, those entries could trip the same assert at startup.
  - Experiments must restore both `options.json` and `UserSettings.json`. `autobench.ps1 -Inject` does this automatically.
  - One leftover from the first probe was removed by hand; a backup is in `backups/`.
- **Open:** whether the renderer reads them. That is the A/B batch "hidden": defined-neutral, StaticResolutionScaling 50, local shadows 64/4096 and 1/128, with screenshots.

## Frame generation on an RTX 3060 (researched 2026-11-25)

- **DLSS Frame Generation and DLSS Multi Frame Generation are not available on RTX 30.**
  - The **"MFG Unlock"** mods (dashdogy's DLSS MFG mod, and a CET-based 2x–6x variant) intercept the DLSS FG DLL to raise the number of generated frames. They need DLSS FG to work in the first place, which means **RTX 40 only**.
  - There is an experimental "DLSSG SM86" project claiming DLSS FG/MFG on RTX 30. It's unofficial, its stability is unverified, and it's not worth the risk here.
- **What the game ships in 2.5** (`bin\x64`):

  | DLL | Version |
  |---|---|
  | `amd_fidelityfx_framegeneration_dx12.dll` | 4.0.1 |
  | `amd_fidelityfx_upscaler_dx12.dll` | 4.1.1 |
  | `amd_fidelityfx_loader_dx12.dll` | 2.3.0 |
  | `libxess.dll` | 2.0.1 |
  | `libxess_fg.dll` | 1.1.0 |
  | DLSS (`nvngx_*`) | 310.9.1 |

  - The old-rig trick of dropping in the **FSR 3.1 SDK** would now be a *downgrade*. The game already ships a newer FidelityFX runtime.
  - The FrameGeneration menu option carries an `UpscalerIncompatibilityWarning`, so some upscaler + FG combinations are blocked or warned about in-game.
- **Multi-frame (x3/x4) routes on RTX 30**, all third-party:
  - **OptiScaler**: injects FSR or XeSS frame generation. Nexus has presets advertising FG x2 and MFG x4 for RTX 20/30.
  - **Lossless Scaling**: paid, works on any GPU, adds latency.
- **Does MFG make sense on this display?** Over HDMI the monitor is a fixed 100 Hz.
  - 2x from ~50 fps already fills it, so x3/x4 would just be discarded or tear.
  - MFG only becomes interesting with the DisplayPort 165 Hz + VRR route.
  - Order: get native 2x working first, then the display path, and only then MFG.
- The "artifact removal" mod used on the old rig was for HUD ghosting under modded FG. Re-check only if native FG shows HUD or UI ghosting.

Sources:
- [Tom's Hardware: DLSS MFG on RTX 40 mod](https://www.tomshardware.com/pc-components/gpus/we-tested-dlss-multi-frame-generation-on-rtx-40-series-gpus-new-mod-brings-rtx-50-series-exclusive-feature-to-older-cards-and-it-really-works)
- [TweakTown: DLSS MFG works on RTX 40 with new mod](https://www.tweaktown.com/news/113411/dlss-multi-frame-generation-works-on-rtx-40-series-gpus-with-new-mod-for-cyberpunk-2077/index.html)
- [OC3D: DLSS FG on RTX 30 (DLSSG SM86)](https://overclock3d.net/news/gpu-displays/modders-unlock-dlss-frame-generation-on-rtx-30-series-gpus/)
- [Nexus: OptiScaler FG/MFG preset](https://www.nexusmods.com/samson/mods/9?tab=description)
- [GameGPU: OptiScaler adds XeSS MFG for AMD/NVIDIA](https://en.gamegpu.com/news/igry/optiscaler-dobavil-intel-xess-multi-frame-generation-dlya-amd-radeon-i-nvidia-geforce)

## Settings applied (2026-11-25)

High → Medium:
- Screen Space Reflections, Volumetric Fog, Volumetric Clouds
- Cascaded Shadows Resolution, Local Shadow Quality
- Ambient Occlusion, Color Precision, Subsurface Scattering, Mirror Quality

Kept:
- Textures High, LOD High, Anisotropy 16, Contact Shadows, Facial Tangent Updates, Crowd Medium.
- GI Range stays High, which is its lowest option.

Still DLSS Quality. Balanced is the next single-change test.

Backup of the pre-change file: `backups/UserSettings.20261125-211254.json`.

### Second pass, 2026-11-25 21:36: fix visible pixelation at stock power

Applied with `tools/set-settings.ps1`. Not benchmarked; the user judges by playing.

| Setting | Was | Now | Why |
|---|---|---|---|
| Cascaded Shadows Resolution | Medium | **High** | Pixelated sun shadows |
| Local Shadow Quality | Medium | **High** | Pixelated lamp/NPC shadows |
| Volumetric Fog Resolution | Medium | **High** | Blocky smoke, fog and light shafts |
| Cascaded Shadows Range | High | **Medium** (game default) | Pays for the above. Same shadow map over a shorter distance gives denser near shadows; far shadows end sooner |
| Distant Shadows Resolution | High | **Low** (game default) | Pays for the above, for far-away shadows only |
| Film Grain | on | **off** | Noise that reads as pixel crawl |
| Motion Blur | High | **Low** (game default) | High smears at 50–60 fps |
| Reflex | Disabled | **Enabled** | Had been switched off. Cuts input lag when the GPU is maxed |

Backup: `backups/UserSettings.20261125-213623.json`. Expected around 50 fps at stock power; this is an estimate, not measured.

Left for the in-game menu: **Frame Generation** and **V-Sync**. Their allowed values are filled in at runtime and aren't stored in the file.

## Reviewed tweaks

### General AIO Optimization(s) v1.01 (Nexus 786, Jan 2021, game 1.1): NOT installed

One file, `engine/config/platform/pc/generalOptimization.ini`. The full per-line audit is in [audits/general-aio-optimization-786.md](audits/general-aio-optimization-786.md), generated by `tools/audit-ini.ps1`.

Audit result: 36 lines, of which
- 1 DEAD (not in 2.5)
- 6 NO-OP (same as the default)
- 29 CHANGED

The tool caught lines the hand review below missed, for example `TimeLimitAttachingPerFrame` 0.5 → 999 and `TimeLimitSectorUnloadPerFrame` 1 → 999.

| Key | 2.5 default → AIO | Verdict |
|---|---|---|
| `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 → 1 | Halves streaming threads: slower loading, more pop-in |
| `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | 1 → 1 | No change |
| `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | 2 → 5 | Holds back more threads from loading. Unclear |
| `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1 MiB → 10 MiB | Unclear |
| `Streaming/TimeLimitStreamedPerFrame` | 6 ms → 999 | **Removes the per-frame streaming time limit**, which invites stutter |
| `Streaming/TimeLimitSectorLoadPerFrame` | 2 ms → 999 | Same |
| `Streaming/MaxNodesPerFrame` | 300 → 99999 | Same idea: no per-frame cap |
| `Streaming/MaxStreamingDistance` | 23170 → 4000 | *Lowers* the far streaming distance. Possible saving, possible far pop-in. Untested |
| `Streaming/RadiusNearSecondaryRefPointAddend` | 200 → 1000 | Loads more around a second reference point, so more memory |
| `Streaming/Culling/NonAirVehicle/MaxStreamingRadius` | 64 → 200 | Loads more around vehicles, so more memory |
| `Editor/Streaming/ForceAutoHideDistanceMax` | 16384 → 10000 | `Editor/` key, probably editor-only |
| `Crowd/UseFrustum` | true → false | Appears to disable view-based crowd culling, so probably more CPU work |
| `CrowdMovement/SingleThread` | **doesn't exist in 2.5** | Ignored |
| `Developer/FeatureToggles/DistantFog`, `DistantVolFog`, `DistantGI` | true → false | **Real GPU savings that change the look.** Test one at a time |
| `Rendering/UseExperimentalVolFog` | true → false | Worth testing alone |
| `SaveConfig/CheckpointSavePeriod` | 60 → 600 | Fewer checkpoint autosaves. Not about fps |
| `Rendering/AsyncCompute/HairClears` | false → true | Tiny, if anything |
| `Rendering/MeshLoading/AutoRefreshTime`, `LoadingDelay` | 0.1 → 2, 0 → 1 | Delays mesh loading. Unclear, possible pop-in |
| `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 → 16 | Unclear |
| Hair `Editor/*`, `Editor/VolumetricFog/Exponent`, `FilmGrain` | – | Cosmetic, editor-only, or a menu duplicate |

## Engine options dump (2.5)

`data/gameoptions-2.5.txt` lists every engine option with its default: 1537 options in 251 categories. It was captured by `perf_lab` (`GameOptions.Dump()` at CET init).
- The dump lands in `<game>\bin\x64\plugins\cyber_engine_tweaks\cyber_engine_tweaks.log`, **not** in `scripting.log` or the mod's own log.
- Use it to check every ini key before testing it. A key that isn't in the dump does nothing.

Biggest categories:
- Editor 359, Rendering 177, RayTracing 155, Streaming 70, CrowdMovement 60, Developer 49
- Traffic 32, Vehicle 31, AI 21, DLSS 20, DRS 17, Occlusion 16, FSR3 15, Crowd 14

`Developer/FeatureToggles` (44 on/off switches) is the most direct set of GPU knobs. Many duplicate menu options (MotionBlur, FilmGrain, DepthOfField, Vignette, ChromaticAberration, SSAO, ScreenSpaceReflection…). The ones with no menu equivalent are the interesting ones.

## Candidate engine knobs to test

Test each one alone, with PredatorSense in a fixed mode. All of these exist in 2.5 (checked against the dump); defaults are in brackets.

Menu:
- [ ] DLSS Quality → Balanced

`Developer/FeatureToggles`, all with no menu equivalent:
- [ ] `DistantFog` (true) → false
- [ ] `DistantVolFog` (true) → false
- [ ] `DistantGI` (true) → false
- [ ] `DistantShadows` (true) → false
- [ ] `ScreenSpacePlanarReflection` (true) → false
- [ ] `ScreenSpaceHeatHaze` (true) → false
- [ ] `Distortion` (true) → false
- [ ] `CharacterSubsurfaceStochastic` (true) → false

Other engine options:
- [ ] `Rendering/UseExperimentalVolFog` (true) → false
- [ ] `Streaming/MaxStreamingDistance` (23170) → lower. Watch for far pop-in

Later: browse `DRS/*` (dynamic resolution), `Occlusion/*`, `Crowd*` and `Traffic/*`. The last two are CPU-side and matter more for weak CPUs like the old Xeon.

## Multi-location cost map and stall episodes (2026-11-26, sweep-20261126-022814)

Run: 9 locations reached by hop travel (start, Japantown Jig-Jig Street, Arasaka plaza, Memorial Park interior, Lizzie's bar, Kabuki market, Eden Plaza, Badlands Sunset Motel, start again), 8 render-pass toggles plus 2 placebos, 2 passes each. Proof shots of every spot: `data/sweeps/sweep-20261126-022814/proof-locations.jpg`. No loading screen was measured; the loading detector self-check passed. Placebo noise SD: 0.121 ms. Report: `data/sweeps/sweep-20261126-022814/report.md`.

**Cost of each pass (median frame-time saved by switching it off, across the 9 locations):**

| Pass | median ms | range | REAL at | FLIP (median) |
|---|---:|---|---:|---:|
| VolumetricFog | 2.01 | 1.42-2.31 | 9/9 | 0.150 |
| ScreenSpaceReflection | 1.44 | 0.87-1.68 | 9/9 | 0.163 |
| GlobalIllumination | 0.76 | 0.30-0.99 | 8/9 | 0.230 |
| SSAO | 0.63 | 0.45-0.84 | 9/9 | 0.149 |
| LocalShadows | 0.40 | -0.06-1.08 | 4/9 | 0.110 |
| CascadeShadows | 0.16 | -0.07-0.72 | 4/9 | 0.112 |
| VolumetricClouds | 0.15 | 0.06-0.28 | 0/9 | 0.099 |
| DistantShadows | 0.15 | -0.48-0.39 | 1/9 | 0.390 |

- Baseline frame time across the city: 43-56 fps (median p50 20.3 ms), GPU at 98-99 % and power-capped at ~80 W everywhere. The four full-screen passes (fog, SSR, GI, SSAO) together cost ~4.8 ms, about a quarter of the frame, at every location.
- The costs are **stable across districts**: VolumetricFog and SSR change by less than 1 ms between the Badlands and Japantown. These are full-screen passes whose cost follows resolution, not scene content. So the lever is the resolution or quality of these passes, not per-district switching.
- **SSR costs 1.13 ms in the Badlands but is invisible there**: FLIP 0.071 against a 0.087 placebo, on dry ground in daylight. It is the clearest case of wasted work: a fixed-cost pass that still runs where nothing reflective is on screen. LocalShadows behaves the same way in the Badlands (1.08 ms, FLIP 0.078).
- DistantShadows and VolumetricClouds cost ~0.15 ms. The earlier "3.5 ms DistantShadows/LocalShadows" result was a stall artefact (next point).

**Stall episodes: re-enabling CascadeShadows sets off a ~10 s stall.**
- 10 blocks in this run had more than 5 frames over 50 ms. **9 of the 10 came right after `CascadeShadows` was switched back on**; the 10th was the cascades-off block itself. No other toggle did this when restored.
- In the worst cases (Kabuki, Eden, start) the stall ran at ~95-108 ms per frame (~10 fps) for about 10 s.
- **GPU signature during the stall:** utilisation 100 %, but the core clock rises from ~1340 MHz to its 1935 MHz maximum boost while board power falls from ~80 W to ~70 W. The GPU is busy with work that does little per clock: serial or latency-bound, not normal rendering.
- In both long cases the stall ended when the next toggle was applied: Kabuki 03:22:02.4 against a block end at 03:22:02.5, Eden 03:37:02.7 against 03:37:03.3. The shorter ones (8-16 hitches) ended by themselves.
- **Hypothesis (not proven):** re-enabling cascades rebuilds the shadow cache, and something in that rebuild can get stuck until the next render-state change. Testing it needs a hold experiment: cascades off, then on, then 30 s without any other change, repeated.
- **Consequence for the method:** `sweep-report.ps1` now excludes any pair whose blocks have more than 5 frames over 50 ms (`-StormH50`), and lists every stall block with the change just before it.
- The GPU signature (clock up, power down, utilisation pinned) is a cheap detector for this kind of stall in any GPU log.

**Hitches when standing still are rare and not tied to VRAM.**
- Excluding the 10 stall blocks, 19 frames over 50 ms remain across ~48 min of measurement at 9 locations.
- 74 % of those were at >= 95 % of the VRAM budget, against 67 % of all samples: no meaningful link.
- So hitching in play has to come from movement and streaming. The traversal runs (A3, A5) test that next.
- **VRAM:** the game went **over** its DXGI budget in this run: peak 5,546 MB against a 4,803-5,226 MB budget, at Kabuki (5,113 MB) and Eden (5,166 MB). Non-local usage was 636-766 MB.
- Switching GI off frees 400-500 MB of VRAM at most locations (e.g. Japantown 5,103 to 4,628 MB), confirming the earlier lead. Its cost is 0.76 ms and FLIP 0.23, the most visible of the four.
## Streaming hitches are fixed world events, not VRAM (A5, 2026-11-26)

Runs: sweep-20261126-042508 (Texture High) and sweep-20261126-050527 (Texture Medium, set before launch and restored afterwards). Each is the same 26.9 km circuit, 5 districts twice, with every hop measured at 20 m/s. Report: `data/sweeps/a5-texture-high-vs-medium.md`; hitch points: `data/sweeps/hitch-points-20261126.csv` (tools/hitch-points.ps1).

- **The engine streams the city at driving speed with very few hitches:** 13 frames over 50 ms in 22 minutes at High (0.48 per km, 1.6 s in total). The GPU held 97-98 % at 80 W and ~1,350 MHz during the hops, i.e. GPU-bound throughout.
- **Texture Medium freed ~1 GB of VRAM but did not change the hitches:**
  - Game usage at hop ends was 3.7-4.3 GB against 4.6-5.3 GB at High.
  - Hitches: 11 against 13. Fewer on 2 of 9 hops, equal on 7 (sign test p = 0.5).
  - The same hitches happened at the same places with the same size.
- **Steady frame time:** Medium was 0.1-0.7 ms faster at all 6 static spots (unpaired, separate launches, so indicative only). p99 was the same.
- **Verdict:** on this card, at these spots, Texture High costs no smoothness. **Keep High.** VRAM pressure is not the cause of the hitches.
- **The hitches are deterministic world events:**
  - Placed in world coordinates from the hop timing, they cluster within ~5 m across runs and settings.
  - Two points near the Dogtown boundary, (-1641, -2075) on the way in and (-956, -2130) on the way out, hit 60-76 ms on all 4 passes.
  - Seven more points hit 133-189 ms at both settings, but only on one of the two loops. **Corrected the same night:** these are timed autosaves, not world points (next section). They lined up because both runs follow the same timeline.
- **Next:** find what runs at the two Dogtown-boundary points (60-76 ms). Candidates: streaming-sector activation, district or area trigger events, scripts fired by entering an area.

**Measurement caveat:** a hop is a straight line at ground level (plus 2 m lift) that passes through buildings, so the camera is sometimes inside geometry. Hop p50 (~17.6 ms) is lower than standing p50 (~20 ms) for that reason. Hitch positions and counts are comparable between runs; absolute frame times during hops are not the same as driving.
## Script profiler (C2): scripts are not on the frame's critical path (2026-11-26)

Run: sweep-20261126-054556. sdv_prof was enabled at the save spot, Japantown and the Kabuki market. 75 in-game dumps of 5 s each are in `data/sweeps/sweep-20261126-054556/prof/`, aggregated in `prof-aggregate.csv`.

- **The method works on the live game.** The opcode-table swap of InvokeStatic and InvokeVirtual ran a full session without trouble. Callee decoding was validated **2000/2000** (attribution ON), so every static name below is a resolved RTTI function, never a guess. A few virtual call sites remain unnamed ("?", 295 calls/s).
- **Overhead:** p50 at the same 3 spots was 18.03 / 21.53 / 20.47 ms with the profiler, against 18.19 / 21.46 / 20.71 ms without it (run 042508). That is no measurable difference.
- **Script cost is small next to the frame.** Times are inclusive, so nested calls count more than once and the column sums overstate the total.
  - The per-frame player state-machine entry points (UpdateHints, UpdateGyroAimingContexts, IsNewPerkBought/FindNewPerk, CanPlayerSwim) cost ~0.03-0.06 ms each per frame.
  - The largest items are the short-circuit `&&` and `||` operators (28.9 and 13.4 ms per second, i.e. ~0.56 and ~0.26 ms per frame at 52 fps). They are inclusive of the conditions they evaluate.
  - The frame is GPU-bound (98 % utilisation). Script work runs on CPU threads alongside the GPU, so removing it would not raise fps in these scenes.
- **Per-frame pollers found** (candidates if a CPU-bound case ever shows up):
  - `CanUseBlackwall` / `BlackwallForceEnabled` / `IsBlackwallForceEquippedOnPlayer`: 2.3 calls per frame each, with `EquipmentSystem::GetData` and `GetActiveItem` behind them.
  - `IsNewPerkBought` / `FindNewPerk`: a perk lookup every frame.
  - `PreventionSystem::GetAgentRegistry` and `IsPrevention`: 17 calls per frame each.
- **Verdict for the goal:** a script-optimisation mod would not buy fps on this machine in these scenes. Script work is worth revisiting only for CPU-bound moments (large crowds, combat) and for the fixed-point world hitches (A5), where a one-off script burst could be the cause. That needs a dump interval shorter than 5 s, or a per-frame maximum.
**Follow-up, hold test (sweep-20261126-055411, Kabuki, 30 s blocks, 3 passes):** the stall **did not reproduce** in isolation. CascadeShadows was switched off and back on 3 times, each followed by 30 s with no other change. There was no stall episode; the worst was a single 169 ms frame and p99 of 29-33 ms. The cascades-off block of pass 3 had 11 frames over 50 ms, all under 91 ms. So the ~10 s stall needs context that the isolated test lacks: the shadow toggles before it in the full plan (Local/Distant shadows) or a longer session. Per rule 3 this is not chased further. It is a toggle artefact that matters for measurement, which the storm guard already handles, and not for gameplay.
## Menu VRAM creep (B2, 2026-11-26): no creep over 12 hub open/close cycles (partial validation)

Run: sweep-20261126-060435, at the save spot. 12 cycles of world map then inventory, each opened for 6 s through `StartHubMenuEvent` and closed through `ForceCloseHubMenuEvent`. Data: `creep.txt`; proof: `proof-menus.jpg`.

- **Did the menus open?** Yes, the hub opened both times with the correct tab active. But the screenshots show the inventory contents and the 3D map **not yet drawn**: an empty map area and blurred world. So this tests opening and closing the hub, and probably not the map's full 3D streaming. Holding each menu open for 15-20 s would test that.
- **Result:**
  - Game VRAM after each cycle stayed between 4,695 and 4,791 MB with no trend; cycle 0 was 4,711 MB and cycle 12 was 4,721 MB.
  - Non-local usage went from 708 to 726 MB (+18 MB in 12 cycles).
  - The peak during the cycles rose once, from 4,939 to 5,038 MB, and then stayed flat.
  - Frame time back in the world was 18.4-19.5 ms mean with no trend worth calling one.
- **Verdict:** no VRAM creep from hub menus at this depth. B3, the allocator-attribution hook, is not needed: neither travel (B1, fill to budget) nor menus (B2) showed growth.

**Side effect to know about:** the save list grew from AutoSave-0..4 to AutoSave-0..19 during tonight's runs. The game autosaves during the hops and location visits. Nothing was deleted. The user's manual saves were never written to: the harness only loads ManualSave-3 and never saves.
## The biggest hitch found tonight: autosave, ~180 ms every 5 minutes (2026-11-26)

- **Evidence:** every frame of 130-190 ms in tonight's runs falls **within 0.1 s of an autosave write** (save-folder timestamps).
  - That is 16 of 18 hop and static hitches in that range; the other 2 have exact counterparts in the second run that do match. Their slots were overwritten later, because the game keeps 20 rotating autosave slots.
  - Source: the hitch unix-ms stamps in `hitches.txt` of sweep-20261126-042508 and -050527 (the A5 runs), against `AutoSave-*` LastWriteTime.
- **Cadence:** the engine option dump has `SaveConfig/AutoSavePeriod = 300`, which matches the observed 5-minute rhythm. Related options:
  - `AutoSaveEnabled = true`
  - `AutoSavePeriodOnLock = 30`
  - `CheckpointSavePeriod = 60`
  - `AutoSaveDistanceThreshold = 0.2`
  - `Developer/SaveSlotsConfig/NumAutoSaveSlots = 20`
- **Size:** each autosave writes a 5.2 MB `sav.dat` (level-60 save) plus a ~230 KB `screenshot.png`, and the frame stalls ~170-190 ms while it does. The stall did not change with Texture High vs Medium.
- **What this means:**
  - In normal play, the worst regular hitch on this machine is the autosave, not streaming or VRAM.
  - Streaming at 20 m/s produced only 60-80 ms hitches, at two fixed points near the Dogtown boundary.
- **Options, NOT applied (the user decides; each is a trade-off):**
  1. Raise `SaveConfig/AutoSavePeriod`, e.g. 900 s, through an engine ini. That means fewer stalls but up to 15 min of progress at risk after a crash. It must first be verified that the engine reads it, with a timed run.
  2. Engine work: find what stalls the main thread during a save. Candidates are serialising game state, compression and the screenshot capture. The script profiler with a 1 s window around a save, plus the save timestamps, is the measurement. Making that work asynchronous, or skipping the screenshot, would fix the hitch for everyone rather than trading it off.
- **Correction:** the A5 section above first read the 133-189 ms points as "one-time work on first entry to an area". That was wrong; they are autosaves.

## Autosave stall, first look inside (sweep-20261126-101249)

Setup: V standing at the ManualSave-3 spot, 11 cycles of 20 s. Cycle 0 was a control with no request. Odd cycles sent `RequestForcedCheckpoint`, even cycles `RequestCheckpoint`, 3 s into the cycle. sdv_stall sampled the stack and PresentMon captured the game.

- **Forced requests save; normal ones do not.** All 10 requests returned true. Only the 5 forced ones wrote a save (AutoSave-11..15, 5.03 MB sav.dat plus a ~198 KB screenshot.png each). The 5 normal ones wrote nothing and caused no hitch: the engine accepts the request and then drops it, presumably because of the distance or period rule.
- **Every save costs exactly one frame of 133-149 ms** (137, 145, 133, 143, 149), 0.17-0.19 s after the request. The control cycle and the normal cycles stayed at max 19.9-25.8 ms. p50 was 18.5 ms in the control cycle, so the sampler adds no visible cost.
- **Timeline of one save:**
  1. request
  2. +57 ms: the frame stalls
  3. about 137 ms later: the frame ends
  4. +22 ms: the sav.dat write completes
  5. +54 ms: screenshot.png is written
  So the screenshot is written after the frozen frame; it is not what blocks the frame.
- **PresentMon: the stall is entirely CPU-side.** In the 5 save frames:
  - MsCPUBusy was 130-150 ms.
  - MsGPUBusy was only 15.8-16.8 ms, the normal per-frame GPU work.
  - MsGPUWait was 118-130 ms.
  The GPU idles for ~120 ms while the game thread is blocked.
- **The main thread spin-waits at one call site.**
  - The top of its stack: `RtlQueryPerformanceCounter` 46 %, `PeekMessageW` 14 %, `ZwYieldExecution` 11 %.
  - 73-76 % of the main-thread samples share one engine call site, `fn#1883184116 < fn#488773460 < fn#2463049284`. `fn#1883184116` is the spin/pump loop.
  - All of it sits under `red::GameAppRunningState::OnTick`. The save is synchronous inside the frame.
- **The waited-on work is narrow.** Only 33 of 574 and 42 of 603 worker samples were busy; the rest were waits. The busiest worker in both dumps ran the same chain, `fn#1336149986 < fn#470287526 < fn#1174429230`. A second chain, `fn#3634763019 -> fn#2091259703 -> fn#3412136321`, also appears in both. No samples were in Oodle, file-write or flush calls. CORRECTED later the same day: compression IS on the blocking path; it is LZ4 statically linked in the exe, not the Oodle DLL (see "Inside the autosave").
- **Reading:** about 100 ms of the freeze is the main thread waiting on one or two mostly serial jobs. The jobs are not spread across the 16 workers. Making those jobs faster, or not waiting on them inside the frame, is the lever.
- **Which game systems do the work.** systems.txt is the live vtable map: 158 game systems, with slot 0x138 = OnGameSave and 0x130 = OnBeforeGameSave per the SDK. 192 busy worker samples across the 5 saves break down as follows (the hook anywhere on the stack):

  | Hook | Share |
  |---|---:|
  | `gamePersistencySystem::OnGameSave` | 17 % |
  | `gameCommunitySystem::OnBeforeGameSave` + `OnGameSave` + `OnAfterGameSave` (crowd/community state) | 21 % |
  | `gameStatsSystem` (before/on save) | 7 % |
  | containers, inventory, quests, devices, scenes, journal | ~10 % |

  - These shares are a lower bound: a job a hook hands off runs from the worker loop, so the hook is not on its stack.
  - Control: 9 loading-phase dumps (342 main samples, no save running) contain no save hook at all, so the attribution is specific to the save.
  - The main thread is inside a hook in only 4 of 490 samples. It does not do the saving; it waits for the workers.
- **Still unknown:**
  - the names of the unnamed worker chains. The CDPR address DB has 341,434 code entries but only 84 names, and the hashes cannot be reversed.
  - whether the community share grows with crowd density (cheap A/B: same test at CrowdDensity Low vs High).
- Correction during analysis: I first reported dumps for saves 5, 7 and 9, and systems.txt, as missing. A file listing cut at 40 entries hid them. All 5 dumps and the map were written. The plugin worked as designed.
- Report: data/sweeps/sweep-20261126-101249/stall-report-saves.md; tool: tools/stall-report.ps1.
## What is in a save: sav.dat by node (tools/save-nodes.ps1, read-only)

- **Layout**, checked against itself by the script (it stops if any check fails):
  - a "VASC" header, then an "FZLC" table of 69 contiguous chunks of 256 KB raw each;
  - a node table ("EDON") at the offset stored before the "ENOD" trailer; each entry is a VLQ name, next, child, offset and size, with offsets in raw space;
  - top-level nodes cover 100 % of the raw data.
- **AutoSave-15, written during the stall run:** 4.75 MB compressed, **17.12 MB raw**, 1,856 nodes.

  | Node | Raw | Share |
  |---|---:|---:|
  | PersistencySystem2 | 9.8 MB | 56 % |
  | CommunitySystem | 2.2 MB | 12.6 % |
  | StatsSystem | 1.8 MB | 10.3 % |
  | DeviceSystem | 0.9 MB | 4.9 % |
  | ScriptableSystemsContainer | 0.7 MB | 4.0 % |
  | the other 83 nodes | 1.7 MB | ~12 % |

  The order matches the CPU attribution of the save frames (Persistency, Community, Stats): two independent measurements.
- **Across all 25 saves:**
  - PersistencySystem2 grows with play time and exploration: 5.3 MB at 2.4 h, 8.4 MB at 34 h, 9.5 MB at 66 h. It grew +0.65 MB more (9.63 to 10.28) during our runs, which hopped 27 km through the city.
  - CommunitySystem stays at ~2.15 MB from 34 h on.
  - StatsSystem halves on re-save: 3.36 MB in ManualSave-3, 1.75 MB in every autosave written after loading it.
- **Engine options in the save path** (data/gameoptions-2.5.txt):
  - `PersistencySystem/CheckSkipPreReserialisation = false`
  - `PersistencySystem/CheckSkipPostReserialisation = false`
  - `PersistencySystem/cvReserialiseRowsOnLoad = true`

  Next test: data/sweeps/plan-savestall.txt, paired with CrowdDensity Medium vs High.
## Autosave A/B: engine options and crowd density (sweep-20261126-103051)

12 forced saves in A/B/B/A pairs at the ManualSave-3 spot. The control cycle maxed at 20.0 ms.

| Variant | Baseline freeze (ms) | Variant freeze (ms) | Verdict |
|---|---|---|---|
| `PersistencySystem/CheckSkipPreReserialisation = true` | 135.6, 135.4 | 138.3, 134.4 | no effect |
| `PersistencySystem/CheckSkipPostReserialisation = true` | 153.0, 135.3 | 141.7, 137.3 | no effect (the 153 is a single outlier) |
| CrowdDensity High vs Medium (owner's current) | 136.6, 137.0 | 139.1, 139.8 | +2.7 ms (~2 %) with High |

- All 12 saves parse (tools/save-nodes.ps1) to the same 1,856 nodes.
  - PersistencySystem2 grows ~1 KB per save (9.583 to 9.602 MB). High crowds add ~4-7 KB to it.
  - CommunitySystem stays at exactly 2.156 MB, StatsSystem at 1.757 MB and DeviceSystem at 0.840 MB.
  - The skip options do not change the output.
- **Conclusion:** the engine exposes no option that shortens the save. High crowds cost the save almost nothing, so the owner's crowd goal is not in conflict with it. The fix has to come from inside the save path (reverse engineering, worklist E4).
## DLSS model at 3 crowded spots, relaunch A/B (series 2026-11-26, report data/sweeps/series-dlss-model-20261126.md)

Setup:
- four launches, one model each: Transformer, Legacy (CNN), Transformer2, then Transformer again to measure drift;
- DLSS Quality, 3440x1440, ray tracing off, crowds Medium, the ManualSave-3 world state;
- 3 crowded spots, 5 baseline blocks each, PresentMon on.

**Launch conditions matched:**
- rain 0 throughout;
- GPU 79-81 C and 79.8-79.9 W;
- game time within 25 s;
- core clock Transformer 1357, CNN 1387, Transformer2 1372, Transformer repeat 1372 MHz.

**Between-launch drift (Transformer vs its repeat):** +0.21 to +0.60 ms. Differences below ~0.6 ms between launches are not meaningful.

**Baseline frame time, CET p50 in ms (fps).** Transformer is the mean of the two launches.

| spot | Transformer | Legacy (CNN) | Transformer2 |
|---|---|---|---|
| Jig-Jig Street | 21.85 (45.8) | **19.57 (51.1)** | 22.11 (45.2) |
| Arasaka plaza | 19.17 (52.2) | **16.42 (60.9)** | 19.46 (51.4) |
| Kabuki market | 21.83 (45.8) | **18.80 (53.2)** | 21.74 (46.0) |

**Results:**
- **CNN is 2.3-3.0 ms per frame faster than Transformer** at every spot (10-14 %), 4-5x the drift. The GPU-busy time drops by the same amount, and the core clock is 15-30 MHz higher, consistent with the CNN model drawing less power under the 80 W cap. At the Arasaka plaza CNN reaches 60.9 fps.
- **Transformer2 is the same speed as Transformer** (-0.09 to +0.29 ms, inside the drift). The outside review's warning, from press tests on an RTX 3070 at 4K, of an 18-27 % FP8 penalty for the second-generation model on Ampere is **not reproduced** here at 3440x1440 DLSS Quality. Which internal DLSS preset the menu value "Transformer2" selects is not verified.
- **All configurations are GPU-bound:** PresentMon GPU busy is within 0.1-0.4 ms of the frame time.
- **Crowds High vs Medium** (2 pairs per spot and model): mostly within noise (-0.22 to +0.55 ms). One exception: with CNN at the Arasaka plaza, the fastest frame measured (16.4 ms), High added +1.28 ms. In the same pairs GPU busy fell by 0.40 ms and CPU busy rose by 1.33 ms, the first sign that crowds start to cost CPU once the GPU frame approaches 16.7 ms. 2 pairs only; to be confirmed.
- **Artefact:** the pass-2 placebo block that follows the switch from crowd High back to Medium shows 17-19 frames of 51-54 ms (NPC despawn) in two launches. Medians are unaffected. Lowering crowd density live costs a short burst of stutter.
- **Not yet known: image quality.** CNN is the older model and usually softer, with more ghosting in motion. It is a speed candidate, not a choice, until a motion comparison exists.
- **Gap to 60 fps with CNN:** Jig-Jig 2.9 ms, Kabuki 2.1 ms, Arasaka plaza already at target.
## Autosave Gantt: the critical path (sweep-20261126-121627, sdv_stall 0.2.0 save trace)

sdv_stall 0.2.0 wrapped all 111 distinct functions in the save slots 0x130/0x138/0x140 of the 158 game systems, by vtable pointer swap. 8 forced saves were traced: 2,832 hook calls.
- The freezes were 135-150 ms, the same as without the trace (133-149 ms), so the wrappers add no measurable cost.
- The control cycle maxed at 20.5 ms.

**Every one of the 8 saves has the same two-phase shape:**

| | per save |
|---|---|
| Phase 1: all `OnBeforeGameSave` in parallel on several threads | ends at 61-67 ms, exactly when `gameCommunitySystem::OnBeforeGameSave` ends (61-67 ms) |
| next-longest pre-save | `gameStatsSystem` 41-45 ms; `gameScriptableSystemsContainer` 12-15 ms; the rest < 3 ms |
| Barrier | phase 2 starts 0.0-0.1 ms after phase 1 ends |
| Phase 2: every `OnGameSave`, serial on **one** thread | 62-70 ms |
| inside phase 2 | `gamePersistencySystem::OnGameSave` 32-37 ms, `gameCommunitySystem::OnGameSave` 11 ms, then ~10 systems of 1-3.5 ms (containers, devices, inventory, scriptables, stats, transform animators, quests, scenes) |
| `OnAfterGameSave` | ~2 ms in total |
| Span | 125-140 ms, i.e. the freeze |

- The main thread mostly waits (0.3 ms in hooks in save 2). In some saves it runs Community's pre-save itself.
- **Critical path = Community pre-save (~62 ms) + the serial write chain (~63 ms, of which Persistency is 33 ms).**
- This also explains the stack-sample shares: Community's 21 % is CPU-heavy pre-save work, while Persistency is long but alone on the serial thread.

**Where a fix could come from (to be checked in the disassembly):**
1. **Community's pre-save is the phase-1 straggler**, 62 ms for 2.2 MB. Bringing it to Stats' 44 ms would cut ~18 ms.
2. **Persistency's save is first in the serial chain**, and its own pre-save ends at ~2 ms. If its serialisation does not depend on Community's pre-save, it could overlap phase 1: ~33 ms.
3. **The serial chain writes one stream in order.** Serialising each system into its own buffer in parallel, then copying the buffers in the original order, keeps the bytes identical and shortens the chain to its longest member, ~33 ms.

Ghidra targets, in RVAs from the live vtable map:
- `gameCommunitySystem::OnBeforeGameSave` 0x2bd3c30;
- `gamePersistencySystem::OnGameSave` 0x2a35150;
- the orchestrator: the wait site `fn#488773460` (0x2f65550) and the caller of the slot-0x138 loop.

Gantt: data/sweeps/sweep-20261126-121627/save-gantt.md.
## First look inside the whole GPU frame: Nsight GPU Trace at Jig-Jig Street (sweep-20261126-122455)

Details: data/sweeps/sweep-20261126-122455/nsight/SUMMARY.md. Read through NVIDIA's ngfx-mcp server with tools/ngfx-mcp.ps1.

**Capture:** 3 frames, clocks unaltered, DLSS Quality Transformer.

**The 22-23 ms GPU frame, per frame:**

| Work | Time |
|---|---:|
| draws, 803 | 9.35 ms |
| compute dispatches, 116 | 7.69 ms |
| DLSS (CUDA kernels) | 4.22 ms |
| copies | 0.73 ms |
| async-compute queue, overlapping | 2.14 ms |

- **DLSS itself is the largest single item**, ~19 % of the GPU frame. This fits the series, where CNN was 2.3-3.0 ms faster: the CNN DLSS step would then be about 1.3-2.0 ms.
- **The largest unnamed workloads:** one dispatch of ~1.85 ms, one draw of ~1.49 ms (likely full-screen), and dispatches of ~1.2 and ~1.0 ms.
- **The game emits no D3D markers**; DLSS's own is the only one. The workloads have to be named by difference traces: one trace with a pass toggled off, then compare which action vanished.
- **SM throughput is 47 % of peak and L1/texture 25 %,** at 99 % engine activity. Much of the frame is limited by something other than ALU: latency, memory or fixed function.
- **The shader profiler collected no samples** in this trace.
- **VRAM was 98 % of budget during the trace**, with 128 MiB demoted.
- **The game closed ~24 s after the trace.** No Application Error and no crash dump; most likely Nsight ended the session after its export. Not confirmed.
## Naming GPU actions by difference traces (Jig-Jig Street; sweep-20261126-122455 base, -123406 fog off, -123953 SSR off)

GPU Trace, 3 frames each, clocks unaltered. Each pass was switched off live in the variant block and the trace timed into that block. Per frame, from ngfx-mcp `actions`:

| | base | fog off | SSR off |
|---|---:|---:|---:|
| actions per frame | 1097 | 1068 (-29) | 1043 (-54) |
| direct draws, ms | 9.35 | 8.65 | 8.85 |
| direct dispatches, ms | 7.69 | 5.52 (-2.17) | 6.78 (-0.91) |
| DLSS kernels, ms | 4.22 | 4.06 | 4.05 |
| async-compute dispatches, ms | 2.14 | 1.88 | 1.93 |
| direct queue total, ms | 21.99 | 18.89 | 20.34 |

Draws differ by 0.5-0.7 ms between traces taken 1-2 minutes apart: part of the frame-to-frame variation.

| Largest direct dispatches (us) | |
|---|---|
| base | 1862 / 1848 / 1808, 1228 / 1214 / 1187, 1021 / 1002 / 985 |
| fog off | 1178 / 1174 / 1169, 983 / 982 / 981, then <= 295: **the ~1.85 ms dispatch is gone** |
| SSR off | 1754 / 1753 / 1740, 1146 / 1138 / 1136, 553 / 536 / 525: **the ~1.0 ms dispatch is gone** |

- **Volumetric fog = one compute dispatch of ~1.85 ms per frame**, the largest single dispatch in the frame, plus small ones (-2.17 ms of dispatches in total). One shader to target: the menu resolution step, or later a shader replacement.
- **SSR = a ~1.0 ms main dispatch plus ~50 small actions.**
- **Still unnamed:** the ~1.21 ms dispatch, the ~1.49 ms draw (*inferred:* full-screen) and the async dispatches of 0.53-0.60 ms. Candidates for the next difference traces: GI, SSAO, clouds.
- **With SSR off the remaining large actions run ~5 % shorter** (1.85 -> 1.75, 1.21 -> 1.14, 1.49 -> 1.45 ms), consistent with the power-cap clock gain.
## What limits the GPU frame: full-frame counters (Jig-Jig GPU Trace, metric set "Async Compute Triage")

Read with ngfx-mcp `metrics`; values are averages over the 3-frame trace, % of peak sustained.

| Unit | % of peak |
|---|---:|
| graphics engine active | 98.9 |
| SM throughput | 47.3 |
| L1/TEX throughput | 24.7 (sector hit rate 81.8 %) |
| L2 (LTS) throughput | 19.4 (hit rate 75.9 %) |
| DRAM throughput | 26.4 |
| PCIe throughput | 9.8 |
| ROP: CROP / ZROP | 4.7 / 5.6 |
| warps active: compute / pixel / vertex | 31.8 / 15.2 / 0.7 |
| warps inactive while the SM is active | 40.4 |
| SM idle | 12.0 |
| pixel-shader barriers | 274 per trace |

- **Not bandwidth- or ROP-bound on average:** DRAM 26 %, L2 19 %, ROP ~5 %. An outside review suggested a DRAM/L2/ROP bottleneck; it is not supported at frame level.
- **Under-occupancy dominates.** In 40 % of the time the SMs are active with few warps; 12 % they are idle. *Inferred:* the frame is limited by latency, dependencies and barriers between many small or serial workloads, not by peak throughput.
- These are frame averages. Single passes can still be bandwidth-bound; that needs per-action counters or the shader profiler.
- **The shader profiler is off by default** in a CLI GPU Trace: the flag is `--real-time-shader-profiler`. Shader-pipeline collection is on by default.
- **Metric sets for Ampere GA10x:** 0-Async Compute Triage (the default used here, hence the `TriageAC` counter names), 1-Throughput Metrics, 2-Top-Level Triage.
## Inside the autosave: what the two hot functions do (Ghidra 12.2, targets-only decompile + sample attribution)

**Method:**
- Ghidra's full analysis of the exe crashed while committing (`AssertException: Can't checkpoint with locked buffers`, after a 21-minute analysis).
- So the exe was imported with `-noanalysis`, and only the save functions and their callees were decompiled (tools/ghidra/DecompileTargets.java, 3 passes).
- Time per callee comes from the 20 save-sized sdv_stall dumps of sweep-20261126-121627 and -101249 (tools/stall-attrib.ps1: for samples inside a function, which direct callee and which leaf).
- Decompiled code stays outside the repo.

**1. The serial save phase is mostly inline LZ4 compression (correction).**
- `FUN_1422cdb40` writes the chunk magic `0x584C5A34` ("4ZLX", the save format's per-chunk header), then calls `FUN_142f57eac` -> `FUN_142f57eac`/`FUN_142f57f44`.
- `FUN_142f57f44` and `FUN_142f58380` contain LZ4's hash constant 0x9E3779B1 and the 64 KB table switch (`< 0x1000b`). `FUN_142f582f0` is LZ4's match-length counter. This is LZ4 compress, statically linked in the exe.
- The save stream's `Write` (`FUN_142fcd4f4`) goes through a buffered path (`FUN_142fef008`) that compresses each chunk when it fills.
- Of the samples under that `Write`, 65 % are in LZ4 functions and 16 % in `FUN_14196a250` (*inferred:* memcpy).
- Of `gamePersistencySystem::OnGameSave`'s samples, 63 % are under the stream `Write`.
- **Correction:** an earlier note said compression was not on the blocking path. That checked only the Oodle DLL. The compressor is LZ4 inside the exe, and it runs on the serial save thread.
- **Fix candidate (low risk):** the 256 KB chunks are compressed independently (one LZ4 block each, own header). Compressing them on worker threads, or after the frame, gives identical bytes, because LZ4 is deterministic for the same input and parameters. It touches only byte buffers, not game state. Next: find the consumer of the compressed-chunk list (`FUN_1401cbdb4` pushes each chunk) to know when results are needed.

**2. `gamePersistencySystem::OnGameSave` (0x2a35150, 32-37 ms).**
1. It takes a lock, then writes three flat arrays in bulk.
2. It then lists the keys of a map, looks each key up again (`FUN_140408c58`), and locks the entry (`FUN_1422ca300`, per-entry lock).
3. For flagged entries it writes the id plus a count, then one 16-byte record per item through virtual stream writes (`FUN_142165150` -> `FUN_142164b20`). That is on the order of 10^5-10^6 small writes.
4. Most of its time is the compression those writes trigger (point 1).

**3. `gameCommunitySystem::OnBeforeGameSave` (0x2bd3c30, 61-67 ms, the phase-1 critical path).**
- 97 % of its samples are in helper `FUN_142bd3cdc`, and 97 % of that helper's samples are in `FUN_142bd338c`.
- `FUN_142bd338c` is a find-or-insert into a sorted array: `FUN_140384bec` finds the position, and if the key is missing `FUN_142bd3434` inserts at that index. It is called once per community entry.
- The leaves are element copy-assignments: `FUN_140408014` copies a 0x48-byte element whose three dynamic arrays are deep-copied by `FUN_1401ed5b4` (allocate, copy, free).
- *Inferred, to be confirmed in `FUN_142bd3434`:* each insert shifts the later elements by deep copy instead of move, giving O(N^2) element copies with allocations. **Fix candidate:** move instead of copy, or insert all then sort once. Either keeps the same container content, hence the same save bytes.
## DLSS indicator check, first try (series 2026-11-26 13:10, sweep-20261126-131028 / -131324 / -131621)

NVIDIA's NGX indicator (`ShowDlssIndicator` 0x400) was on for three launches: menu models Transformer, Transformer2, Legacy. It was switched off and read back as 0x0 afterwards.

- **Readable, identical in all three:** "DLSS v310.9.1 (default) D3D12 ... (2293,960 -> 3440,1440)", AppID 194884752, autoexposure on. Same DLSS library and same render resolution (the Quality ratio).
- **Not readable:** the "Render Preset" line sits under the HUD quick-slot icons. Next try: hide that HUD element before launch.
- **Overlay:** Alt+R was sent at 13:11:00 (lib-input.ps1, SendInput). No NVIDIA overlay is visible, because a Windows Security firewall prompt for Cyberpunk 2077 ("allow public and private networks") had focus. Two such prompts were pending. They are the owner's security decision and were left unanswered.
- **NVIDIA App DLSS override file** (ngxdlssoverridestate.json): stateMaskSR = 0 for every app. *Inferred:* no driver-side super-resolution override.
**Confirmed call chains** (decompiled; time shares from stall-attrib.ps1 over 20 save-sized dumps):

- **Community pre-save (phase-1 critical path):** `OnBeforeGameSave 0x2bd3c30` -> `0x2bd3cdc` (97 %) -> find-or-insert `0x2bd338c` (97 %) -> insert-at `0x2bd3434` -> open-gap `0x2bd3500` -> shift loop `0x242ae70` (100 % of the gap-open samples) -> element copy-assign `0x408014` -> per-array copy `0x1ed5b4` (allocate, copy, free).
  - The container is two parallel sorted arrays: 8-byte keys, and 0x48-byte values that each hold three dynamic arrays.
  - `0x384bec` is a lower_bound binary search. A key missing from the position found triggers an insert-at.
  - An insert in the middle shifts every later value by deep copy-assignment, not by move.
  - **Fix:** shift with a move (swap the arrays' pointers) instead of a deep copy, or build the array unsorted and sort once. Either gives the same final container, so the same saved bytes.
- **Compression (phase-2 serial path):** stream `Write 0x2fcd4f4` -> buffered write `0x2fef008` -> chunk flush `0x2feeeb4` -> codec dispatcher `0x22ccc80` (case 0 = store/memcpy, case 6 = LZ4, cases 3/4/5/7 = other codecs) -> `0x22cdb40` (LZ4 compress into a buffer headed "4ZLX", push to the chunk list via `0x1cbdb4`).
  - **Fix:** run the codec of each flushed 256 KB chunk on workers and keep the chunk-list order. Still needed: where the chunk list is consumed (the file write after the frame), to place the wait.
## DLSS menu model -> real preset (NGX indicator, take two: sweep-20261126-133130 / -133426 / -133723)

The HUD action buttons and input hints were hidden for the launches (restored afterwards), which made the "Render Preset" line readable.

| Menu "DLSS model" (UserSettings `DLSS_BackendPreset`) | Indicator "Render Preset" | DLSS library | Render -> output |
|---|---|---|---|
| Transformer | **K** | v310.9.1 (default) | 2293x960 -> 3440x1440 |
| Transformer2 | **J** | v310.9.1 (default) | 2293x960 -> 3440x1440 |
| Legacy | **E** | v310.9.1 (default) | 2293x960 -> 3440x1440 |

- **"Transformer2" is preset J**, a first-generation Transformer preset like K, not a second-generation one. That explains the identical speed of Transformer and Transformer2 (2026-11-26 DLSS series). An outside review's FP8-penalty warning for second-generation presets on Ampere simply does not apply to the menu's choices here.
- **"Legacy" is CNN preset E.** It was 2.3-3.0 ms faster than preset K at the three crowded spots.
- **Firewall:** the Windows Security firewall prompt for Cyberpunk 2077 still appeared and took focus, so the Alt+R sent at 13:32:01 again did not open the NVIDIA overlay. That held even though both Cyberpunk2077.exe inbound rules are Allow on Private and Public, the active network is Public, and no Block rule is left. Cause unknown; one attempt made, stopped (rule 3).
## Autosave fix targets measured directly (sdv_savefix 0.1 observe mode, sweep-20261126-135053)

All three detours attached through their DB hashes at the expected 2.5 RVAs: flush 0x2feeeb4, finaliser 0x2feedf4, gap-open 0x2bd3500. They call the originals unchanged; freezes were 135-150 ms, as without them.

| Per save (4 forced saves, nearly identical) | Calls | Time |
|---|---:|---:|
| Community sorted-array gap-open | 829 (array 2,267 -> 3,095) | 28.7-32.5 ms |
| median records shifted per insert | ~1,078 | |
| chunk flush (LZ4 + write), 256 KB chunks | 69 | 28.0-31.0 ms (max 0.92 ms per chunk) |
| finaliser | 1 | 0.25-0.28 ms |

- **Quadratic, confirmed:** 828 inserts per save, each shifting ~1,078 records by deep copy, is ~0.9 million record copies (each with allocations) per save.
- **No flush, finaliser or gap-open outside the save windows** in this session (control cycle and gameplay included). The compressing stream is used by saves only, so deferral is safe in the observed use.
- **Expected gains:**
  - Fix A removes most of ~30 ms from Community's pre-save (~62 to ~32 ms). Phase 1 then ends with Stats (~44 ms), about -18 ms on the critical path.
  - Fix B moves ~28-31 ms of serial compression to parallel workers (~4-6 ms on 8 cores).
## Fix B shadow validation (sdv_savefix 0.2, shadowB=1, sweep-20261126-135816)

- **Game path unchanged.** Every flushed 256 KB chunk was also compressed on a worker thread with the game's own LZ4 core (resolved by hash 470287526), then decoded back and compared.
- **Result: 276 of 276 chunks `shadow_ok`** (69 chunks x 4 saves):
  - our compressed size equals the size the game recorded in its chunk table;
  - our block decodes exactly to the raw chunk.
- All 5 helpers and 3 hooks resolved through their DB hashes at the expected RVAs.
- **Runtime DLSS lists** (read by CET in the main menu, sweep dlss-values.txt):
  - `DLSS`: Auto, DLAA, Quality (current, index 2), Balanced (3), Performance, Ultra Performance, Dynamic.
  - `DLSS_BackendPreset`: Transformer, Transformer2, Legacy.
## Fix B live: deferred parallel LZ4 (sdv_savefix 0.2, fixB=1, sweep-20261126-140128)

Each flushed chunk is copied and compressed on 6 worker threads with the game's own LZ4 core. The finaliser waits, then writes the chunks in the original order (position, table entry, bytes) and runs the original table write.

| Per save (4 forced saves) | Before (sweep-20261126-121627) | Fix B |
|---|---|---|
| frozen frame | 135-150 ms | **113.5-120.4 ms** |
| save span (Gantt, first to last hook) | 125-140 ms | **106-110 ms** |
| serial `OnGameSave` chain | ~62-65 ms | **~40-42 ms** |
| deferred write at the finaliser (wait + 69 writes) | - | 0.87-1.04 ms |
| chunks whose compressed block failed our decode check | - | 0 of 276 |

- **Every save written with fix B decodes completely** (tools/save-nodes.ps1): all 69 chunks decode to their table sizes, are contiguous, and the node table parses (AutoSave-17, -18, -19, -3).
- Together with the shadow run (276/276 identical compressed sizes), the chunk bytes are produced by the same compressor from the same input, in the same order.
- **Gain: about -25 to -30 ms per autosave.** Phase 1 (Community pre-save, ~62 ms) is untouched; that is fix A.
- **Load test passed (sweep-20261126-140446):**
  - The game loaded AutoSave-3, written with fix B, and reached the world in 6 s.
  - The player stood at the saved position (-1522.3, -627.9, 7.6), and game time continued.
  - It played normally for ~70 s: 19.2-19.7 ms p50, 0 frames over 50 ms.
- **Still pending:** save -> load -> save in dynamic states (combat, driving, looting).
## Fix A live and validated: Community gap-open by memmove (sweep-20261126-140711)

**Setup:** time dilation 0.01 during the run. Six forced saves with fix A off, off, on, on, off, on, switched at runtime through the plugin's native `SdvSaveFix("A", on)` from CET. Then tools/fixa-compare.ps1.

| | fix A off (3 saves) | fix A on (3 saves) |
|---|---|---|
| frozen frame | 134.8 / 138.7 / 135.3 ms | **119.2 / 119.9 / 119.9 ms** |
| gap-open path | 829 deep-copy inserts per save (`gapopen`) | 829 memmove inserts per save (`fixA_gap`) |
| CommunitySystem node | 2,260,255 bytes | 2,260,255 bytes |

- **All 5 consecutive pairs are byte-identical** (off/off, off/on, on/on, on/off, off/on): 0 differing bytes in the 2.26 MB node.
- With the world slowed, the state did not change between saves (off/off identical). The fixed path therefore produces exactly the same Community data as the game's.
- **Gain: about -15 to -19 ms per autosave.**
- *Inferred, as predicted:* phase 1 now ends with Stats' pre-save (~44 ms) rather than Community's.
## Fix A + fix B together (sdv_savefix 0.2, fixA=1 fixB=1, sweep-20261126-141116)

| Per save (4 forced saves) | Before (121627) | A + B |
|---|---|---|
| frozen frame | 135-150 ms | **97.5-104.5 ms** |
| save span (Gantt) | 125-140 ms | **87-94 ms** |
| `OnGameSave` chain (serial) | ~62-65 ms | ~40 ms |
| Community gap-open | 829 deep-copy inserts | 829 memmove inserts (`fixA_gap` 3,316 = 4 x 829) |

- Deferred writes: 4 of 4 with 0 bad chunks. All 4 saves decode completely (AutoSave-7..10).
- **Total gain: -35 to -45 ms per autosave (~28 %), with saved data identical:**
  - fix A: Community node byte-identical;
  - fix B: chunks identical in size, decode-verified, and the save loads.
- **Remaining freeze ~100 ms, in two parts:**
  - phase 1 is now Stats' pre-save (~44 ms);
  - phase 2 is Persistency's serialisation (~33 ms, ~600k small virtual writes) plus the other systems.
- **Next candidates:** Stats' pre-save (not yet decompiled), and buffering Persistency's per-record stream writes.
## DLSS model x mode at three crowded spots (series 2026-11-26 14:14-15:38, relaunch per config)

**Setup:**
- One game launch per configuration, 2 passes per launch, 10 s measures, baseline blocks only.
- Stock power: GPU power p50 79.7-79.8 W in every run. Crowd density Medium. 3440x1440 output.
- Each cell is the median baseline mean frame time / median p99 in ms.

| Config | Run | Start spot | Crowded spot 1 | Crowded spot 2 | Average | fps |
|---|---|---|---|---|---|---|
| Transformer (K) Quality | 141455 | 22.29 / 24.08 | 21.84 / 23.46 | 21.99 / 23.17 | 22.04 | 45.4 |
| Transformer (K) Balanced | 143230 | 18.56 / 20.91 | 18.49 / 22.18 | 19.05 / 21.25 | 18.70 | 53.5 |
| CNN (E) Quality | 144859 | 20.11 / 21.69 | 19.40 / 21.79 | 19.56 / 21.30 | 19.69 | 50.8 |
| CNN (E) Balanced | 150529 | 17.22 / 22.57 | 16.29 / 21.04 | 16.32 / 21.51 | **16.61** | **60.2** |
| Transformer (K) Quality, repeat | 152159 | 22.15 / 23.49 | 21.53 / 23.47 | 21.56 / 23.26 | 21.75 | 46.0 |

- **Drift between launches is small:** the repeat of Transformer Quality is 0.29 ms faster than the first launch. So the differences below are real, well beyond the 0.36 ms threshold.
- **Balanced vs Quality:** -3.2 ms with Transformer, -3.1 ms with CNN.
- **CNN vs Transformer:** -2.2 ms at Quality, -2.1 ms at Balanced. Transformer's DLSS pass costs ~2 ms more on this GPU at this output size. That matches the 4.2 ms DLSS share in the GPU trace.
- **CNN Balanced is the first configuration to reach the 60 fps target on the mean in crowded areas:** 16.3 ms at both crowded spots, 17.2 ms at the start spot.
  - Its p99 (21-22.6 ms) does not improve as much as the mean. Spikes are then CPU or streaming bound, not GPU bound (*inferred*).
- **Not yet measured:** the image-quality cost. CNN Balanced is the softest of the four. That is an owner judgement (motion clarity, foliage, smoke).
## Stats pre-save, decompiled (corrects the "compression" guess)

`gameStatsSystem::OnBeforeGameSave` (0x2ac3eac):
- builds a snapshot (0x2ac3f6c: loops over stat entries under a scoped lock);
- serialises it through `FUN_142fccfa4` -> `FUN_142f695b4`, a thin wrapper -> `FUN_1406f1854(writer, out, &typeDescriptor)`. That is the engine's generic RTTI serialiser: setup 0x6f2434, header 0x6f1974, body 0x6f1c80.

**Body:**
- per class, walks its property list (`0x7b9cc8`, class+0x118, count +0x124);
- per object, does handle-map lookups: `0x1a7990`, `0x2309c0`, `0x3e7400`, all open hash maps keyed by 64-bit pointer (hash = hi ^ lo, mod bucket count);
- looks properties up by name in `0x27a928`: a hash first, then a linear scan over the class's properties, then a recursion into the parent class;
- `0x7b8d20` finds-or-appends an id in an int array by **linear search**; `0x7b9260` writes the per-type blocks through the writer's vtable.

**Stack-sample spread** (28 samples, thin): `0x1a7990` 18 %, `0x2309c0` 11 %, then 7 % each across the others. There is no single dominant loop.

**Status:**
- not fixed;
- candidates are a per-property name-lookup cache, or a check of how often the linear fallback in `0x27a928` and the linear search in `0x7b8d20` run (a counting hook);
- the stress run collects more samples first.
## Stress: fixes A + B during 10 minutes of travel (sweep-20261126-154219)

**Setup:**
- 60 forced saves, one every 10 s, while V hop-travels Jig-Jig -> Arasaka Tower -> Kabuki market, about 1.1-2 km per hop at 40 m/s.
- 18 hops, 0 hop failures. Streaming and crowds change during every save.
- Both fixes on. Stall sampler and save trace on.

**Integrity:**
- No crash.
- 50 saves were written; all 50 deferred writes had 0 bad chunks.
- Only 20 save files survive, because the autosave slots rotate. All 20 parse, and all 70 chunks of each decode to their table sizes (save-verify.txt).
- PersistencySystem2 grew from 10.05 MB (static run) to 10.43 MB.
- fix A gap-opens: 1,103 per save on average (829 in the static runs).

**Refused requests:**
- 10 of the 60 requests produced no save: cycles 4, 9, 16, 31, 32, 35, 40, 41, 43, 49, all with a normal frame max of 21-31 ms.
- *Inferred:* the game refuses a checkpoint save in some travel states. The no-fix control run shows whether that is the game or the fix.

**Freeze per save (ms):**

| Cycles | Saves | p50 | max |
|---|---|---|---|
| 1-20 | 17 | 111.7 | 129.5 |
| 21-40 | 16 | 135.2 | 153.4 |
| 41-60 | 17 | 138.1 | 154.8 |

Saves get slower as more of the city's state has been visited. That is above the static 97.5-104.5 ms.

**Control: the same stress with the fixes off (sweep-20261126-155603):**

| Cycles | fixes off: saves / p50 / max | fixes A + B: saves / p50 / max |
|---|---|---|
| 1-20 | 17 / 158.7 / 198.0 | 17 / 111.7 / 129.5 |
| 21-40 | 14 / 177.7 / 189.0 | 16 / 135.2 / 153.4 |
| 41-60 | 17 / 182.6 / 220.2 | 17 / 138.1 / 154.8 |
| all | 48 / **178.4** | 50 / **132.4** |

- **Under travel stress the fixes cut the autosave freeze by 46 ms at the median (-26 %) and the worst save from 220 to 155 ms.** The gain is larger than in the static test because there is more data to compress and more Community records to shift.
- **The refused requests are the game's:** 12 with the fixes off, 10 with them on. Six recur on the same cycles in both runs (4, 9, 16, 31, 35, 40), which suggests a deterministic travel state.
- In the no-fix run, the gap-open deep copies ran 52,836 times over 48 saves.
## Incident: NVIDIA App "optimal settings" replaced the owner's settings (2026-11-26 15:38:47)

**What happened:**
- 17 s after the DLSS series' last game exit, UserSettings.json was rewritten with a low preset: DLSS Ultra Performance, CrowdDensity Low, TextureQuality Medium, AO / SSR / volumetric clouds / local shadows Off, Anisotropy 1, LOD Low, and others. 37 values changed.
- **Writer: NVIDIA App's NvBackend.** In the same second it wrote `NvBackend\ApplicationState\<id>.json` with `EverChangedByGFE: true`, the "Original" values (the owner's settings, for undo) and slider `Position: 0`, the most-performance end, on both AC and DC.
- Its writer prints floats with 6 decimals (`0.500000`); the game writes the shortest form (`0.5`). The game-written backups have 0 such floats, NVIDIA's 19.
- *Inferred:* NvBackend restarted around 15:10 (its storage files were rewritten then), and then auto-applied its optimisation at the next game exit.

**Effect:**
- The two stress runs (154219, 155603) ran under NVIDIA's low preset. Their fix on/off comparison is still paired (same settings in both); their absolute frame times are not the owner's.
- The DLSS series is clean: every launch backup shows the owner's settings.

**Fix:**
- The owner's settings were restored from the pre-series backup (hash-identical). The NVIDIA-written copy is kept in backups/.
- sweep.ps1 now detects the 6-decimal signature at start and restores the newest game-written backup.
- At the end, sweep.ps1 re-checks 45 s after its restore and restores again if anything rewrote the file.
- **Owner action, to stop it at the source:** turn off NVIDIA App's optimisation for Cyberpunk 2077 (NVIDIA App -> Graphics -> Cyberpunk 2077), and the "automatically optimise" option in NVIDIA App's settings. We do not edit NVIDIA App's store (CLAUDE.md).

**Also fixed:** set-settings.ps1 sets mirrored options. CrowdDensity is stored twice (/gameplay/performance hidden, /graphics/performance visible) as `name_list`, which set-settings did not know. Both copies are now set together, only when their value lists are identical, and verified. A High -> Medium round trip on the live file came back byte-identical.
## Render-flaw hunt 1: the GPU frame is made of tiny serial jobs (Nsight trace 12:28:56, Jig-Jig, 3 frames)

Queried offline through Nsight's MCP server (`actions` entity, all 3,290 actions of the trace):

| Queue / kind | per frame | median duration | share under 20 us | time per frame |
|---|---|---|---|---|
| graphics queue: draws | ~803 | 0.2 us | 91 % | 9.35 ms |
| graphics queue: compute dispatches | ~116 | 13 us | **61 %** | 7.69 ms |
| graphics queue: CUDA kernels (DLSS) | ~17 | 88 us | 17 % | 4.22 ms |
| graphics queue: copies | ~139 | 1.4 us | 94 % | 0.73 ms |
| async compute queue: dispatches | ~20 | 48 us | 38 % | 2.14 ms |

- **~70 compute dispatches per frame run for under 20 us each.** On a 30-SM GPU a dispatch that short cannot fill the machine. If each one is followed by a barrier (to be checked in a capture), the GPU drains and refills about 70 times per frame.
- That matches the frame-level counters: SM idle 12 %, and 40 % of SM-active time with warps inactive.
- The async compute queue is only used for ~2.1 ms per frame (~20 dispatches). The rest of the compute runs serially on the graphics queue.
- **Next evidence:**
  1. A Graphics Capture of one frame, for every ResourceBarrier with its type and the dispatch before and after it. That shows redundant transitions, UAV barriers between independent dispatches, and where split barriers would help.
  2. A GPU Trace with `--real-time-shader-profiler`, for per-shader occupancy and stall reasons. The existing traces have none: the profiler is off by default, so all 447 shader rows have 0 samples.
- **Fix path:** a RED4ext / D3D12 command-list hook that removes provably redundant barriers, batches adjacent independent ones, and moves independent tiny dispatches to the async queue. Each change sits behind an in-game switch.
## Render finding 2: ~16.5 ms of the GPU frame does not scale with render resolution (series 2026-11-26 16:13-17:22)

This was a diagnostic probe, not a settings result (HARD RULE 12). DLSS Ultra Performance cuts the internal render resolution to ~33 % per axis (1147x480) to see which costs remain. Stock power: 79.6-79.7 W in all four runs. Three crowded spots.

| Config | Render res | Crowd | Mean ms (3 spots) | p99 ms | GPU util p50 |
|---|---|---|---|---|---|
| CNN Balanced | 58 % | Medium | 16.58-17.00 | 20.8-24.2 | 98 % |
| CNN Balanced | 58 % | High | 17.69-18.23 | 24.3-25.0 | 89 % |
| Ultra Performance | 33 % | Medium | 16.48-16.80 | 20.2-25.3 | **98 %** |
| Ultra Performance | 33 % | High | 17.23-17.96 | 24.2-25.9 | 92 % |

**Reading:**
- **Going from 58 % to 33 % render resolution (about a third of the pixels) changes the frame time by < 0.3 ms, while the GPU stays 98 % busy.**
- So ~16.5 ms per frame of GPU work is independent of the internal resolution. *Inferred* candidates:
  - passes at output resolution (3440x1440): DLSS itself, post-processing, UI, and anything after the upscaler;
  - passes at fixed internal grids: volumetric fog/froxels, light culling, GI probes, shadow maps (shadow resolution does not follow the render resolution);
  - fixed-count work: per-object compute, the ~70 tiny dispatches of finding 1.
- **This is the biggest lever in the frame, and it is a renderer cost, not a settings one.** Next: a GPU Trace at the Ultra Performance probe to name every action that keeps its cost when the pixel count falls by 3x.
- **Crowd High vs Medium:** +0.7 to +1.2 ms mean, about +3 ms p99, and GPU util falls to 89-92 %. Crowds add CPU-side stalls (the GPU waits), which is the stutter-hunt target.
## Render-flaw hunt 3: shader stalls and barrier stream (profiled GPU Trace 17:42:19, Jig-Jig, owner settings, 3 frames)

**Trace setup:**
- First trace with the SM shader profiler: ngfx `--real-time-shader-profiler --multi-pass-metrics --architecture "Ampere GA10x" --metric-set-id 1`, through sweep.ps1 -TraceProfiler.
- Queried offline through the Nsight MCP server: 456 shader rows, 9,304 hotspots, 24,543 events.
- The game ended right after the multi-pass collection. There was no crash report and no Windows error event. *Inferred:* Nsight closed it; not proven.
- The raw trace is kept in logs/nsight (outside git).

**Where shader time goes (share of all SM samples, with the dominant stall reasons):**

| # | Shader | Share | Top stalls |
|---|---|---|---|
| 1 | NVIDIA SDK compute (DLSS) | 18.8 % | Math Pipe Throttle, Not Selected, Wait |
| 2 | cs e12176aac04188c2 | 9.0 % | Wait, Not Selected, **Barrier** (in-shader group sync) |
| 3 | ps be8aec8a36fa32a6 | 7.2 % | Wait, **Long Scoreboard** |
| 4 | cs 9b6e262370ea98a5 | 6.3 % | Not Selected, Wait |
| 5 | ps b938687e526553d8 | 5.9 % | **Long Scoreboard**, Wait |
| 6 | cs 17aa5680c25f4ab7 | 5.2 % | **Long Scoreboard**, Wait |

- **Long Scoreboard** (waiting on memory and texture results) is the top stall in most of the top 30 shaders: latency not hidden for lack of warps in flight. That matches the under-occupancy of finding 1.
- DLSS's ~19 % is a math-bound fixed cost at output resolution. It is part of why render resolution barely changed the frame time (finding 2).
- The shader names are generic (`cs_main_`), so the passes still have to be named by hash: a Graphics Capture, or difference traces like fog and SSR.

**The barrier stream (events, per frame, identical in all three frames):**
- 438 / 428 / 447 `ResourceBarrier` calls per frame, against ~124 dispatches and ~5,800 draw calls (~940 pipeline binds).
- **They come in ~275 groups.** 78 groups are several calls back to back with no GPU work between them, the longest 38 calls in a row.
- **~154-166 calls per frame (about 37 %) could be merged** into the call before them without changing their order.
- 64 / 64 / 73 of the 91 / 91 / 100 adjacent dispatch pairs have a barrier between them.
- Some passes issue a barrier before almost every draw: the pattern `BrBrBrBBr...`.

**Why it matters:**
- Each ResourceBarrier call is a separate synchronisation point for the driver. D3D12 vendor guidance is to batch barriers into as few calls as possible, so the driver can merge the waits and cache flushes.
- Barriers that separate dependent tiny dispatches drain and refill the GPU each time, which matches SM idle 12 % and 40 % of SM-active time with warps inactive.

**Fix 1 (low risk, semantics-preserving): barrier coalescing (sdv_barrier).**
- Hook `ID3D12GraphicsCommandList::ResourceBarrier`: buffer its barriers and flush them as one call right before the next command that does GPU work or ends the list (Draw*, Dispatch*, Copy*, Clear*, Resolve*, ExecuteIndirect, ExecuteBundle, BeginRenderPass, Close and the rest).
- The order is kept exactly, and no barrier is dropped, so the GPU sees the same transitions in one batch.
- An observe mode counts calls, barriers per call, merged runs and barrier types first. That is the in-game proof of the flaw before any change.
- Result: an A/B on GPU busy time and frame time, plus a live in-game switch.

**Fix 2 (later, needs resource tracking):**
- Drop provably redundant barriers: transitions to the state a resource is already in, and UAV barriers where the next dispatch does not touch the resource.
- This needs the barrier contents (a Graphics Capture, or observe-mode logging of resources and states).
## sdv_barrier 0.1 on hardware: coalescing works, gains nothing measurable, and corrects finding 3 (sweep-20261126-175821)

**Install:**
- Probe device on the RTX 3060 Laptop. The command-list interface is supported up to version 10.
- All 77 methods were attached, with 0 shared addresses; install complete.
- 30 blocks at the three crowded spots, the mode switched live (observe 1 <-> coalesce 2, engine read-back each time). No crash, no hitch, VRAM identical.

**In-game counts (cumulative counters per mode, game frames only):**

| Mode | seconds | ResourceBarrier calls/s | barriers per call | directly after another ResourceBarrier on the same list | absorbed (calls saved) |
|---|---|---|---|---|---|
| observe | 479 | 19,888 (~330/frame) | 2.83 | **6.1 %** | - |
| coalesce | 146 | 20,341 | 2.82 | 6.2 % | **6.2 %** (1,254/s), flushes = calls - absorbed, 1 hash collision/s |

- **Correction to finding 3:** "~37 % back-to-back" was wrong. That analysis dropped the events that sit between barriers (WriteBufferImmediate, SetDescriptorHeaps and every state setter not in the trace's event list), so barriers looked adjacent when they were not.
- The hook sees every command-list call (~1.14 M other calls/s). Only 6 % of ResourceBarrier calls truly follow another one, and the game already batches 2.8 barriers per call.
- **Correctness:** absorbed calls = observed mergeable calls, and flushes + absorbed = calls. The coalescer does exactly what it is meant to.

**Frame time (A/B in one session, 4 passes per spot, ABBA):**

| Spot | saved ms (median) | per pass | 95 % CI | verdict |
|---|---|---|---|---|
| 1 | 0.15 | 0.34, 0.17, 0.12, 0.09 | [-0.36, -0.01] | consistent sign, below the 0.30 ms threshold |
| 2 | 0.06 | 0.12, 0.21, 0.00, -0.02 | [-0.25, 0.10] | noise |
| 3 | 0.04 | -0.32, 0.02, 0.11, 0.05 | [-0.27, 0.34] | noise |

**Conclusion:**
- Coalescing alone is worth at most ~0.1 ms. That is in line with the research estimate (<= 0.3 ms) and with the corrected 6 % count.
- The plugin's value is the **D3D12 command-list hook layer**: 77 methods, live switching, proven stable. The real barrier cost (wait-for-idle on UAV barriers and on graphics/compute/copy switches between dependent tiny dispatches) needs the next mode.
- **Next mode:** log the barrier contents (type, resource, before/after state) to find redundant transitions (state to the same state, read-to-read, round trips with no work between them), then drop only the provable ones.
- The plugin is switched **off** (barrier.enable removed, inert) until a mode with a real gain exists.
## Render finding 4: what the ~16 ms that does not scale with resolution is made of (profiled traces 17:42 vs 18:15)

Two profiled GPU Traces at Jig-Jig, owner settings vs a diagnostic probe at DLSS Ultra Performance (render scale 67 % -> 33 % per axis, so ~25 % of the pixels). Same spot, 3 frames each. Tool: tools/trace-shader-diff.ps1. Per-shader ms are estimates: sample share x GPU action time per frame. The output is data/sweeps/sweep-20261126-181210/shader-diff-quality-vs-ultraperf.md.

| GPU work per frame | owner settings | 33 % render scale | reading |
|---|---:|---:|---|
| all actions | 25.93 ms | 16.96 ms | |
| draws (graphics queue) | 9.64 ms, 830 | **5.40 ms, 831** | ~5.4 ms of draw work with the same count: **geometry / front-end bound, not pixels** |
| compute dispatches (graphics) | 9.66 ms, 116 | 3.88 ms, 112 | mostly scales with pixels |
| DLSS (CUDA kernels) | 4.08 ms | **6.31 ms** | gets *more* expensive at the lower input resolution (larger upscale factor) |
| async compute | 1.76 ms | 0.71 ms | scales |
| copies | 0.66 ms | 0.60 ms | fixed |

**Per shader** (ratio B/A, where ~0.25 = scales with pixels and ~1 = resolution-independent):
- The big game shaders all scale with pixels:
  - cs e12176 (2.35 ms, the in-shader-Barrier stall): 0.26
  - ps be8aec: 0.25
  - cs 9b6e26: 0.29
  - ps b93868: 0.34
  - cs 17aa56: 0.21
- So **e12176 is screen-space work**, not a fixed fog grid (to be named with a fog-off trace).
- **Resolution-independent shaders** (ratio 0.90-0.96): 0b3bef, b19531, a09494, 2f6454, af3f6b, 155c0b, f12f8d. That is ~1.9 ms per frame together, the fixed-grid candidates: froxels, the GI volume, light clustering, shadow-related compute.
- a144886 rises (1.27): output-resolution work after the upscaler.

**What this changes:**
- At reduced resolution the frame is **DLSS ~6.3 ms + geometry-bound draws ~5.4 ms + fixed compute ~2 ms + copies 0.6 ms**.
- The pixel-bound shaders are not what keeps the frame from 60 fps at a high render scale.
- **The draw stream is the biggest engine target:** 5,800 API draws / ~830 GPU draw actions cost ~5.4 ms whatever the pixel count. Candidate sources (research areas 1 and 6):
  - shadow-map rendering (fixed shadow resolution);
  - the partial depth pre-pass (geometry drawn twice);
  - G-buffer splits;
  - tiny decal draws (the 2020 study noted weak decal culling);
  - per-NPC garment layers.
- Measured earlier: shadow FeatureToggles (Local 0.4-0.5 ms, Cascade 0.13-0.16, Distant 0.15) explain only a part of it.
- **Next:**
  - split the draw time by pass, with difference traces for the depth pre-pass, decals and crowd density;
  - name e12176 with a fog-off profiled trace.
- A tool bug was fixed on the way: the PowerShell variable `$b` was shadowing the `-B` parameter (names are case-insensitive), which blanked the B column.
## Render finding 5: the biggest game shader is the volumetric fog (profiled trace 18:24, fog held off via sweep -Hold)

The same spot and settings as the 17:42 baseline. `Developer/FeatureToggles/VolumetricFog=false` was held for the whole session (engine read-back false). Diff: data/sweeps/sweep-20261126-182024/shader-diff-baseline-vs-fogoff.md.

| Shader | fog on | fog off | role (inferred) |
|---|---:|---:|---|
| **cs e12176aac04188c2** | **2.35 ms** | **0** | fog integration, the #1 game shader; stalls: Wait, Not Selected, **Barrier** (groupshared sync) |
| cs 26a8ca4c56e93794 | 0.55 | 0.03 | fog (injection/lighting?) |
| ps 118cd4ab6347f731 | 0.31 | 0.08 | fog apply / composite |
| cs 3d3987c0ccb4730f | 0.21 | 0 | fog |
| cs 69db17d198c9591e | 0.22 | 0.09 | partly fog (Barrier stall) |

- **About 3.4 ms of shader time is fog.** Graphics-queue dispatches go from 9.66 to 5.28 ms, and draws from 9.64 to 8.55 ms (the fog-lit transparency and composite).
- The frame-time saving of fog off measured in the 9-district sweep was ~2.0 ms; the async overlap and the sampled estimate explain the gap.
- With finding 4: e12176 scales with pixels (0.26 at 25 % of the pixels), so the fog volume follows the screen (froxels per screen tile), not a fixed grid.
- **Fog is now the best-understood single target:** one shader, ~2.35 ms, limited by in-shader synchronisation rather than memory.
- **Fix route (research area 2):**
  - Dump the compute shaders at PSO creation (a device hook on the sdv_barrier D3D12 layer), and match e12176 by hash. Whether Nsight's shaderHash is the DXIL container hash is unknown; check it.
  - Analyse the DXIL with dxc.
  - Then build a replacement at PSO creation, either with fewer groupshared barriers or amortised over frames on top of the existing temporal reprojection. A FLIP check against the original.
- Note: the game ended right after every profiled multi-pass trace (3 of 3). There is no crash dump; Nsight closing it after collection is the likely cause.
## Render finding 6: the fog pipelines, named by live differential, and the fog shader's structure (sweep-20261126-184017)

**Method:**
- sdv_barrier `tally=1` counts dispatches and thread groups per compute pipeline (mapped to the DXIL digest at creation) every 5 s.
- `VolumetricFog` toggled live, false/true in ABBA blocks at Jig-Jig. tools/py/tally_diff.py lines the windows up with the blocks (45 s baseline, 40 s variant usable).
- 80 compute pipelines are dispatched at this spot.

| pipeline (DXIL digest) | DXIL | thread group | thread groups/s, fog on -> off |
|---|---|---|---|
| **fc405c27754935d21b91934ddc40c72b** | 25.9 KB | **4x4x4** (froxels) | **2,362,819 -> 305,305** |
| 9d88a9b7e9f2e3094fce8071cd6ee2c7 | 12.2 KB | 4x4x4 | 295,352 -> 38,163 |
| 15892d80f12c1f5e463328a3b52edda0 | 3.5 KB | 8x8x1 | 24,601 -> 3,180 |
| 775000caac454c5848a18d52cd13e6ca | 3.5 KB | 8x8x1 | 6,563 -> 848 |

- All four fall to the same 12.9 %. **Unknown:** whether part of each fog-off block still had fog (a delayed switch-off), or a reduced volume remains. Either way these four are the fog family.
- `fc405c` is by far the largest fog dispatch and the inferred match for Nsight's e12176. Nsight's shader hash is not the DXIL digest, so the match is by role and size, not by hash.
- The earlier static guess (815522407b65, 2x2x32) was wrong: its disassembly is a cube-map irradiance reduction (`sumCol`).

**fc405c disassembled (dxc -dumpbin; the disassembly stays outside the repo):**
- Resources: 6 cbuffers, 3 samplers, 11 SRVs.
  - SRVs: structured buffers (lights), two 2D-array textures (shadows), two 3D textures (the previous fog volume and noise, inferred), 2D textures.
  - UAVs: a **3D f32 UAV** (the froxel volume), a u32 counter buffer, and two r/w structured buffers (lists).
- Groupshared memory: `g` (4x6 floats of per-group data) and a flag `gDoBlur`.
- Flow:
  1. One thread fills `g` and clears `gDoBlur`, then **barrier 1** (GroupMemoryBarrierWithGroupSync).
  2. Threads load lights cooperatively (index = thread & 31, bounded by a cbuffer count) and loop over them (6 loops in the IR), sampling shadows and textures.
  3. Each thread stores its froxel to the 3D UAV (or zero).
  4. **Barrier 2** (GroupMemoryBarrierWithGroupSync).
  5. One thread reads `gDoBlur` and appends the group's packed coordinates (x | y<<12 | z<<24) to one of two lists through an atomic counter: "blur" vs "no blur". *Inferred:* 9d88a9 consumes these lists through indirect dispatch.

**Candidate flaw:**
- Barrier 2 makes all 64 threads of every froxel group wait for the slowest one (per-froxel light and shadow cost varies a lot), only so that one thread can read the final flag and do one append. That fits Nsight's "Barrier" stall on the top fog shader.
- **Output-preserving restructuring:** each thread sets `gDoBlur` with an atomic OR, then increments a groupshared done-counter with a memory fence but **no sync**. The thread that brings the counter to 64 does the append.
- Same froxel values and the same list contents; the order of appends across groups is already nondeterministic.
- Finished warps can retire instead of idling, which also helps latency hiding (Long Scoreboard dominates the other stalls).

**Next:**
1. Quantify the barrier share from Nsight's per-instruction hotspots (shader_profiler_hotspots, 9,304 rows in the 17:42 trace): the share of the fog shader's samples sitting at the BAR instruction is the gain ceiling.
2. Choose the build route: edit the DXIL IR and reassemble (dxa from the official DirectXShaderCompiler release), or decompile to HLSL and recompile with dxc. Then swap it in at CreateComputePipelineState, matched by digest.
3. Acceptance: pixel / FLIP comparison of the froxel volume and the final image, a frame-time A/B, and an in-game switch.
### Finding 6, continued: fog shader hotspots (17:42 profiled trace, shader_profiler_hotspots for e12176)

- **Identity:**
  - Nsight's e12176 has exactly **two** barrier hotspots, and fc405c has exactly two `GroupMemoryBarrierWithGroupSync` calls.
  - The static scan's earlier count of "3" included the `declare` line; dxil_scan.py is fixed.
  - Together with role and size, **e12176 = fc405c** is now well supported, still not by hash.
- **Where its samples sit** (39 intermediate-level hotspots, 219,895 of the shader's 446,970 samples):

| hotspot | share of listed | share of shader (scaled) | ~ms/frame of 2.35 | stalls |
|---|---:|---:|---:|---|
| end barrier (highest address) | 20.6 % | ~10 % | ~0.24 | Barrier, Miscellaneous |
| start barrier | 9.1 % | ~4.5 % | ~0.10 | Barrier |
| next | 8.0 % | ~3.9 % | | Not Selected, LG Throttle, MIO Throttle |
| ~10 more, each 2.8-4.8 % | | | | **LG Throttle** / Short and Long Scoreboard / Wait |

- **Gain ceiling of the barrier fix (last-thread-out append):** ~0.25 ms per frame, or less if the slowest threads stay the critical path. Real, but modest.
- **The larger pattern is LG Throttle,** the queue of local/global memory instructions: 27 buffer loads in the IR, inside the per-thread light loop. *Inferred:* every thread reads the same light records from a structured buffer.
- **Classic fix:** stage each 32-light batch into groupshared memory once per group (cooperative load, one barrier per batch), then read lights from LDS (shared memory). Output-identical, but it adds a sync per batch, so it must be measured.
- **Both fixes need a rebuilt shader.** The build route (IR edit + reassembly vs HLSL decompile + dxc) is the next decision.
### Shader rebuild route proven (round trip of the fog shader fc405c, 2026-11-26)

**Route:**
1. Disassemble: `dxc -dumpbin` gives the LLVM IR text.
2. Assemble: tools/dxil-asm/dxil_asm.cpp, built against the official DirectXShaderCompiler v1.9.2609 release (SHA-256 verified; kept in %USERPROFILE%\Tools, not in the repo). It calls `IDxcAssembler::AssembleToContainer`.
3. Validate and sign: `IDxcValidator::Validate(..., DxcValidatorFlags_InPlaceEdit)` from that release's dxil.dll.

**Round trip without any edit:**
- Assembled, **validated and signed**.
- The **PSV0 part is byte-identical** to the game's (the pipeline-state validation data the runtime checks against the root signature).
- Disassembling the rebuilt container gives **identical IR** (3,335 lines), apart from the shader-hash comment line.
- The DXIL bitcode differs by 60 bytes (writer metadata), and an extra STAT reflection part is added.

**So a modified fog shader can be built from edited IR** without reconstructing HLSL.

**Planned fix 1 (fog, last-thread-out), as an IR edit:**
- Add a groupshared i32 done-counter, zeroed by the same thread and before the same barrier 1 as `gDoBlur`.
- Turn the `gDoBlur` stores into `atomicrmw or`.
- After the froxel store: a TGSM fence (`dx.op.barrier` mode 8, no sync), then `atomicrmw add` on the counter. The thread that sees 63 reads `gDoBlur` and does the append (the group id is uniform, so the packed coordinates are the same).
- Barrier 2 and the thread-0 guard are removed.
- The UAV writes are unaffected: barrier 2 was a TGSM sync, not a UAV fence, and the consumer dispatch is separated by a ResourceBarrier.

**Planned swap with a live switch:**
- At CreateComputePipelineState for digest fc405c..., the plugin also creates the replacement PSO from shaders\replace\<digest>.dxil.
- A runtime switch makes the SetPipelineState detour bind the replacement instead of the original.
- Result: a live in-game A/B even though PSOs are immutable.

**Acceptance:**
- Froxel-volume comparison: a resource readback of the 3D UAV is planned; for now an image FLIP still/motion comparison.
- Frame-time A/B, Nsight hotspots before/after.
- Expected gain <= ~0.25 ms; the main value is proving the shader-replacement pipeline for the larger LG-throttle fix (lights staged into groupshared memory).
## Ninth outside review (of brief-update-3), points checked against code and data

- **Deferred-write safety (Alt+F4 / immediate Load), checked in the code:** a save is complete when the game's save call returns.
  - `DetourFinalise` runs on the game's own save thread. It waits for every compression job, then writes every chunk through the game's own stream (tell, entry push, write), then runs the original table write.
  - The worker threads only compress into memory; no background thread ever writes save data. A kill during the ~100 ms freeze behaves like vanilla.
- **Latent bug found while checking (fixed in sdv_savefix 0.3.1):**
  - A job whose compressed chunk failed our decode check was still written.
  - It was never observed (0 bad in 400+ chunks), but now a failed chunk is recompressed on the save thread and re-verified. If it still fails, it is written (the bytes come from the game's own compressor) and logged as an error.
- **VRAM, from our own logger** (sdv_vram, run 175821, owner settings, three crowded spots): local usage p50 **4,942 MB vs budget 5,017 MB (98.5 %)**, max 5,276 MB (**105 % of budget**), non-local 718 MB. The reviewer's warning holds: the game runs at or over the DXGI budget.
  - Native-resolution (no-upscaler) runs will raise it further, so every such run reports VRAM vs budget, and results taken over budget are flagged.
- **Shader replacement:**
  - CachedPSO is already cleared on the replacement desc (pCachedBlob = nullptr).
  - The claim that `dxc -dumpbin` IR cannot be assembled back is disproved by the round trip (IDxcAssembler + validator sign, identical IR).
  - Replacement bytecode is prebuilt offline and read from disk once at PSO creation (no compile at runtime).
- **Nsight shaderHash is a driver-side identifier** (reviewer, inferred). Our live-toggle tally plus hotspot structure (two barrier hotspots = two barriers) remains the mapping method; a Graphics Capture is the fallback for passes without a switch.
- **Per-shader cost estimate:**
  - Agreed that sample share x action time is biased by overlap and occupancy.
  - From now on cross-trace comparisons use absolute samples per frame. The ranking inside a trace keeps using shares and stall reasons.
  - Per-action durations exist, but actions are not attributed to shaders in the MCP data. That mapping is an open item.
- **Barriers:** the NVIDIA driver defers barrier work until a consumer (reviewer, inferred), which is consistent with our coalescing result. Barrier mode 2 will target global UAV barriers (pResource = null) between independent dispatches, not read-to-read transitions.
- **Owner instruction:** from now on measurement runs use **no upscaler** (native 3440x1440) as the honest baseline for engine fixes.
## Render finding 7: shadows are the biggest single GPU system (~4.7 ms of GPU work), decals are small (draw-split series)

**Setup:** GPU Traces without the profiler at Jig-Jig, owner settings (DLSS Quality; measured before the no-upscaler rule), each with one hold for the whole session (engine read-back). tools/py/trace_kinds.py, per-action GPU durations per frame.

| GPU work per frame | baseline (12:28) | shadows off: Cascade + Local + Distant (18:53) | DynamicDecals off (18:57) |
|---|---:|---:|---:|
| draws | 9.35 ms (803) | **6.85 ms (-2.50; 668 draws)** | 9.08 (-0.27; 816) |
| compute, graphics queue | 7.69 ms (116) | 6.61 (-1.08; 96) | 7.61 (-0.08) |
| async compute | 2.14 ms | 1.37 (-0.78) | 2.06 (-0.08) |
| copies | 0.73 ms (139) | 0.53 (-0.20; 120) | 0.69 (-0.04) |
| DLSS kernels | 4.22 ms | 4.11 | 4.12 |
| **total** | 24.30 ms | **19.62 (-4.67)** | 23.74 (-0.56) |

- **Shadows ≈ 4.7 ms of GPU work per frame:**
  - ~135 draw actions (shadow-map rendering);
  - ~20 graphics-queue dispatches (*inferred:* shadow filtering / masks);
  - ~0.8 ms of async compute;
  - ~19 copies.
- That is about half of the 5.4 ms of geometry-bound draw work in finding 4, and the largest system named so far (fog ≈ 2-3.4 ms).
- **Decals ≈ 0.3-0.6 ms,** near the cross-session spread (each trace is its own session; decals-off doubles as a rough noise reference, ~0.5 ms).
- **Conflict to resolve:**
  - The 9-district frame-time sweep measured the single toggles at Local 0.48, Cascade 0.13 and Distant 0.15 ms, about 0.8 ms together.
  - *Possible reasons:* the shared shadow pipeline (atlas setup, filtering) only drops when all three are off; or GPU action sums vs frame time with overlap.
  - **Next:** a live frame-time A/B with all three off together (one session, ABBA, no upscaler).
- **What this opens (review 10, idea 4):** shadow-map caching / amortisation of static far cascades and static local lights, done from the command-list layer once the shadow passes are identified. A large project, now with a measured prize.
## Fog fix 1 in the game: the first replaced game shader runs; no visible change, no measurable gain (sweep-20261126-190503)

**Setup:** native 3440x1440, **no upscaler** (ResolutionScaling Off, read back from the runtime list). Three crowded spots, 4 passes ABBA. Baseline = the game's fog shader; variant = the fog-fix-1 PSO bound by sdv_barrier's live swap (`SdvShaderSwap`, engine read-back 1 each time).

**Honest baseline at these spots without an upscaler:** 34.3 / 41.3 / 36.6 fps (24-29 ms), GPU 98-99 % busy, ~80 W.

**Pipeline proof:**
- The driver created the replacement PSO from our validated, signed DXIL (`CreateComputePipelineState hr=0`).
- The switch was applied 3 times. No crash, no hitch; VRAM identical (5,243 / 4,959 / 5,148 MB).

**Frame time:**

| spot | saved ms (median) | per pass | 95 % CI | verdict |
|---|---|---|---|---|
| 1 | 0.06 | 0.10, 0.01, 0.37, -0.12 | [-0.42, 0.24] | noise |
| 2 | -0.07 | -0.01, -0.25, -0.13, 0.09 | [-0.16, 0.31] | noise |
| 3 | 0.07 | 0.08, 0.00, 0.35, 0.06 | [-0.37, 0.12] | noise |

**Image:**
- The FLIP of the pairs (0.08-0.15) is higher than the DLSS-Quality noise reference (0.04-0.09). But that reference used a different anti-aliasing path, so it is not comparable.
- The difference map (tools/py/shot_diffmap.py) shows the differences only on animated content (hologram, video billboards, the two NPCs) and on thin edges everywhere (TAA jitter). The open air where the fog sits does not differ.
- Signed mean change (-0.45, -0.31, -0.04) levels.
- **Visually unchanged.** A proper native noise reference (a no-op variant at native) will be added to the method.

**Conclusion:**
- Removing the end-of-group barrier saves no measurable time. The sample-share estimate (~0.24 ms) overstated it, as review 9 warned.
- **What is proven is the route:** dump -> disassemble -> edit IR -> assemble + validate + sign -> live PSO swap in game -> A/B. Every later shader fix uses it.
- **The fog's real cost is elsewhere:** the LG-throttle light loads, or less work overall (amortisation). The next fog step needs a profiled trace with the swap on, to see where the samples moved.

The plugin is set back to inert for the owner's play (barrier.enable removed) after this run.
## Memory census: where the ~5 GB of VRAM goes (sdv_barrier census=1, sweep-20261126-191909, native, three crowded spots)

**Hooks:** 10 of 10 attached: CreateCommittedResource / CreatePlacedResource / CreateHeap (+ the v4/v8/v10 forms), and the Release that resources and heaps share. 4 snapshots, 30 s apart, all stable.
- About 20,600 live resources.
- Committed resources: ~3.6 GB.
- Heaps: 90, **1,945 MB**, holding **3,003 MB of placed resources**.
- Creation calls over the session: CreateCommittedResource1 19,979; CreatePlacedResource 216,943 (heavy churn of transient and streamed resources); CreateHeap / Heap1 113.
- **The engine already aliases memory heavily:** in 69 of 90 heaps the placed resources add up to more than the heap.

**Latest snapshot, DEFAULT heap (VRAM), by kind:**

| kind | resources | MB |
|---|---:|---:|
| texture, committed | 3,285 | 1,512 |
| rt+uav, placed | 88 | 958 (logical, aliased) |
| buffer, committed | 650 | 699 |
| rt, placed | 48 | 472 (logical) |
| buffer uav, committed | 49 | 463 |
| tex uav, placed | 64 | 414 (logical) |
| depth, placed | 14 | 401 (logical) |
| buffer, placed | 3,827 | 352 |
| rt, committed | 104 | 293 |
| texture, placed (streamed) | 12,179 | 287 |
| tex uav, committed | 15 | 248 |

Plus 255 MB of upload buffers (system memory).

**Render targets / UAV textures by format:**
- R11G11B10_FLOAT **785 MB** (71);
- R16G16B16A16_FLOAT **441 MB** (16);
- R8G8B8A8 (sRGB + UNORM) 636 MB;
- R16_TYPELESS 222 MB (depth-like);
- R32_TYPELESS 128 MB;
- D32S8 121 MB;
- the rest small.

**Textures:** all block-compressed: BC4 555 MB, BC1-sRGB 341, BC7-sRGB 263, BC5 224, BC7 139, BC1 112, BC3 73.

**Verdicts on review 11's memory ideas:**
- **Aliasing frame graph: rejected as a lever.** The engine already aliases (3.0 GB logical in 1.94 GB of heaps).
- **Precision downcasting: small.** The HDR targets already use R11G11B10_FLOAT. Only 441 MB is 64-bit RGBA16F, and those 16 targets are likely history / motion / alpha-carrying. Per-target checking would be needed, for at most ~220 MB.
- **Texture residency / mip clamping:** textures are ~1.8 GB of BC data. A per-asset mip bias for background assets could recover some, but it is a visual trade by definition.
- **The census itself is now a tool:** it can flag VRAM over budget per run.
### Fog fix 1, image check against a native noise reference

- **The reference:** the census run (sweep-20261126-191909) used the Bloom placebo plan at native without an upscaler. Its baseline/variant shot pairs cannot differ except by scene motion and TAA.
- **Placebo FLIP:** 0.132 / 0.075 / 0.151.
- **Fog fix 1 FLIP:** 0.092 / 0.078 / 0.148, **within the noise floor at all three spots.**
- Together with the difference map: fog fix 1 leaves the image perceptually unchanged.
### Fog shader fc405c, light loop read in the IR: already scalarised by the engine (checks research ideas 1 and "wave scalarisation")

- **The light loop** (IR labels 2309-2326):
  - It reads the cluster's light list from a buffer (t34, index = cluster<<6 | 1 + i, so up to 63 lights per cluster).
  - It takes `WaveReadLaneFirst` of the light index and processes only the lanes whose index equals it, peeling the rest.
  - That is the wave-scalarisation technique (Drobot 2017). **CDPR already does it.**
- **Inside the body the light index is wave-uniform.** The light record (t35, ~100 bytes) is read with 11 `bufferLoad` calls at offsets 0..96. Each can return at most 4 components, so there is little left to coalesce.
- Earlier in the shader, the group tests lights cooperatively (thread & 31 picks a light, against the group data in `g`, also with WaveReadLaneFirst at IR line 1448).
- **Verdict:**
  - The fog shader is not carrying an obvious flaw. Its cost is the work itself: froxels x lights x shadow samples.
  - The lossless ideas left (software-pipelining the loads, thread-group reshaping) are small and uncertain.
  - A large fog gain needs less work per frame (a lower froxel count, or temporal amortisation), which changes the output and needs FLIP-in-motion acceptance.
  - Fog moves down the list; shadows and the draw stream stay on top.
## Render finding 8: shadows cost 0.4-1.0 ms of FRAME TIME, not 4.7 ms (all-three-off live A/B, native, sweep-20261126-193114)

**Setup:** CascadeShadows + LocalShadows + DistantShadows toggled together (new `multi` plan kind, engine read-back false+false+false). Native 3440x1440, no upscaler. ABBA, 4 passes, 3 crowded spots.

**Every block right after a switch contains a 64-200 ms transition hitch** (the engine reconfigures). Those blocks are excluded below; the comparison is between clean blocks only.

| spot | clean baseline blocks (ms) | clean shadows-off blocks (ms) | saved |
|---|---|---|---|
| Jig-Jig | 29.43, 29.62, 29.66, 29.77, 29.78 | 28.28, 29.13 | **~0.95 ms** |
| Arasaka | 24.81, 24.92, 24.74 | 24.41, 24.40 | **~0.42 ms** |
| Kabuki | 27.84, 28.00, 27.52 | 26.84, 27.06 | **~0.84 ms** |

- **This corrects finding 7.** The 4.67 ms there was a sum of per-action GPU durations. Actions overlap in time (the sum of all actions exceeds the frame time), so summed workload is not frame time. Review 9 and the shadow research both warned of this.
- It agrees with the 9-district single-toggle results (Local 0.48 + Cascade 0.13 + Distant 0.15 ≈ 0.8 ms).
- **Method rule from now on:** summed action time only names and ranks work. A saving is only what a frame-time A/B in clean blocks shows.
- **Consequence:** even removing shadows entirely gains under 1 ms, so caching or amortising them can gain only a fraction of that. Shadow caching is dropped as a project.
- **Dispatch tally in this run** (282 s on, 116 s off): pipelines that vanish with shadows are 01e82ae0... (55 dispatches/s) and five small ones. The largest drops are 390a0b... / a62107... (1.35 M -> 0.16 M thread groups/s).
- The run's sweep-report failed (division by zero on the `multi` kind); the numbers above come from sweep.txt directly. Report-tool fix pending.
## Crowd stutter 1: the slow frames are CPU-bound, and the main thread is waiting on jobs (sweep-20261126-195719)

**Setup:** crowd density High, three crowded spots, GPU load lightened (DLSS Ultra Performance, as a probe) so CPU stalls show. sdv_stall dumps every frame over 21 ms; PresentMon is on.

**PresentMon (tools/py/slow_frames.py, 51,879 in-world frames, median 17.0 ms): 4.25 % of frames are >= 21 ms.**

| per frame (mean) | normal | slow | diff |
|---|---:|---:|---:|
| frame time | 13.57 | 23.82 | +10.26 |
| GPU busy | 12.43 | 13.96 | +1.53 |
| **GPU wait (idle, waiting for the CPU)** | 1.33 | **9.21** | +7.88 |
| CPU busy | 13.06 | 23.00 | +9.94 |

- 0 % of the slow frames are GPU-bound.
- 2,087 frames at 21-30 ms, 90 at 30-50 ms, 28 over 50 ms.

**Stall sampler (400 dumps, 4,256 main-thread samples):**
- In slow frames the main thread is mostly **waiting**: QueryPerformanceCounter 25.6 %, ZwYieldExecution 23.2 %, PeekMessageW 9.7 %, ZwDelayExecution 3 % of the top-of-stack samples.
- 86 % of the samples are inside fn#1883184116 (rva 0x26d9a0), the job-wait spin loop already seen in the autosave work, called from fn#464065332 / fn#137435884.
- CPU cycles in the slow frames: job threads (redDispatcher#) 434,921 Mcyc vs main thread 30,803 Mcyc.
- **Reading:** the frame is late because a job group the main thread waits for finishes late. The main thread itself is not the bottleneck.
- **Next:** which jobs. sdv_stall 0.2.1 gets `workers_after_ms` (worker stacks used to be sampled only in frames older than 35 ms). Capture again with 18 ms.
## Crowd stutter 2: the job threads are busy streaming resources, and ~42 % of that job is zero-filling a 1 MiB scratch buffer (sweep-20261126-201422)

**Capture 2:** the same setup, with sdv_stall 0.2.1 sampling worker threads from 18 ms. 343 dumps of 21-32 ms frames; 4,235 busy worker samples (tools/stall-report.ps1 -MinMs 21 -MaxMs 32 -SummaryOnly; stall-summary-21-32ms.md).

**Where the samples are:**
- **Main thread:** 42 % of the samples wait in the job-wait loop under fn#765864632 (rva 0x69c788), 9 % under fn#137435884, 8 % under fn#488773460.
- **Workers:** 91 % of the busy samples are on redDispatcher threads.
  - **Top of stack: fn#742131191 (rva 0x1969f10), 23.6 %.** Its code is `rep stosb`: the CRT memset's large-block path.
  - Its call chain: 0x1969f10 < 0x7b2368 < 0x7b1ea8 < 0x2732d0 (the job worker loop).
  - 4,160 samples have 0x7b1ea8 on the stack, split as: 0x7b2368 42 %, 0x20624c0 27 %, 0x22d69e0 12 % (the codec region), 0x2062660 10 %.

**Decompiled (Ghidra targets-only passes 9-11; output outside the repo):**
- **0x7b1ea8 is the resource loader's job.** It reads the ResourceLoaderThrottler budgets (Stream / Trickle / StreamingOcclusion / Unlimited / Flood thread counts), takes up to 3 queued tasks per run, and hands each a scratch `DataBuffer`.
- **The scratch buffer:**
  - It is taken from a small pool (0x7b2318: a plain pop, **no zeroing**).
  - When the pool is empty it is created by 0x7b2368: allocate `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` (1,048,576 bytes), then **memset the whole allocation to 0**, then fill the DataBuffer fields.
  - Releasing it frees it through the allocator (descriptor at 0x3059ff8, "DataBuffer").
- **The task (0x20624c0):**
  - It asserts that the scratch buffer is >= the chunk's compressed size.
  - It reads that many bytes from the file into the buffer, then decompresses from it.
  - It only reads back what it just wrote.
- **So the zero-fill is dead work.** It writes 1 MiB (256 fresh pages) per allocation for a buffer that is used as a read target.
- **Why the option is not the lever:** lowering `DedicatedDecompressionMemoryBytes` would trip the task's size assert (a fatal error) on large chunks. The 2021 "AIO" ini pack raises it to 10 MiB, which makes this 10x worse.

**Fix C (sdv_loadfix 0.1):**
- Detour 0x7b2368 (hash 2711165267) with the same function minus the memset: allocate (hash 2454462298), same four DataBuffer fields, descriptor by hash 2817790321.
- Checked against the function's machine code instruction by instruction.
- Observe mode counts and times the original; the fix is switchable at runtime for an in-session A/B.
- **Open until measured:** how much of the slow frames this removes. The main thread waits on frame jobs, and the loader competes with them for the same threads.
## Crowd stutter 3: corrections. The zero-fill is a loading / travel cost; standing stutter has no hot spot (sweep-20261126-203337)

**sdv_loadfix observe counters over one session (1,239 s):**

| phase | DataBuffer creations | per call | CPU |
|---|---:|---:|---|
| launch + save load + travel (before the first measured block) | **740,533** | 254 us | **188.7 s of thread time** |
| standing in the world, fix off (604 s) | 2,920 (4.8/s) | 53 us | 0.03 % of one core |
| standing in the world, fix on (398 s) | 1,149 (2.9/s) | **1.1 us** | ~0 |

- **Correction to "crowd stutter 2":** the 400 slow-frame dumps came from the whole session. Only 11 of them fall inside the standing blocks; the other 389 are from hop travel between spots.
  - The memset share (23.6 % of busy worker samples) describes **travel**, not standing in a crowd.
- **Fix C works as designed** (254 us -> 1.1 us per buffer; all four addresses resolved; switched live; no crash).
- **Standing still it changes nothing,** as the counters predict: p99 22.3 vs 22.5, 18.0 vs 17.8, 20.4 vs 20.5 ms; medians within 0.25 ms.
- **Standing stutter:** frames over 21 ms are rare in standing blocks (11 in 324 s). In those, the main thread waits under fn#765864632, and the workers show no dominant function. No flaw found there. At crowd High the frame is simply CPU-limited at Arasaka and Kabuki (GPU 71 % / 84 % busy at the probe resolution).
- **Where fix C should matter: loading and travelling,** with ~600 buffer creations per second and about one core-equivalent spent zero-filling.
  - Test running: 4 launches (fix off / on / on / off from game start), each 11.3 km of measured hops at 40 m/s (traverse5), hitch counts and p99 per hop, plus the save-load time of each launch.
- **Method rule added:** stall dumps must be filtered by the run's block windows before they are attributed to a scenario.
## Fix C (loader scratch buffer without zero-fill): travel A/B, no measurable effect on smoothness (series 20:57-21:32)

**Setup:** four launches (observe / fix / fix / observe from game start), each 11.3 km of measured hops at 40 m/s (traverse5). Crowd High, GPU load lightened (probe).

| | fix off (2 launches) | fix on (2 launches) |
|---|---|---|
| mean of hop p99 | 22.31 / 22.29 ms | 21.57 / 22.48 ms |
| frames > 50 ms | 4 + 9 | 6 + 7 |
| frames > 100 ms | 2 + 2 | 2 + 2 |
| save load time | 6.3 / 6.6 s | 6.5 / 6.6 s |
| buffer creations, CPU in them | 724,782 calls, 174.1 s | 5,157,766 calls, 4.6 s |

- **The fix removes the waste: 174 s -> 4.6 s of thread time per session.** With cheap buffers the loader's job simply iterates ~7x more often: it is a polling loop.
- **Nothing the player sees changes:** p99, hitch counts, worst frames and load time are all within launch-to-launch spread.
- **Reading:** the job threads were not what the frame was waiting on. The zero-fill burned otherwise-idle core time.
- **Kept as a correct, harmless fix** (less CPU work and heat while loading and travelling). It is not turned on in the owner's game, because it has no measured benefit; plugin left inert.
- **The remaining travel hitches are repeatable world events:** every launch has a ~113 ms frame on the first hop (to Jig-Jig) and a ~145-154 ms frame on the Badlands hop.
- **Negative result number 9.**
## Correction: the worst travel frames are autosaves, not "world events" (travel series + probes, 21:40-22:11)

**Retraction.** The fix C section above says the remaining >100 ms travel hitches are "repeatable world events". They are the engine's periodic autosave. In all four launches of the series the worst frame sits 28-60 ms before `sav.dat` is written:

| launch | hitch 1 | hitch 2 | seconds between the two saves |
|---|---|---|---|
| sweep-20261126-205720 | 111.4 ms | 146.7 ms | 300.1 |
| sweep-20261126-210612 | 111.8 ms | 149.1 ms | 300.2 |
| sweep-20261126-211500 | 115.1 ms | 158.9 ms | 300.2 |
| sweep-20261126-212349 | 113.6 ms | 143.2 ms | 300.2 |

- These are with autosave fixes A + B on (the play configuration). The first save is ~5.0 MB, the second ~5.3 MB.
- The 50-93 ms frames (2-7 per launch) do recur at the same route positions (Eden Plaza hop ~80 ms, Badlands hop ~70 ms): those are the real streaming hitches. No stack samples of them yet.

**Autosave timer, what the probes show** (`sweep.ps1 -SaveRequestAt`, traverse7, times after entering the world):

| run | change | saves landed at | reading |
|---|---|---|---|
| sweep-20261126-214058 | `RequestCheckpoint()` at +130 s, `RequestForcedCheckpoint()` at +190 s | +68.5, +130.2, +190.2, +370.0 | both requests save while V moves; neither moves the periodic save |
| sweep-20261126-215941 | same, plus `SaveConfig/AutoSavePeriod = 3600` set at +37 s (engine reads back 3600) | +68.3, +129.8, +189.9, +369.7 | the periodic save ignores the option once the session runs |

- **Hypothesis falsified:** "ask for the save early and the 300 s timer restarts". It does not.
- **Hypothesis falsified:** "the period option is live". Setting it at runtime changes nothing in that session.
- Each requested save costs a freeze like the periodic one (125-132 ms here).

**Decompiled (Ghidra, targets found with `tools/py/xref_global.py`: string -> registration -> readers of the value field):**
- Option objects: `AutoSavePeriod` at rva 0x3c0a390 (default 300, range 0-3600), `AutoSavePeriodOnLock` 0x3c0a3e0 (30, 10-120), `CheckpointSavePeriod` 0x3c19bb0 (60, 0-3600), `AutoSaveDistanceThreshold` 0x3c0a430. The value is at +0x30.
- fn#1923485705 (after a save): `timer(+0x70) = max(timer, AutoSavePeriod)`, counts the save, stores V's position as the last-save position. fn#2411008168 does the same with `AutoSavePeriodOnLock`.
- fn#3212004295 (new request): compares V's distance from the last-save position with the threshold; after two saves without moving, the request is flagged (this is why a normal request does nothing when V stands).
- fn#1804802315 (executes a pending request): a request without flag bit 0 is dropped when `now - last save < CheckpointSavePeriod`. The option is read at that moment, so it is live by construction.
- Not found yet: the function that advances the timer.

**Probe 3** (sweep-20261126-222139): `SaveConfig/CheckpointSavePeriod = 150` set at +37 s, `RequestCheckpoint()` at +130 s, `RequestForcedCheckpoint()` at +320 s. Saves landed at **+349.8 s and +649.9 s only** (two save streams in the sdv_savefix log; nothing was written at +68, +130, +320 or +370).

- As the code predicts, the normal request at +130 s was dropped (inside the 150 s window), and the engine's own +370 s save did not happen.
- Not predicted: the forced request at +320.0 s was held for 30.2 s and executed at +350.2 s. That is the on-lock retry (`AutoSavePeriodOnLock` = 30): something locked saving at that moment. Which system held the lock is unknown.
- The save after it came 300.1 s later, so this save re-armed the periodic timer, which the requested saves of probes 1 and 2 did not.
- **Flaw in this run:** the wait at each stop was also changed (15 s -> 30 s), so V was still standing at the start when the first periodic save was due (+68 s). The missing first save cannot be attributed to the option alone. Probe 4 repeats it with the original 15 s.

**More of the mechanism (decompiled, same method):**
- `RequestCheckpoint()` (fn#2305958429) creates a request with flag 2. The executor (fn#1804802315, also reached from fn#2836601339) drops a request without flag bit 0 when `0 < last save time` and `now - last save < CheckpointSavePeriod`, then calls the autosave system's slot +0x58 (fn#2411008168): fail the request, `timer = max(timer, AutoSavePeriodOnLock)`.
- If the spacing check passes, the save is prepared and the lock check runs (fn at rva 0x14b6abc asks every game system through its vtable slot +0x170, `IsSavingLocked`). Locked -> the same +0x58 path, so a retry about 30 s later.
- The autosave system's own vtable (base rva 0x325d370, placed from `IsSavingLocked` at +0x170): `OnWorldAttached` and `OnGamePrepared` set `timer = max(timer, AutoSavePeriod)`; `OnBeforeGameSave` sets `timer = 0`; `OnAfterGameSave` completes the request, sets `timer = max(timer, AutoSavePeriod)`, counts the save and stores V's position.
- **Open contradiction:** read as a countdown, those callbacks say every save re-arms 300 s. Probes 1 and 2 show requested saves at +130 s and +190 s followed by the periodic save at +370 s, 300 s after the first one. So `+0x70` is not (only) the countdown to the periodic save. The update function registered by slot +0x108 has not been read yet; until it is, no fix is built on this.

**Hypothesis falsified (third):** "a forced request always saves at once". It can be held by a save lock.

**Status of the idea (move the timed autosave to a moment where its freeze cannot be seen):** not built. A scheduler draft exists in the working tree only; it was written against the `AutoSavePeriod` lever that probe 2 ruled out and must be rewritten once the timer is understood.

## Dense-combat test, first run: no combat was created (sweep-20261127-025539)

**Setup:** three crowded spots, the owner's play settings at that moment (DLSS Balanced, crowd Medium, fog Medium), 2 calm + 6 "combat" windows of 10 s each, stack sampler on (threshold 40 ms).

- **The test failed at its own premise.** The wanted-level request was queued without error at all three spots, but the read-back shows heat 0 and "not chasing" in every window. No police response was triggered, so there is no combat data.
- The request is built as `SetWantedLevel` with `m_wantedLevel` and queued on the PreventionSystem. Why it has no effect is not known yet; the request path has to be re-read in the decompiled scripts before another launch.
- **Unexplained, to be checked without the sampler:** at Jig-Jig Street every window (calm ones included) has p50 24.8 ms but p95 47 ms, with 27-28 frames over 33 ms per 10 s. The other two spots are flat (p95 23-24 ms). Earlier Jig-Jig runs did not show this; the sampler's own cost or the settings difference cannot be excluded.
- **Launcher bug found:** PresentMon's stop command printed a warning on stderr and ended `sweep.ps1` before its cleanup. Results were copied and the sampler disarmed by hand. Not fixed yet.

**Second run** (sweep-20261127-123219): the request now reads back as `Heat_4 (4)` and carries the quest fields (`m_forceIgnoreSecurityAreas`, `m_forcePlayerPositionAsLastCrimePoint`). Heat was still 0 and "not chasing" 3 s later at all three spots, so the test skipped the combat windows (`no_effect` rows).
- The enum value is not the cause.
- Reading the PreventionSystem's private fields from CET as `ps.m_<name>` returns nil for every field, so this diagnostic did not work. Next step: Codeware reflection plus the public getters `IsSystemEnabled()` / `IsSystemLocked()`.
- The Jig-Jig Street anomaly of the first run did not recur (calm p95 24.6 ms, with the stack sampler on), so the sampler was not its cause.
- The launcher's cleanup fix worked: results copied, sampler and VRAM log disarmed, exit 0.

**Third run** (sweep-20261127-124127), from an older save where V is free-roaming (no main-quest objective active; the earlier save sat inside a Phantom Liberty finale mission):
- `IsSystemEnabled()` = true and `IsSystemLocked()` = false before every request. The police system is on and not locked by a quest, so the "mission lock" explanation is ruled out.
- Heat still 0 and "not chasing" 3 s after the request at all three spots.
- The Codeware reflection read failed for every private field, and the diagnostic cut its own error message to the script path, so the reason is not recorded. The heat cap (`m_maxHeatLevel` with `m_defaultHeatLevels` false), the remaining candidate in `ChangeHeatStage`, is still unread.
- Calm windows at the three spots: p50 23.4-24.7 ms, p99 25.2-27.0 ms, no frame over 33 ms.

## A recorded play session at native resolution with FSR 3 frame generation (data/play/play-20261127-134123)

Recorders were passive (PresentMon, GPU log, the in-game VRAM log); the owner played. Settings: native 3440x1440 (upscaling off), FSR 3 frame generation on, crowd High, textures High, fog Medium, V-Sync off, borderless window. 16.7 min recorded, 15.3 min of play.

- **Rendered frames: 21-23 fps** (the NVIDIA overlay's counter). **Shown frames: 45-48 per second** (PresentMon, generated frames included), so frame generation doubled a base of about 22 fps.
- **GPU at its limit the whole time:** 100 % busy, 79.5 W, power cap active in 97 % of samples, up to 81 C.
- **VRAM over budget for most of the session:** usage p50 6.18 GB, max 6.90 GB, against a DXGI budget of 4.8-4.9 GB (over budget in 80 % of samples). The budget is also lower than in earlier runs (5.1-5.2 GB): other processes were using video memory. Earlier, at DLSS Quality without frame generation, the game sat at 98.5 % of its budget.
- **Stutter:** 806 shown-frame gaps over 33.3 ms and 243 over 50 ms in 15 minutes (about 16 a minute), in every minute of play, with a burst in minute 13 (203 over 33 ms).
- The over-budget VRAM is the prime suspect for the stutter, because spilled allocations are read over PCIe. **Not proven:** the game was over budget most of the time, so stuttering and non-stuttering stretches cannot be compared.
- Windows composed the game only in the menu (first minute); during play it flipped directly, so the compositor is not involved.

## GPU power limit: the driver refuses changes on this laptop (2026-11-27)

- `nvidia-smi -pl 105`, run elevated (exit code 0), answered: "Changing power management limit is not supported in current scope". Nothing changed.
- Read-back before and after: default limit 80 W, maximum 105 W, **enforced limit 95 W** with the PC idle. Module power readings are all N/A.
- So the limit is owned by the laptop platform (Dynamic Boost and the vendor's power modes), not the driver's user setting.
- The enforced limit already rises to 95 W when the CPU is lightly loaded. In the recorded play session the GPU drew 79.5 W (p50) with the power cap active 97 % of the time, so the CPU's share of the common budget is what holds the GPU at 80 W in game.

**Second recorded session** (data/play/play-20261127-141210, 3.5 min of play): DLSS Balanced, crowd Medium, FSR 3 frame generation on, otherwise the same.

| | native, crowd High, FG (first session) | DLSS Balanced, crowd Medium, FG |
|---|---|---|
| frames shown per second | 48 | 83 |
| shown-frame interval p50 / p99 | 20.9 / 40.2 ms | 11.4 / 31.1 ms |
| gaps over 50 ms per minute of play | 16 | 11 (0 in minutes 2-3; bursts in minute 1, loading in, and minute 4) |
| VRAM usage / budget (p50) | 6.18 / 4.83 GB (128 %) | 5.30 / 4.94 GB (107 %) |
| GPU power p50 | 79.5 W | 89.2 W |

- With less CPU and GPU load, Dynamic Boost gave the GPU about 89 W instead of 80 W.
- **The drop in minute 4** (shown frames 32-40 per second for about 15 s): the GPU log shows utilisation falling to 32-61 % while frames took 25-31 ms, so the GPU was waiting on the game, not the other way round. VRAM usage peaked at the same time (5.68 GB against a 4.91 GB budget). A CPU-side or streaming stall, cause not identified.

## Four GPU crashes in a row with FSR 3 frame generation on (2026-11-27)

Every play session since 13:39 ended in a GPU crash, not a normal exit:
- RED4ext log of each session ends with the engine's own error: "Gpu Crash for unknown reasons!" (gpuApiDX12Error.cpp, line 42): the D3D12 device was lost.
- Windows System log: NVIDIA driver event 153 ("Error occurred on GPUID: 100") 2-3 times at each of 13:58, 14:10, 14:17 and 14:28, matching the four session ends. One such event in the rest of the week (11-26 01:20).

| session start | settings | ended | in what |
|---|---|---|---|
| 13:39 | native, crowd High, FSR 3 FG | 13:58 crash | gameplay, 41-48 frames shown/s |
| 14:07 | DLSS Balanced, crowd Medium, FSR 3 FG (not recorded) | 14:10 crash | unknown |
| 14:12 | DLSS Balanced, crowd Medium, FSR 3 FG | 14:17 crash | menu, ~255 frames/s |
| 14:23 | DLSS Balanced, crowd Medium, FSR 3 FG | 14:28 crash | pause menu, ~285 frames/s |

- In common: **FSR 3 frame generation on**, and the NVIDIA overlay on (its FrameView service was running). Neither was on in any earlier run; dozens of test launches without them never crashed.
- **Ruled out as the cause:** our VRAM log (off in the 14:07 session, which crashed too); our PresentMon recorder (off in the 14:07 session); GPU power (80 W in the first session, 89-97 W in the others, all crashed); the menu (the first crash was in gameplay).
- Not yet known which of the two is responsible. Next: one session with frame generation off and nothing else changed.
- The live monitor started at 14:24 printed nothing (PresentMon to stdout through the shell pipe); not investigated yet.
- **Fifth session** (14:31-14:33, data/play/play-20261127-143157): menus only, frame generation switched off in the menu, DLSS Performance. It ended normally: no engine GPU-crash message, no driver error. Too short to count as the frame-generation-off test.
- **Frame generation off** (14:35-14:40, data/play/play-20261127-143529; DLSS Performance, crowd Medium, overlay still on): 4.6 min, **ended normally**, no engine GPU-crash message, no driver error. Three of the four crashing sessions ended within 3-5 min, so this supports frame generation as the cause, but one session is not proof.
  - 50.7 frames shown per s (all rendered), interval p50 19.5 ms / p99 37.9 ms, 33 gaps over 50 ms in 3.5 min of play (9 a minute), VRAM 5.17 GB p50 against a 5.23 GB budget.
  - The owner reports it felt smoother than with frame generation, and a short hitch when opening the scanner (quickhack view). The scanner hitch is a target for the stack-sampler session.

## DLSS preset L at Ultra Performance (2026-11-27 23:45, data/play/play-20261127-234507)

Grass and leaves flickered at Ultra Performance with the game's own model (preset K). The NVIDIA App's per-game override (Graphics -> Cyberpunk 2077 -> DLSS Override - Model Presets -> Custom -> Super Resolution: Preset L) was set through UI Automation and read back. The game menu still says "Transformer"; the driver substitutes the preset.
- **Confirmed in game:** the NGX indicator read "Render Preset L" (owner, on screen; screenshots in data/play/preset-check-20261127-234455, indicator switched off afterwards, read back 0x0).
- **Session** (Ultra Performance + preset L, frame generation off, crowd Medium, 4.2 min of play, no crash): 56.3 frames per s, interval p50 17.2 ms / p99 33.1 ms, 33 gaps over 50 ms (8 a minute). GPU busy 14.1 ms of a 17.2 ms frame (80 %): the frame is now mostly limited by the CPU side. VRAM 5.00 GB p50 against a 5.23 GB budget.
- Against the last DLSS Performance session (preset K, frame generation off): 50.7 -> 56.3 frames per s, p99 37.9 -> 33.1 ms, gaps over 50 ms 9 -> 8 a minute. Preset L's own cost was not isolated (the DLSS mode changed too).
- The owner reports the foliage flicker is fixed and calls it one of the best-performing sessions they have had.
