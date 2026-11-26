# Algorithms and graphics maths for our measured bottlenecks: research agent report (2026-11-26)

Labels: [doc] peer-reviewed or vendor-documented, [meas] measured by others, [inf] inferred. The ms figures are estimates until our own A/B.

## What CDPR has published (narrows what is left)
- **Dybisz and Witanowski, "Shadows Optimizations in Cyberpunk 2077" (SIGGRAPH 2021 Talks)** [doc; the agent could read only snippets, the PDF returns 403 to automated fetches. Read it manually.] https://history.siggraph.org/wp-content/uploads/2022/06/2021-Talks-Dybisz_Shadows-Optimizations-in-Cyberpunk-2077.pdf
  - Local-light shadow maps are split into **static and dynamic slices** (static meshes are cached).
  - A **per-frame update budget per platform** limits how much is re-rendered.
  - Sun/moon shadow draws are skipped per mesh by **hour** (baked global-shadow visibility).
  - CSM for the sun, with nearby dynamic objects drawn every frame.
- The same author lists "render graph memory management" as his work. Our census confirms the aliasing (3.0 GB placed in 1.94 GB of heaps).

## Per bottleneck
1. **Shadows (~4.7 ms)**
   - **Far-cascade update amortisation / scrolling caches** (Insomniac 2012, CryEngine cached cascades) [doc].
     - Perceptual, lossy for moving casters at 50-100 m.
     - Feasibility is high only through engine knobs, low from the D3D12 layer (it cannot tell static draws from dynamic ones).
     - Estimate 0.5-1.2 ms [inf].
   - **Caster culling by receiver mask / projected area** (Bittner I3D 2011: 3x fewer casters) [doc]. Low from the layer, medium through a RED4ext threshold.
   - **Null pixel shader for opaque shadow PSOs.** Exact, high feasibility, saving unknown: check first whether shadow PSOs carry a PS [inf].
2. **Geometry-bound draws (~5.4 ms)**
   - **GPU-driven culling + multi-draw** (Haar/Aaltonen 2015, Wihlidal 2016) [doc]. Low from outside: it needs bounds and vertex semantics.
   - **PSO-sorted replay** of the intercepted stream. Exact only for depth-tested, unblended passes; medium-low; no public example from outside a shipped game [inf].
   - **Dropping zero-work draws and duplicate binds.** Exact, cheap to test [inf].
3. **Fog (~2-3.4 ms)**
   - NVIDIA's definitions: LG Throttle = the L1 queue for local/global memory operations is full -> fewer and wider memory operations. Long Scoreboard -> move hot data to shared memory, hide latency with ILP [doc].
   - **IR transforms on the shader we already swap, bit-exact if the accumulation order is kept:**
     - stage the group's light list in groupshared memory (0.5-1.5 ms) [inf];
     - coalesce scalar loads into wide loads (0.2-0.6 ms) [inf];
     - software-pipeline the light loop;
     - scalarise with wave intrinsics (Drobot 2017) [doc].
   - **Temporal amortisation of the froxel volume** (Frostbite 2015) is lossy; check first whether the engine already reprojects.
4. **Occupancy / bubbles**
   - **Register-pressure transforms at IR level are unreliable:** the driver allocates registers after DXIL.
   - 12 % SM idle is about 2.9 ms of bubbles. Removing redundant UAV barriers between independent dispatches and keeping tiny dispatches adjacent is exact [inf].
   - Async pairing by unit throughput (NVIDIA) [doc]; migration between queues from the layer is low-medium and would be novel.
   - Thread-group reshaping (metadata + rescaled Dispatch): exact with remapped ids, to be measured.
5. **VRAM**
   - **SetResidencyPriority on intercepted heaps** [doc]: exact, high feasibility, targets p99.
   - Format downcasts where alpha is unused: lossy, medium.
   - Sampler feedback streaming: supported on Ampere (FL 12_2), but very low from outside.
6. **Crowd CPU / autosave**
   - Animation and AI LOD by significance (Epic's Animation Budget Allocator) [doc], through TweakDB / engine options first.
   - **Defer autosave to an idle moment** (redscript hook on the request): exact, medium-high.

## Agent's ranked top 5
1. Fog light-loop memory restructuring in DXIL.
2. Shadow amortisation through the engine's own knobs.
3. Redundant-work removal in the layer.
4. Crowd animation / AI LOD.
5. Residency priorities + a census-guided audit.

**Never done from outside a shipped DX12 game, per the agent's search:** live DXIL rewriting for performance; PSO-sorted replay; async-queue migration.