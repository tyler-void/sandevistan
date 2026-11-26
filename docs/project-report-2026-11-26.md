# sandevistan: project report since the start (2026-11-25 to 2026-11-26 evening)

Written for outside review. Self-contained, no private data.
"Measured" = backed by logs in the repo. "Inferred" = a reading of measurements. Every number has a run id or a file in data/ or docs/findings.md.

**Hardware:** RTX 3060 Laptop 6 GB (Ampere GA106) at stock ~80 W, i7-11800H, 32 GB, 3440x1440 monitor on HDMI (fixed 100 / 60 / 50 Hz, no VRR from the NVIDIA GPU). Game: Cyberpunk 2077 2.5.

## 0. The honest answer first (given to the owner on 2026-11-26, corrected by the last measurement)

**Yes, on this laptop DLSS is needed to get 60 fps in crowded areas. Engine fixes alone will not get there.**

The numbers that decide it (crowded spots, owner settings, stock 80 W, measured):

| Mode | fps |
|---|---|
| Native, no upscaler | 34-41 |
| DLSS Transformer Quality (what the owner plays) | ~45 |
| DLSS Transformer Balanced | ~53 |
| DLSS CNN Balanced | ~60 |

- **Native to 60 fps means cutting 8-12 ms from a 24-29 ms frame.** Everything measured as fixable from outside the engine adds up to about 1-3 ms, and that is optimistic.
  - The rest is work the game genuinely does.
  - The code read so far is already well engineered: the fog shader, and the shadow system per CDPR's own SIGGRAPH 2021 talk.
- **Correction since that answer was given.** It listed "shadows about 4.7 ms, geometry about 5.4 ms, fog 2-3 ms".
  - Those were sums of GPU job durations. Jobs overlap in time, so the sums do not add up to frame time.
  - The frame-time A/B run afterwards shows: **all shadows off saves only 0.4-1.0 ms** (finding 8).
  - Fog off saves about 2.0 ms (9-district sweep).
  - So the fixable pool is smaller than even that answer implied.
- **The realistic best case:** our fixes help close the gap between Transformer Balanced (53 fps) and 60. They do not replace the upscaler.

**Will it feel smooth?**
- **Today:**
  - The autosave hitch is smaller, and an in-game page switches the fixes.
  - CNN Balanced averages ~60 fps.
  - Transformer Balanced averages ~53 fps with a sharper image.
- **Still rough either way:** the slowest 1 % of frames sit at 21-25 ms in crowds. That is a CPU-side stutter, not yet attacked, and DLSS does not fix it.
- **Never followed up from day one:** the monitor gets no variable refresh from the NVIDIA GPU over HDMI. Any frame rate between 50 and 65 fps on a fixed 100 Hz screen tears (V-Sync off) or judders (V-Sync on), whatever the average.
  - The monitor offers a 50 Hz mode. A locked 50 fps, at 50 Hz or as half of 100 Hz, is evenly paced.
  - At Transformer Quality the game is ~2 ms short of holding 50 fps. A 2 ms gap is in reach of engine work; the 8-12 ms gap to native 60 is not.
  - The owner rejected a 48-50 fps target earlier. It is listed again here only as an owner decision, with the new facts.

## 1. What was done, in order

**Day 1 (2026-11-25):**
- Baseline with the built-in benchmark: 43.4 fps average at all-High, DLSS Quality, stock power.
- Settings pass: 9 settings High -> Medium = 54.1 fps (+25 %). PredatorSense higher-power mode = +12 % (the owner does not play in it: fan noise).
- The owner saw pixelated shadows and fog, so shadows and fog resolution went back to High. Image quality over fps.
- Audit of a popular ini "optimisation" pack against the engine's own option dump (see section 3).
- Tooling: hands-free benchmark (autobench), GPU logger, safe settings writer, the option atlas (1,537 engine options classified), frameworks installed (CET, RED4ext and the rest).

