# Optimisation areas for sandevistan: research agent report (2026-11-26 evening)

Labels: [M] our measurement, [D] documented by a vendor or developer, [A] anecdote, [H] inference. The full source list is in the agent run; the key URLs are inline.

## Public knowledge about the frame
- **There is no public 2.x frame breakdown.** The best is Angelo Pesce's 2020 RenderDoc study of 1.0, without RT or DLSS (http://c0de517e.blogspot.com/2020/12/hallucinations-re-rendering-of.html, https://zhangdoa.com/rendering-analysis-cyberpunk-2077/). It shows:
  - deferred G-buffer, with the static pass split in two; a partial depth pre-pass;
  - light clusters of 32x32 px x 64 slices, with tiled lighting through indirect dispatches;
  - CSM spread over frames, plus 5 local shadow maps;
  - half-res SSAO; a GI volume of 64^3 around the camera; volumetric fog in a 3D texture with temporal reprojection;
  - transparency and particles at full res; UI composited in compute;
  - **no GPU culling**: a CPU software occlusion raster (Occlusion/* keys);
  - observed waste: non-contributing draws, tiny decal draws, a costly normal-buffer copy for mesh decals.
- **CDPR GDC 2024 "Anatomy of a Frame"** covers the CPU side: job chains, the main thread and the render thread.
- **An independent Nsight study** (4090, raster) found one compute shader at ~30 % of samples, stalled on Long Scoreboard / TEX throttle, the same kind as ours [D/A].
- **SER has no effect on RTX 30** (Microsoft). **OMM on pre-Ada GPUs is software emulation** (NVIDIA OMM SDK) [D].

## Ranked areas (agent's ranking, with our checks)
0. **Prerequisite: name the ~16.5 ms that does not scale with resolution.**
   - Trace-diff per action at 33 % vs 58 % render scale, and count draws and dispatches at crowd Medium vs High.
   - **Cap check, done 2026-11-26 [M]:** no 60 fps cap.
     - Game-only PresentMon frames are not clustered at 16.67 ms (8.8 % within 0.25 ms, around a p50 of 16.04 ms).
     - V-Sync Off, FPS limit Off.
     - GPU busy p50 15.48 ms at 33 % render scale vs 19.99 ms at Transformer Quality. The GPU really does that work.
1. **Geometry-bound draw work** (shadow casters, depth pre-pass, G-buffer splits): 5,800 draws, 0.2 us median.
   - Levers: Rendering/Shadows/CascadesHeuristic*, DepthPrepass* factors, MaxGbufferSplits, RoughCullingRejectionRange.
   - Gain 0.5-2 ms [H].
2. **Volumetric fog dispatch** (~1.9 ms). Hypothesis: it is cs e12176aac04188c2 (9 % of samples, in-shader Barrier stall); confirm with a fog-off trace diff.
   - Fix: shader replacement at PSO creation, matched by hash (RenoDX shows this works in CP2077).
   - Gain 0.5-1.2 ms [H].
3. **Wait-for-idle removal beyond coalescing** (NVIDIA: UAV barriers and subchannel switches cause a WFI; redundant barriers are "a major performance problem").
   - Coalescing alone is expected to give <= 0.3 ms [H].
   - Next mode: drop round-trip and read-to-read transitions inside a batch.
   - Gain 0.2-1.0 ms.
4. **The engine's own async compute placement**: Rendering/AsyncCompute/* keys, including SSRPlacement=3. Read the enum's consumer in Ghidra before testing. Gain 0.2-1.0 ms.
5. **Crowd CPU stalls (p99):**
   - sdv_stall sampling at crowd High, attributed through the system vtable map (AI, animation, software occlusion, skinning).
   - Levers: AI LOD tick buckets, Animation/MaxFacialAnimationsVisible, UseSkinningLOD, Occlusion/*.
6. **Dispatch merging** for per-object compute, if the ~70 tiny dispatches scale with NPC count. Hard.
7. **Budgeted RT:** count the BLAS refits per NPC (CullingDistanceCharacter), then the tracing / culling radii and the local-light capacity. Keep VRAM under 6 GB.
8. **Occupancy of the top Long Scoreboard shaders** (ps be8aec, ps b93868, cs 17aa56). Hard; the passes need names first.
9. **Combat VFX** (decals, particles, transparency): measure in T1 at heat 5 first.
10. **The copy stream on the graphics queue** (139 copies per frame, each a subchannel switch): fold it into the area-3 tooling.

## Infeasible without engine source
- Moving dispatches to the async queue from a hook: cross-queue fences, root-state replay.
- Split barriers: need lookahead.
- Work graphs.
- VRS Tier 2: already in the engine, and the frame is not pixel-bound.
- SER and OMM gains on Ampere.