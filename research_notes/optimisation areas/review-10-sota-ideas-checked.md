# Tenth outside review (2026-11-26 evening): "SOTA" ideas, checked against our measured data

The reviewer proposed five ideas. Each is checked here against our own disassembly and traces before any work is planned.

1. **Affine-monoid wave scan for the fog Z-integration, plus FP16 registers.**
   - **Premise does not hold for the 2.35 ms shader.** fc405c (= Nsight e12176) and 9d88a9 are per-froxel shaders in 4x4x4 groups: one 3D UAV store per thread, light and shadow loops, no Z-scan.
   - fc405c's barrier is the end-of-group sync for the blur-list append (finding 6), not an integration step.
   - The front-to-back march is most likely the small 8x8x1 shaders (15892d / 775000, ~150 IR instructions each), which are cheap. A wave-scan rewrite there saves little.
   - **The math is sound for an integration pass, but the proposed code is not:** `WaveReadLaneAt` takes a wave-uniform lane index, so a per-lane Hillis-Steele shuffle does not work. The legal form is T = WavePrefixProduct(t) (exclusive), then L = WavePrefixSum(T_excl * l), plus the inclusive term.
   - **FP16:** GA10x has no FP16 throughput advantage outside the tensor cores. Register savings depend on whether the driver packs half values, which is unknown. And it changes precision, so it is not output-identical.
   - **Next for this idea:** read the register count / occupancy limiter per shader (Nsight occupancy fields were null in our MCP queries) before assuming register pressure.
2. **Spatiotemporal blue noise + variance-adaptive compute (half or quarter rate in static regions).**
   - Plausible savings, but it **changes the output** (temporal reuse). The owner's bar is no visible compromise, so it is only a candidate behind FLIP-in-motion acceptance.
   - **The energy-bounded SSR early-out is the cleanest part:** skip rays whose Fresnel x (1 - roughness^2) < eps. It needs the SSR shader's DXIL first.
3. **Dispatch fusion (SPD-style) and a power-aware async scheduler.**
   - **Fusion is feasible** with our hooks once the chains are named. The dispatch tally (pipelines and thread groups) identifies runs of tiny dispatches.
   - **Moving work to the async queue from a hook stays infeasible for now** (cross-queue fences, state replay; earlier research).
4. **Shadow-map caching / amortisation, and solid-angle culling.**
   - The highest-leverage idea if shadows make up much of the 5.4 ms of draw work.
   - The held shadows-off trace from the draw-split series answers the size first (runs 184921 / 185414 / hair).
   - Caching shadow maps from the command-list layer needs the shadow passes identified and their render targets kept. That is a large project.
5. **Memoised serialisation for Stats' pre-save (O(dirty) instead of O(all)).**
   - **Byte identity is not automatic:** the RTTI serialiser assigns handle and id indices across the whole object graph (0x7b8d20 find-or-append ids), so a cached record's bytes can depend on global order.
   - Needs a study of what a record's bytes depend on before it can be claimed output-identical. Parked, behind the render work.

**Agreed and kept:**
- The "tiny neural network in a shader" route is not viable on GA106 / SM 6.6.
- Priority stays on the measured targets: fog fix 1 (A/B pending), shadow share of the draw work (series running), and dispatch chains via the tally.