**Day 2 night (2026-11-26):**
- A hands-free in-world harness (sweep) that teleports / hop-travels V between districts and A/B-tests engine switches in one session (ABBA blocks, placebo noise floor).
- Cost map over 9 districts: fog 2.0 ms, SSR 1.4, GI 0.8, SSAO 0.6. Stable across districts.
- Hitch forensics: hitches are rare and are not VRAM. The worst regular hitch is the autosave (~180 ms every 5 minutes).
- Script profiler plugin: game scripts are not on the frame's critical path.
- VRAM logger plugin; no menu VRAM creep.

**Day 2 daytime:**
- Autosave dissected with our stack sampler + vtable hooks + targeted Ghidra decompilation. Two engine flaws found, fixed in a RED4ext plugin, validated (section 2).
- DLSS model / mode series, later ruled by the owner to be "not a result": baseline data only.
- First Nsight GPU traces; DLSS preset mapping (the menu's "Transformer2" is preset J).
- NVIDIA App rewrote the owner's settings to a low preset. Detected, restored, its auto-optimise switched off (UI Automation), guards added.

**Day 2 evening:**
- Profiled GPU traces (shader profiler). A D3D12 interception layer inside the game: all 77 command-list methods, pipeline creation, resource creation.
- Shader pipeline: dump all 634 compute shaders -> disassemble -> edit IR -> assemble + validate + sign -> live swap in game. Proven end to end with the fog shader.
- Barrier coalescing, fog fix 1, memory census, shadow A/B. All measured; none gave a frame-time gain (section 3).
- Python analysis tools through uv; FLIP image comparison.
- Git history cleaned of a leaked machine name; pre-commit privacy hook.

## 2. What worked (measured gains)

| Change | Result | Evidence |
|---|---|---|
| Menu settings High -> Medium (9 settings), built-in benchmark | 43.4 -> 54.1 fps (+25 %); partly given back for image quality | docs/benchmarks.md runs 1, 3, 5 |
| PredatorSense higher-power mode | +12 %; not used by the owner (fans) | runs 2, 4 |
| **Autosave fix A** (crowd system: sorted-array inserts by memmove instead of ~0.9 M deep copies) | -15 to -19 ms per save; saved data byte-identical | sweep-20261126-140711 |
| **Autosave fix B** (save chunks compressed on 6 threads with the game's own LZ4, written in order) | -20 to -30 ms per save; 276/276 chunks identical in shadow mode; the game loads the saves | 135816, 140128, 140446 |
| **A + B, standing still** | 135-150 -> 97-104 ms | 141116 |
| **A + B, 10 min of saves while travelling** | median 178 -> 132 ms (-26 %), worst 220 -> 155 ms, 0 bad saves | 154219 vs 155603 |

The fixes are on in the owner's game (sdv_savefix 0.3.1), with switches at Settings -> Sandevistan.

**Infrastructure that works and is reusable** (no fps by itself):
- The hands-free harness, with presence gate and watchdog.
- The D3D12 hook layer.
- Shader dump / edit / sign / live swap.
- Per-pipeline dispatch tally, and the memory census.
- The stall sampler with symbolisation, and save-file tools.
- Nsight MCP queries, and FLIP image checks.

## 3. What gained nothing (placebo, or measured as noise)

| Tried | Result | Evidence |
|---|---|---|
| "General AIO Optimization" ini pack (Nexus) | not installed after audit: of 36 lines, 1 dead, 6 no-ops, the rest mostly remove streaming time limits or lower distances | docs/audits |
| "VRAM budget" ini tweaks | placebo: they only change streaming limits | findings |
| Texture High -> Medium | frees ~1 GB of VRAM; same hitches at the same places | sweep 060435 |
| DLSS "Transformer2" vs "Transformer" | identical speed (preset J vs K) | NGX indicator runs |
| Crowd density, engine options, as autosave levers | no useful effect on the save freeze | 103051 |
| D3D12 barrier coalescing (sdv_barrier) | 0.04-0.15 ms, noise; only 6.2 % of barrier calls are mergeable | 175821 |
| Fog fix 1 (remove the end-of-group wait in the fog shader) | -0.07 to +0.07 ms, noise; image unchanged | 190503 |
| Shadow caching idea | dropped: all shadows OFF saves only 0.4-1.0 ms | 193114 |
| Memory aliasing / format downcasting ideas | no room: the engine already aliases (3.0 GB in 1.94 GB of heaps); HDR targets already 32-bit | 191909 |
| Decals off | ~0.3-0.6 ms of GPU work, near noise | 185414 |

## 4. What I got wrong (corrected in the repo)

- **"37 % of barrier calls are back to back":** wrong. The trace analysis dropped the events between them. In-game count: 6.2 %.
- **"Shadows are a 4.7 ms prize":** wrong as frame time. Summed GPU action time overlaps. Real: 0.4-1.0 ms.
- **"The fog shader's end barrier costs ~0.24 ms":** an estimate from sample shares. Real: nothing measurable.
- **"Stats pre-save is a compression":** wrong. It is the generic RTTI serialiser.
- **The static-scan fog candidate (2x2x32 shader):** wrong. It is a cube-map reduction.
- **Presenting "CNN Balanced reaches 60 fps" as an achievement:** a settings result, not engine work. The owner corrected this (rule 12).
- **Process incidents:** a settings script crash left DLSS Balanced set for minutes; a leaked machine name was pushed and later removed from history; two tool bugs from PowerShell name collisions.

## 5. Outside suggestions: verdicts

**Done:**
- ABBA block order, noise floor from placebos, CI only at n>=4, clock-normalised deltas (reviews 4-5).
- Autosave Gantt through vtable hooks; fix the autosave first (reviews 4, 6).
- DLSS preset naming through the NGX indicator (review 8).
- Shader replacement at PSO creation (reviews 7, 9), including clearing CachedPSO and offline-built bytecode.
- Low-resolution probe to split pixel-bound from fixed cost (review 8, "720p CPU probe"); done as a 33 % render-scale trace diff.
- Deferred-write safety check (review 9): saves complete synchronously. A latent bug was found and fixed (0.3.1).
- Memory census at resource creation (review 11).
- Measure without an upscaler (owner).

**En route:**
- **Crowd CPU stutter (p99 21-25 ms)** by stall sampling, the same method as the autosave. The next main task.
- **Engine-option tests with image checks:** shadow-caster size per cascade (`CascadesHeuristicMinMeshSize*`), depth pre-pass factors, distant-shadow batch budgets. Each gain is expected to be small (<= 1 ms in total, per finding 8).
- **Dense-combat test** (built from decompiled scripts, not yet run).
- **Barrier mode 2:** only global UAV barriers between independent dispatches (review 9). Expected to be small.
- **SetResidencyPriority on heaps** (algorithm research): cheap, targets p99 when VRAM is over budget.
- **SSR energy-bounded early-out** (review 10): needs the SSR shader identified by the tally first.
- **DLSS preset check at Ultra Performance** (review 9): explains the 4.1 -> 6.3 ms rise. Low priority.

**Rejected, with the reason:**
- **Affine-monoid wave scan for fog (review 10):** the 2.35 ms shader has no depth scan; it is per-froxel. The proposed `WaveReadLaneAt` code is also invalid (the lane index must be uniform).
- **Wave scalarisation / staging lights in shared memory (review 9, research):** the engine already does it (`WaveReadLaneFirst` peeling loop, cooperative culling).
- **FP16 everywhere (review 10):** no throughput gain on Ampere outside the tensor cores; it changes precision.
- **Memory-aliasing frame graph, precision downcasting (review 11):** the engine already aliases; the HDR targets are already R11G11B10.
- **Shadow-map caching from the D3D12 layer (review 10, research):** the prize is under 1 ms; the cascade memory is aliased with other passes; it needs the constant-buffer layout.
- **Power-aware async scheduler, moving dispatches between queues (review 10):** needs cross-queue fences and state replay, and has no measured prize.
- **Tiny neural networks in shaders (review 10's own warning):** agreed, not viable.
- **gpu-unlock:** a Linux kernel module with no gaming effect by its own README; the Windows route is an unvetted kernel driver next to Vanguard.
- **Leaked engine source:** stolen code. It would make the project unpublishable, and it is malware bait.
- **Undervolt / kernel-level tuning tools:** out of scope with Vanguard.

**Parked (lossy, or large with an unproven prize):**
- Temporal amortisation of fog, and STBN adaptive compute (change the output; need FLIP-in-motion acceptance).
- Dispatch fusion of tiny compute chains (overlap means the prize is unproven).
- Memoised save serialisation (byte identity is not automatic).
- Per-asset mip clamping (a visual trade).
- Budgeted ray tracing: on this hardware RT cannot hold 60 fps; it stays a last-stage experiment.

## 6. Own vertical research (shadows, algorithms)

- **CDPR, "Shadows Optimizations in Cyberpunk 2077" (SIGGRAPH 2021):**
  - up to 4 cascades + 4 distant levels;
  - cascades rendered every frame, with their memory aliased with HUD / post passes;
  - distant shadows amortised over frames under a budget;
  - local shadows with static/dynamic slices and a per-frame update budget;
  - time-of-day visibility baking.
  - So the system is already heavily optimised. research_notes/optimisation areas/shadow-pipeline-known-2026-11-26.md
- **Our measurement:** shadows cost 0.4-1.0 ms of frame time at native (finding 8).
- **Algorithms survey per bottleneck:** research_notes/optimisation areas/algorithms-for-bottlenecks-2026-11-26.md.
  - Its top item (fog light-loop restructuring) is ruled out by reading the IR.
  - Its remaining items are in "en route" above.
- **Not found in public sources as done from outside a shipped DX12 game:** live DXIL rewriting for performance (we did it today), PSO-sorted command replay, async-queue migration.

## 7. Where a frame goes (owner settings, crowded street)

- **GPU frame at DLSS Quality:** ~22 ms. **Native:** 24-29 ms. GPU 98-99 % busy at ~80 W. VRAM at 98.5 % of budget (peaks at 105 %).
- **By frame-time A/B (the only additive numbers):**
  - fog ~2.0 ms;
  - SSR ~1.4 ms;
  - GI ~0.8 ms;
  - all shadows 0.4-1.0 ms;
  - SSAO ~0.6 ms;
  - the DLSS pass 4-6 ms;
  - the rest is geometry, lighting and post.
- **Stall picture:** most heavy shaders wait on memory; DLSS is math-bound; ~70 tiny compute jobs per frame.
- **CPU:** crowd High adds ~1 ms mean and ~3 ms to the slowest 1 %.

## 8. Decisions for the owner

1. **Target:** keep "60 fps" (reachable only with DLSS Balanced-class modes), or aim for a locked, evenly paced 50 fps at Transformer Quality (needs ~2 ms)? The second is the one engine work can plausibly deliver.
2. **Display:** try the monitor's DisplayPort input for VRR (it hangs off the Intel side; whether the laptop's MUX mode routes it to the NVIDIA GPU is untested). VRR would make 45-60 fps feel smooth without any fps gain.
3. **Next work, in this order unless redirected:**
   1. crowd stutter (CPU);
   2. the combat test;
   3. the small engine-option shadow / pre-pass tests, with screenshots for the owner to judge.

## 9. Questions for a reviewer

1. Is there a sound way to turn Nsight GPU Trace data into additive per-pass frame-time costs when actions overlap (critical-path extraction), short of one A/B per pass?
2. Crowd stutter on REDengine 4: which systems are known to spike the main or render thread with NPC count (animation, software occlusion, spawn / despawn)?
3. With no VRR over HDMI 2.0 on NVIDIA: what is the best pacing setup for 45-55 fps on a fixed 100 / 50 Hz panel (half-refresh V-Sync, a driver frame cap, Reflex interplay)?
4. Anything in this report that reads as a result but is not backed by the listed evidence?
