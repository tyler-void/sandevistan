# Shadow pipeline of CP2077: what is known (research agent, 2026-11-26)

**Main source:** CDPR's SIGGRAPH 2021 talk, "Shadows Optimizations in Cyberpunk 2077" (Dybisz, Witanowski), DOI 10.1145/3450623.3464679. Read in full from the Wayback copy. It describes 1.x; nothing public covers 2.x changes.

Labels: [doc] documented, [anec] anecdote, [inf] inferred, [dump] our GameOptions dump.

## Pipeline
- **Sun/moon:** up to 4 cascades plus 4 distant levels [doc].
  - Cascades are rendered every frame for near and dynamic objects. **No cascade caching** is described [doc].
  - Culling per cascade is against a convex shape of up to 8 planes, the main view's occlusion buffer, and distant level 0 used as an occluder from the light's view [doc].
  - **The cascade texture's memory is aliased with HUD / post-process passes** [doc]. So the cascade contents do not survive a frame, and caching from outside would need its own memory first [inf].
  - Time-of-day visibility bake (12 times of day) drops casters that are fully in shadow [doc]. `Rendering/DistantShadowsUseTodVis = false` looks like its switch for distant shadows [inf, untested].
- **Distant shadows:** refreshed "every few seconds", spread over frames under a per-frame budget [doc].
  - The batch limits match `DistantShadowsMaxBatchSize` (500) / `MaxTrianglesPerBatch` (400000) [inf].
  - They also feed reflection probes and GI [doc].
- **Local shadows:** a fixed number of maps per frame; updates are throttled per platform; **static / dynamic slices** (static meshes cached) [doc].
  - Character shadow meshes switch dynamically (`EntityVisualController/ShadowMeshSwitchDistanceSquared = 16`, inferred).
  - 1.0 (Pesce): 5 variance shadow maps per frame at 512/256; the sun shadow is resolved to a screen-space buffer before lighting.
- **Menu settings -> engine values:** unknown; no public mapping exists.
- **`CascadesHeuristicForceRefresh`, `TimeShiftCooldownTime`:** meaning unknown [inf from names only].

## Modders (Ultra+, Better Cascade Shadows)
- They raise quality, not speed: longer cascade ranges, **lower** MinMeshSize, bigger distant batches. Each key's liveness is unproven.
- **Cost-reduction direction (unmeasured anywhere):** raise `CascadesHeuristicMinMeshSizeInCascade1..3`, and lower the distant batch limits.

## Ways to cut cost from outside
1. **Option tuning** (caster size per cascade, batch budgets). Easy; a guess of 0.2-1 ms; risk: small casters losing shadows at mid distance.
2. **A lower update rate for cascades 2-3.** Hard from D3D12: copy and restore the aliased slice (~0.1 ms per 2k slice), and freeze that cascade's light matrix in the constant buffers (needs the CB layout). Moving casters lag.
3. **Static/dynamic split for sun cascades** (as UE5 VSM does). Very hard: it needs per-draw classification in the engine's collector (a RED4ext hook).
4. **Screen-size-aware caster culling** through a RED4ext hook on the existing heuristic (Ghidra + address DB).
5. **`CascadeFitToWorstCase` flip** (tighter fitting, risk of shimmer). Gain unknown.

## Why all-off ~4.7 ms GPU vs single toggles < 0.5 ms each
- **Summed workload time overcounts** when the shadow raster overlaps async compute. Compare frame durations instead.
- **Shared and interacting work:** the screen-space sun resolve survives while cascade or distant is on; distant level 0 is the cascade occluder (turning distant off alone may raise cascade cost); lighting may switch to a no-shadow variant only when all are off.
- **Amortised work** varies per frame (3-frame traces are a small sample).
- **Clocks:** our traces used `--set-gpu-clocks unaltered`, so the "locked to base" inflation does not apply.
- **The running all-three-off frame-time A/B (native, ABBA) is the deciding measurement.**