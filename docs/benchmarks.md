# Benchmark log

The built-in benchmark (Settings → Run Benchmark) is ~64 s and fully GPU-bound on this rig.

Common to all runs unless noted:
- 3440x1440 borderless, DLSS Super Resolution with the Transformer model, sharpness 0.
- No RT, no frame generation, Reflex on, V-Sync off, no fps cap, Textures High.
- Laptop on AC with the High performance power plan. Driver 610.88, game 2.5.

Columns:
- `1% / 0.1%`: fps at the 99th / 99.9th percentile frame time, from `frames.csv` via `tools/bench-report.ps1`.
- `GPU W` / `Core` / `VRAM`: averages (VRAM: max) during the run, from `tools/gpu-logger.ps1`.
- `PS mode`: PredatorSense `CurrentOperationMode` / `CurrentFanMode` (see [findings.md](findings.md#reading-predatorsense-state)).

| # | Run folder | What changed | PS mode | Avg | 1% | 0.1% | Stutters | GPU W | Core MHz | VRAM clk | VRAM used |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `2026-11-25_20-54-14` | Vanilla baseline: every advanced option High, DLSS Quality | 1 / 0 (stock) | 43.4 | 35.9 | 34.3 | 0 | ~80–84* | – | 6820* | – |
| 2 | `2026-11-25_21-07-00` | PredatorSense → higher-power mode (game settings same as #1) | 5 / 1 | 48.6 | 40.9 | 39.5 | 0 | 89.7 (max 94.9) | 1525 | 7180 | 5.9 GB |
| 3 | `2026-11-25_21-19-48` | 9 settings High → Medium (see findings) + CET 1.38.1 + perf_lab | 1 / 0 (stock)** | **54.1** | **46.0** | **44.5** | 0 | 79.6 (max 83.1) | 1363 | 6820 | 5.9 GB |

| 4 | `2026-11-25_21-24-47` | Run 3's settings + PredatorSense higher-power mode again | high (VRAM 7180)*** | **59.5** | **50.3** | **45.0** | 1 | 90.0 (max 102.6) | 1532 | 7180 | 5.9 GB |

| 5 | `2026-11-25_21-51-49` | **Visual-fix pass** (shadows and vol-fog back to High, cascade range Medium, distant shadows Low, grain off, motion blur Low, Reflex on). First **autobench** run | stock | **49.6** | **40.2** | **37.0** | 0 | 79.7 | 1349 | 6788 | 5.9 GB |

From run 5 on, runs are made hands-free with `tools/autobench.ps1`, and every run is also recorded in `data/autobench-runs.csv`.

\* Run 1 was not logged. These figures come from a live sample taken right after it, in the same mode.
\*\* PredatorSense had switched back to stock before run 3. Compare #3 with #1, which used the same power mode.
\*\*\* The registry read stock (1 / 0) right after runs 2 and 4, although the GPU log proves the higher-power mode was on during both. Trust the GPU log: VRAM at **7180 MHz** and ~90 W means the higher-power mode; **6820 MHz** and ~80 W means stock.

## Takeaways

- **Visual-fix pass (#3 → #5, both stock): −8% avg (54.1 → 49.6).** That's the price of sharp shadows and smoke. Target: win it back with changes that don't show.
- **Settings + power mode together (#1 → #4): 43.4 → 59.5 avg (+37%), 1% lows 35.9 → 50.3 (+40%).**
- **Power mode on top of the new settings (#3 → #4): +10% avg.** That matches the +12% from #1 → #2.
- **Run 4 had one hitch:** a 38.1 ms frame at ~74% through the run (median 16.7 ms), plus one 31 ms frame. Only 2 of 3821 frames exceed 1.5x the median. Runs 1–3 had none, with run 3's worst at 22.6 ms. It pulls the 0.1% low (45.0) well below the 1% low (50.3). Watch whether it repeats at the same point.
- **Settings (#1 → #3, both stock power): +25% avg, +28% 1% lows.** CET's overhead is included and can't be separated out. It should be negligible because the benchmark is GPU-bound.
- **PredatorSense mode (#1 → #2, same settings): +12% avg.** The GPU goes from ~80 W to ~90 W, and VRAM is overclocked to 7180 MHz.
- **Frame pacing is clean in every run:** zero frames over 2x the median frame time, and the 0.1% lows sit close to the 1% lows.
- **VRAM is pinned near 5.9 of 6 GB regardless of settings.** The game fills its texture budget.

## Status when paused (2026-11-25 ~22:05)

- **autobench works up to the post-load prompt.** After loading, the benchmark waits for "PRESS [Space] TO CONTINUE" (`skip_loading` = Space). The Settings menu's `run_benchmark` key is **B**; pressing it caused the "Run Benchmark?" popup the user saw.
- `tools/autobench.ps1` now presses Space every 3 s, from `benchmark_started` until the run folder appears (the folder only appears after continuing). It sends only when the game window is in the foreground. **This step is not yet tested live.**
- The A/B batch B0–B5 (engine toggles with `-Shots`) was stopped at B0 and never ran. Re-run it once the Space step is verified.

## Ready-to-run batches (hands-free, ~3 min per run)

```powershell
# 1. verify the Space press + noise floor (5 runs, ~16 min)
& tools\autobench-batch.ps1 -Name noise -Repeats 5

# 2. DLSS model: does 2.5's "Transformer2" (DLSS 4.5) cost RTX 30 cards 14-24%? (9 runs, ~29 min)
#    UserSettings DLSS_BackendPreset values: Transformer (current/default), Transformer2, Legacy (CNN)
& tools\autobench-batch.ps1 -Name dlss-model -Repeats 3 -Shots -Variants @(
    @{ Label = 'DLSS Transformer2'; Settings = @{ DLSS_BackendPreset = 'Transformer2' } },
    @{ Label = 'DLSS Legacy CNN';   Settings = @{ DLSS_BackendPreset = 'Legacy' } })

# 3. engine toggles from the stopped B-batch (18 runs, ~58 min)
& tools\autobench-batch.ps1 -Name toggles -Repeats 3 -Shots -Variants @(
    @{ Label = 'UseExperimentalVolFog off'; EngineOptions = @{ 'Rendering/UseExperimentalVolFog' = $false } },
    @{ Label = 'DistantVolFog off';         EngineOptions = @{ 'Developer/FeatureToggles/DistantVolFog' = $false } },
    @{ Label = 'SSPlanarReflection off';    EngineOptions = @{ 'Developer/FeatureToggles/ScreenSpacePlanarReflection' = $false } },
    @{ Label = 'DistantGI off';             EngineOptions = @{ 'Developer/FeatureToggles/DistantGI' = $false } },
    @{ Label = 'DistantFog off';            EngineOptions = @{ 'Developer/FeatureToggles/DistantFog' = $false } })
```

Offline finding: the game is currently on `Transformer` (DLSS 4 generation). 2.5 offers `Transformer2` as a separate choice, so it does **not** silently force the 4.5 model through the menu setting. Whether the driver overrides it is still unverified.

## Next runs

- [x] #4: run 3's settings + higher-power mode. Got 59.5
- [ ] #5: DLSS Quality → Balanced (higher-power mode)
- [ ] Repeat #4 once to see if the hitch at ~74% repeats, and how much runs vary from one to the next
- [ ] Engine knobs, one per run (see [findings.md](findings.md#candidate-engine-knobs-to-test))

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