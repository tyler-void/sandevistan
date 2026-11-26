# Roadmap: measured optimisation, not settings fiddling

Agreed with the user on 2026-11-26. The goal is for CP2077 2.5 to run smoothly at high settings with good crowd density on an RTX 3060 Laptop 6 GB at stock ~80 W, 3440x1440. The stretch goal is budgeted ray tracing on the same hardware. Frame generation is optional and never the fix.

Background and evidence: `reports/VRAM streaming and GPU utilization.md`, `docs/sweep-method.md`, `docs/findings.md`.

## The four pillars

The method is the one AI-systems autotuners use (TVM/Ansor, Triton autotune): search the config space with measured costs instead of hand-tuning.

1. **Tuning as optimisation.**
   - Each pass or knob gets three measured numbers: ms saved (sweep), MB of VRAM (VRAM logger), and visual cost (FLIP).
   - Choosing a config is a knapsack problem: maximise visual quality subject to frame time ≤ target and VRAM ≤ ~5.4 GB.
   - The output is a Pareto frontier of configs.
2. **Visual cost by perceptual metric.**
   - NVIDIA FLIP (NVlabs, BSD-3) scores each baseline/variant screenshot pair from the sweep.
   - The placebo pairs give FLIP's noise floor, because NPCs move between shots.
3. **Design of experiments.**
   - On/off knobs: fractional factorial designs, so ~16 runs separate ~15 knobs plus their main interactions.
   - Continuous knobs (shadow cascade ranges, RT clip radius, BLAS budget): Bayesian optimisation over the in-session A/B harness. Each evaluation takes ~25 s; expect 20–40 evaluations per night.
4. **Control theory for feel.**
   - Hitches are a scheduling problem: bursts of streaming or BLAS work landing in one frame. Rate-limit them.
   - The adaptive feature director is a feedback controller with hysteresis that switches live-safe engine options by context: night/day, driving/walking, indoor/outdoor. It is dynamic resolution scaling for features instead of pixels.

## Order of work (each step earns the next with a measurement)

1. Render-pass cost map: FeatureToggles × 3 passes. **Running.**
2. FLIP scoring of the cost-map screenshots, giving the first ms-vs-visible-damage table.
3. VRAM logger: a read-only RED4ext plugin. It logs the DXGI budget against usage per frame, plus allocations through the engine's D3D12MA allocator (RED4ext.SDK maps it for 2.5; check the offsets against exe 3.0.88.46235 first).
4. PresentMon GPU-busy, after a one-time admin step to join "Performance Log Users".
5. Traversal test: per-frame teleport route, hitches and VRAM while moving. Built and mock-tested; not run on hardware yet.
6. VRAM diet: a targeted texture mip trim (WolvenKit/ArchiveXL), aimed only at the largest textures by VRAM share.
7. ~~Menu settings, DLSS model and DLSS level by relaunch A/B.~~ **Removed by the owner:**
   - DLSS, frame generation and menu-preset choices are the owner's own last-stage test, after the mod is done.
   - Our runs use the owner's settings (Transformer, Quality, crowd Medium) only as the fixed **before** baseline; they are never offered as a fix.
   - The DLSS series of 2026-11-26 is kept only as that baseline plus launch-drift data.
   - (Still true: never change these live; a live DLSS change crashed the D3D12 device.)
8. Optimiser: knapsack/Pareto over the measured table, then Bayesian optimisation of continuous engine knobs.
9. Budgeted RT: BLAS cache budget, local-light clip radius, refit counts, one RT feature with DLSS RR. Pay for it with the raster passes that cost invisible ms.
10. Adaptive feature director: a CET controller that only uses engine options proven live-safe.

## Rules that came out of the measurements
- Engine `Developer/FeatureToggles` switch live and safely (validated 2026-11-26, engine readback confirmed).
- Menu settings changed from script don't reach the renderer, and applying DLSS live in-world crashed the device. Measure them by relaunch only.
- Ignore the "VRAM budget" placebo tweaks: `memory_pool_budgets.csv` (1.x) and Ultra+ VRAM tiers, which only change streaming limits.

## Engine audit: find the engine's own problems
These use only the current toolkit.
- **A. Hitch forensics.** Find where the 311 ms worst frames come from. Line up every spike with VRAM budget and usage (VRAM logger), GPU idle vs busy (PresentMon), and the timing of streaming and BLAS work. Each stall gets a cause, not a guess.
- **B. VRAM creep.** Reproduce the community-reported growth since 2.0: cycle menu, map and inventory on a timer, logging VRAM. If it grows, the allocator hook (RED4ext + the game's D3D12MA) shows which category never comes back.
- **C. Script hot-path profiler.** A RED4ext plugin that counts and times script function calls per frame, to find game scripts that do wasted per-frame work (UI controllers polling, per-tick queries). Fixes are redscript `@wrapMethod` patches, measured before and after.
- **D. Wasted GPU work.** Passes that cost ms but change nothing visible (ms above noise with FLIP at placebo level), per location and time of day. The fix is a context-aware director that turns them off only where they contribute nothing.
