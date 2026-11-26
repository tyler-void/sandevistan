# In-session cost sweep: method

Goal: find where each frame's time goes on this machine (RTX 3060 Laptop 6 GB at stock ~80 W, i7-11800H, 3440x1440, DLSS Quality) at the user's own settings. Tuning toward "high settings + good crowd density" should start from measured costs, not guesses.

## How a run works
1. `tools/sweep.ps1` waits for the presence gate: 10 min idle, no HALT, no other game. It backs up `UserSettings.json`, holds the display on, starts the GPU logger, and launches the game.
2. The CET mod (`src/autobench/sweep.lua`, mode `sweep`) loads the chosen save. It uses the real Load-menu calls from the decompiled 2.5 scripts: `OnSavesForLoadReady` gives the save list, and the save is loaded by its list index through `LoadModdedSave` (modded save) or `LoadSaveInGame`.
3. Once `PlayerPuppet.OnGameAttached` fires, it waits 30 s for streaming and crowds to settle. It pins the game time on every block (`TimeSystem.SetGameTimeBySeconds`), then goes through the plan:
   - For each variant: a **baseline block, then a variant block**, each with settle time plus 8 s of measurement. Frame times come from the CET `onUpdate` delta, i.e. every frame.
   - The run makes 3 passes. Even passes go in reverse order.
   - Pass 1 holds each state for a screenshot.
4. **Mechanisms:**
   - `toggle`: `GameOptions.SetBool("Developer/FeatureToggles", <pass>, false)`, which switches a render pass off live.
   - `setting`: `UserSettings.GetVar(group, var):SetIndex/SetValue` plus `ConfirmChanges`, the same path the settings menu uses.
   - `HasVar` is checked first, because `GetVar` on an unregistered var asserts and crashes the game.
5. **Readback:** every block records the value the engine actually holds, in the `actual` column. A variant whose readback doesn't change is reported **NOT APPLIED**, never as a free win.
6. **Cleanup:** the game is closed, and `UserSettings.json` restored from the backup.

## How results are judged (`tools/sweep-report.ps1`)
- **Paired deltas:** variant minus the baseline right before it, which cancels slow drift from NPCs, traffic and weather. The report shows the median over passes.
- **Placebos:** variants that set a value the option already has. Their spread is the noise floor.
  - **REAL** means |median| > max(3 × placebo SD, 0.3 ms) with the same sign in every pass.
- **GPU load:** utilisation and board power per block come from `nvidia-smi` at 1 s intervals.
  - ~99 % utilisation at baseline means GPU-bound, so CPU-side work (crowds) is free until the GPU frees up.
  - Utilisation falling below that while the frame time stays put means the bottleneck moved to the CPU.

## Validated offline (2026-11-26)
- A Lua dry run with a mocked engine checked the state machine: the toggles really flip and restore, invalid values and unregistered vars are skipped up front, and the final state equals the original.
- A mock with slow drift (baseline SD 1.2 ms) plus random noise checked the statistics. The report recovered injected costs of 3.0 / 1.0 ms as 3.13 / 1.13 ms. It labelled a 0.15 ms effect "below noise" and flagged the placebo.

## Known limits
- The frame time is the engine's frame delta, not the GPU-busy time. PresentMon needs admin rights or membership in "Performance Log Users", which this account doesn't have yet.
- GPU-bound vs CPU-bound is therefore inferred from GPU utilisation.
- Weather can't be pinned (`WeatherSystem` only exposes getters in scripts), so rain intensity is recorded per block instead.
- A render pass switched off through FeatureToggles shows what that pass **costs**; it is not a setting to ship. Visual impact has to be judged from the screenshots.
