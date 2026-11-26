---
name: cp2077-autobench
description: Run Cyberpunk 2077's built-in benchmark hands-free and measure a settings, engine-option or mod change yourself. It launches the game, benchmarks, quits and records. Use whenever a change in this repo needs verifying with numbers, an A/B is wanted, or the user asks to "test it yourself" — instead of asking the user to run the benchmark.
---

# Hands-free benchmark (sandevistan)

The user wants to stay hands-free. Verify changes with this pipeline instead of asking them to click through menus.

## Verified working flow (2026-11-26, fully hands-free, no input simulation)

1. **Main menu → Settings:** `menuEventDispatcher:SpawnEvent("OnSwitchToSettings")`. CET exposes script fields without the `m_` prefix.
2. **Mirror the real Run Benchmark button** (decompiled `settingsMain.script`): `CheckSettings()`, wait 2 s, then `RunGraphicsBenchmark()`.
3. **The native start always opens a system dialog** (`UI-Benchmark-RunBenchmarkConfirmation`). To confirm it, walk Codeware's `GameInstance.GetInkSystem():GetLayers()` widget trees, find the controller with `IsA("inkGenericSystemNotificationLogicController")`, and call its native `TriggerProceed()`. It is found on the first scan, in layer 3.
4. **Load Begone** (`skipPrompts`) passes "PRESS SPACE TO CONTINUE" by itself, even with the game in the background.
5. **Results screen** → `GetSystemRequestsHandler():ExitGame()`.

Requires CET, RED4ext, redscript, Codeware and Load Begone. **Never simulate keys:** the game runs in the background, so key presses do not reach it.

## How it works

1. `tools/autobench.ps1` applies any per-run changes, then arms the CET mod by writing `request.txt` into `<game>\bin\x64\plugins\cyber_engine_tweaks\mods\autobench\`. It starts `tools/gpu-logger.ps1` and launches `bin\x64\Cyberpunk2077.exe --launcher-skip -skipStartScreen`.
2. The `autobench` CET mod (source: `src/autobench/init.lua`) does nothing unless `request.txt` exists. When armed:
   - main menu (`SingleplayerMenuGameController.OnInitialize`)
   - spawns `OnSwitchToSettings`
   - `SettingsMainGameController.OnInitialize` calls `RunGraphicsBenchmark()`
   - `BenchmarkResultsGameController.OnInitialize` calls `GetSystemRequestsHandler():ExitGame()`
   - Each step is appended to `status.txt` in the mod folder.
3. The pipeline waits for a new `benchmarkResults\benchmark_*\summary.json`, waits for the game to quit (and kills it after 90 s if it doesn't), and cleans up:
   - removes `request.txt` and the temporary engine ini
   - restores `UserSettings.json` unless `-Keep` was given
4. It appends a row to `data/autobench-runs.csv` with avg / 1% / 0.1% / stutters, GPU W / core / VRAM clock / VRAM used, and power mode (VRAM clock ≥ 7000 MHz = Turbo).

## Commands

The script blocks for a few minutes, so run it in the background (`run_in_background`) and wait for the notification.

```powershell
# current state
& tools\autobench.ps1 -Label "current settings"

# menu settings for this run only (string_list / bool options; FG, V-Sync and DLSS mode are runtime-only)
& tools\autobench.ps1 -Label "SSR Low" -Settings @{ ScreenSpaceReflectionsQuality = 'Low' }

# engine options for this run only (keys must exist in data/gameoptions-2.5.txt)
& tools\autobench.ps1 -Label "no distant fog" -EngineOptions @{ 'Developer/FeatureToggles/DistantFog' = $false }

# keep the change afterwards
& tools\autobench.ps1 -Label "..." -Settings @{...} -Keep

# also save screenshots at fixed points of the fly-through (default 45/70/95 s after the run folder appears)
& tools\autobench.ps1 -Label "..." -EngineOptions @{...} -Shots
```

**Screenshots (`-Shots`):**
- They land in `logs\shots\<runId>\t045.jpg` etc. The fly-through is deterministic, so the same offset shows the same scene in every run. Open them with Read to compare a variant against its baseline.
- Each capture adds a small hitch. Compare `-Shots` runs only with other `-Shots` runs.

**Timing:** a full cycle takes ~3 minutes:
- launch → main menu ~15 s
- benchmark load ~35 s
- results ~2:20 after start
- the game quits ~10 s later

**Batch:** use `tools/autobench-batch.ps1`. It adds a baseline automatically and interleaves runs (A B A B ...). It then reports the median, min/max and spread per variant, with a "within noise" verdict against the baseline's own spread:

```powershell
# noise floor (do this first on any new setup / after a patch)
& tools\autobench-batch.ps1 -Name noise -Repeats 5
# A/B
& tools\autobench-batch.ps1 -Name distant-fog -Repeats 3 -Shots -Variants @(
    @{ Label = 'DistantFog off'; EngineOptions = @{ 'Developer/FeatureToggles/DistantFog' = $false } })
# re-print a finished batch without launching anything
& tools\autobench-batch.ps1 -ReportOnly -BatchId <id>
```

Each run also writes `data/runs/<runId>.json`: game build, driver, CET version, repo commit, and the menu settings in effect.

**Not yet verified live:** the automatic Space press at "PRESS SPACE TO CONTINUE" after the benchmark loads. Check the first run's log for `continue key: sent` followed by `run folder appeared`.

## Rules

- **Never run it while `Cyberpunk2077.exe` is already running.** The script refuses, because the user may be playing. Don't kill a game you didn't launch.
- **One change per run.** Runs vary a little from one to the next. Run the baseline and the variant back to back, and only trust differences larger than ~2%.
- **Power mode:** the user plays at stock PredatorSense power. If a row says `turbo`, it can't be compared with stock rows.
- **After a run:** add a row to `docs/benchmarks.md`, and update the README results table if it's a new best.
- **On failure:** read
  - `status.txt` in the autobench mod folder (last step reached)
  - `autobench.log` in the same folder
  - `<game>\bin\x64\plugins\cyber_engine_tweaks\cyber_engine_tweaks.log`

  Then check that nothing is left behind: no `zz_autobench.ini` in `<game>\engine\config\platform\pc\` and no `request.txt`.
- The benchmark measures a fixed fly-through. For gameplay feel (driving, crowds), also look at the perf_lab HUD numbers the user reports.
