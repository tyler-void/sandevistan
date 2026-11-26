# Audit: NVMe Power Tweaks and Stutter Aid 1.04 (Nexus 26578, Feb 2026)

Checked against the Cyberpunk 2077 **2.5** engine option dump (`data/gameoptions-2.5.txt`) by `tools/audit-ini.ps1` on 2026-11-25.
This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps.

**38 keys: 1 DEAD (not in 2.5), 13 NO-OP (= default), 24 CHANGED (6 with a performance-risk note)**

| Status | Key | Change | Risk / note |
|---|---|---|---|
| CHANGED | `AI/LOD0BucketSize` | 0 -> 16, higher | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| NO-OP | `AI/LOD0TickRate` | same as default |  |
| CHANGED | `AI/LOD1BucketSize` | 16 -> 20, higher (1.25x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| CHANGED | `AI/LOD2TickRate` | 8 -> 12, higher (1.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| CHANGED | `AI/LOD3TickRate` | 16 -> 20, higher (1.25x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| CHANGED | `AI/LODUpdatePeriod` | 1.000000 -> 1.2, higher (1.2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| NO-OP | `Rendering/AsyncCompute/BuildDepthChain` | same as default |  |
| NO-OP | `Rendering/AsyncCompute/RaytraceASBuild` | same as default |  |
| CHANGED | `Rendering/AsyncCompute/HairClears` | false -> true |  |
| NO-OP | `Rendering/AsyncCompute/SSAO` | same as default |  |
| NO-OP | `Rendering/AsyncCompute/LutGeneration` | same as default |  |
| NO-OP | `Rendering/AsyncCompute/DynamicTexture` | same as default |  |
| NO-OP | `Rendering/AsyncCompute/ExposureScaleBuffer` | same as default |  |
| DEAD | `Rendering/AsyncCompute/ExtendedDuringSSR` |  |  |
| NO-OP | `Rendering/AsyncCompute/FlattenNormals` | same as default |  |
| NO-OP | `WaterSimulation/UseAsyncComputeFFT` | same as default |  |
| CHANGED | `Rendering/MeshLoading/AutoRefreshTime` | 0.100000 -> 0.06, lower (0.6x) |  |
| CHANGED | `Rendering/Particles/MaxNoRenderSimTime` | 100.000000 -> 5.0, lower (0.05x) |  |
| CHANGED | `Rendering/Particles/MaxOffscreenSimTime` | 2.000000 -> 0.8, lower (0.4x) |  |
| CHANGED | `Rendering/Particles/OffscreenUpdateFrequency` | 3 -> 4, higher (1.33x) |  |
| CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 33554432, higher (32x) |  |
| CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> -1, lower (-0.5x) | set to -1 (negative values often mean 'auto/unlimited' in this engine; meaning unverified) |
| CHANGED | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | 1 -> 5, higher (5x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| NO-OP | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | same as default |  |
| NO-OP | `Streaming/Culling/Enabled` | same as default |  |
| CHANGED | `Streaming/Culling/ForceSSDMode` | 0 -> 1, higher |  |
| NO-OP | `Streaming/Culling/VisibilityQuery` | same as default |  |
| CHANGED | `Streaming/Culling/Strict` | false -> true |  |
| CHANGED | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 -> 512, higher (64x) |  |
| CHANGED | `World/Streaming/PersistencyCache/PoolBudgetKB` | 4096 -> 524288, higher (128x) |  |
| CHANGED | `ResourceBank/GameResourceCacheExpirySeconds` | 20 -> 40, higher (2x) |  |
| CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 999999, higher (2000x) |  |
| CHANGED | `Streaming/MinStreamingDistance` | 1.000000 -> 10, higher (10x) | keeps/draws more of the world loaded: more memory and VRAM |
| CHANGED | `Streaming/TimeLimitAttachingPerFrame` | 0.500000 -> 999.000000, higher (1998x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| CHANGED | `Streaming/TimeLimitSectorLoadPerFrame` | 2.000000 -> 999.000000, higher (499.5x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| CHANGED | `Streaming/TimeLimitSectorUnloadPerFrame` | 1.000000 -> 999.000000, higher (999x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| CHANGED | `Streaming/TimeLimitStreamedPerFrame` | 6.000000 -> 999.000000, higher (166.5x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |

Status meanings:

- **DEAD:** the option is not in this game version, so the line is ignored.
- **NO-OP:** the value is the same as the game's default.
- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements.
- **UNVERIFIED:** the option dump could not confirm the name.

Duplicate keys within one file: the engine probably keeps the last value, which is unverified.
