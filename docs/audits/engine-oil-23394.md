# Audit: Engine Oil 4.06.00 (Nexus 23394, Nov 2025) - CET presets converted to ini + always-enforced ini

Checked against the Cyberpunk 2077 **2.5** engine option dump (`data/gameoptions-2.5.txt`) by `tools/audit-ini.ps1` on 2026-11-25.
This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps.

**138 keys: 1 DEAD (not in 2.5), 70 NO-OP (= default), 67 CHANGED (23 with a performance-risk note)**

Per file:

- `always-enforce.ini`: 17 keys, 1 DEAD, 15 NO-OP, 1 CHANGED
- `bootstrap.ini`: 1 keys, 0 DEAD, 0 NO-OP, 1 CHANGED
- `preset-DEFAULT.ini`: 24 keys, 0 DEAD, 23 NO-OP, 1 CHANGED
- `preset-EXTREME.ini`: 24 keys, 0 DEAD, 4 NO-OP, 20 CHANGED
- `preset-LITE.ini`: 24 keys, 0 DEAD, 8 NO-OP, 16 CHANGED
- `preset-NORMAL.ini`: 24 keys, 0 DEAD, 3 NO-OP, 21 CHANGED
- `preset-POTATO.ini`: 24 keys, 0 DEAD, 17 NO-OP, 7 CHANGED

| File | Status | Key | Change | Risk / note |
|---|---|---|---|---|
| always-enforce.ini | NO-OP | `Physics/RobustQueryLogging` | same as default |  |
| always-enforce.ini | NO-OP | `RayTracing/EnablePriorityFeedback` | same as default |  |
| always-enforce.ini | NO-OP | `RayTracing/InstanceFlagForceOMM2StateOnLODXAndAbove` | same as default |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/BuildDepthChain` | same as default |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/DPL` | same as default |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/DynamicTexture` | same as default |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/ExposureScaleBuffer` | same as default |  |
| always-enforce.ini | DEAD | `Rendering/AsyncCompute/ExtendedDuringSSR` |  |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/FlattenNormals` | same as default |  |
| always-enforce.ini | CHANGED | `Rendering/AsyncCompute/HairClears` | false -> true |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/LutGeneration` | same as default |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/RaytraceASBuild` | same as default |  |
| always-enforce.ini | NO-OP | `Rendering/AsyncCompute/SSAO` | same as default |  |
| always-enforce.ini | NO-OP | `Streaming/MaxNodesPerFrameWhileLoading` | same as default |  |
| always-enforce.ini | NO-OP | `Streaming/Culling/Enabled` | same as default |  |
| always-enforce.ini | NO-OP | `TargetTracking/VariableTickRateEnabled` | same as default |  |
| always-enforce.ini | NO-OP | `WaterSimulation/UseAsyncComputeFFT` | same as default |  |
| bootstrap.ini | CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 20971520, higher (20x) |  |
| preset-DEFAULT.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/TimeLimitAttachingPerFrame` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/TimeLimitSectorLoadPerFrame` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/TimeLimitSectorUnloadPerFrame` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/TimeLimitStreamedPerFrame` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/TimeLimitStreamedPerFrameWhileLoading` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/PrecacheDistance` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/EditorThrottledMaxNodesPerFrame` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/MaxNodesPerFrame` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `RayTracing/GeometryUpdateBufferSizeMB` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `RayTracing/ScratchBufferSizeMB` | same as default |  |
| preset-DEFAULT.ini | CHANGED | `RayTracing/BlasCache/Budget` | 1468006400 -> 943718400, lower (0.64x) |  |
| preset-DEFAULT.ini | NO-OP | `RayTracing/BlasCache/EvictTimeout` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `RayTracing/BlasCache/Reserve` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Rendering/MeshLoading/AutoRefreshTime` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Rendering/Video/MaxFrameUploadMB` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Rendering/Particles/OffscreenUpdateFrequency` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `Streaming/Culling/ForceSSDMode` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | same as default |  |
| preset-DEFAULT.ini | NO-OP | `World/Streaming/PersistencyCache/PoolBudgetKB` | same as default |  |
| preset-EXTREME.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| preset-EXTREME.ini | CHANGED | `Streaming/TimeLimitAttachingPerFrame` | 0.500000 -> 1.0, higher (2x) | raises the per-frame streaming time budget 2x: more streaming work per frame (possible hitches) |
| preset-EXTREME.ini | CHANGED | `Streaming/TimeLimitSectorLoadPerFrame` | 2.000000 -> 5.0, higher (2.5x) | raises the per-frame streaming time budget 2.5x: more streaming work per frame (possible hitches) |
| preset-EXTREME.ini | CHANGED | `Streaming/TimeLimitSectorUnloadPerFrame` | 1.000000 -> 2.5, higher (2.5x) | raises the per-frame streaming time budget 2.5x: more streaming work per frame (possible hitches) |
| preset-EXTREME.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrame` | 6.000000 -> 12.0, higher (2x) | raises the per-frame streaming time budget 2x: more streaming work per frame (possible hitches) |
| preset-EXTREME.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrameWhileLoading` | 8.000000 -> 16.0, higher (2x) | raises the per-frame streaming time budget 2x: more streaming work per frame (possible hitches) |
| preset-EXTREME.ini | NO-OP | `Streaming/PrecacheDistance` | same as default |  |
| preset-EXTREME.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 1400, higher (2.8x) |  |
| preset-EXTREME.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 1200, higher (4x) | raises the per-frame streaming node cap 4x: more streaming work per frame (possible hitches) |
| preset-EXTREME.ini | CHANGED | `RayTracing/GeometryUpdateBufferSizeMB` | 64 -> 128, higher (2x) |  |
| preset-EXTREME.ini | CHANGED | `RayTracing/ScratchBufferSizeMB` | 32 -> 96, higher (3x) |  |
| preset-EXTREME.ini | CHANGED | `RayTracing/BlasCache/Budget` | 1468006400 -> 2147483648, higher (1.46x) |  |
| preset-EXTREME.ini | CHANGED | `RayTracing/BlasCache/EvictTimeout` | 1200 -> 1800, higher (1.5x) |  |
| preset-EXTREME.ini | CHANGED | `RayTracing/BlasCache/Reserve` | 157286400 -> 314572800, higher (2x) |  |
| preset-EXTREME.ini | CHANGED | `Rendering/MeshLoading/AutoRefreshTime` | 0.100000 -> 0.05, lower (0.5x) |  |
| preset-EXTREME.ini | CHANGED | `Rendering/Video/MaxFrameUploadMB` | 10485760 -> 50331648, higher (4.8x) |  |
| preset-EXTREME.ini | NO-OP | `Rendering/Particles/OffscreenUpdateFrequency` | same as default |  |
| preset-EXTREME.ini | CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 33554432, higher (32x) |  |
| preset-EXTREME.ini | NO-OP | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | same as default |  |
| preset-EXTREME.ini | CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> -1, lower (-0.5x) | set to -1 (negative values often mean 'auto/unlimited' in this engine; meaning unverified) |
| preset-EXTREME.ini | CHANGED | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | 1 -> 3, higher (3x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| preset-EXTREME.ini | CHANGED | `Streaming/Culling/ForceSSDMode` | 0 -> 1, higher |  |
| preset-EXTREME.ini | CHANGED | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 -> 64, higher (8x) |  |
| preset-EXTREME.ini | CHANGED | `World/Streaming/PersistencyCache/PoolBudgetKB` | 4096 -> 32768, higher (8x) |  |
| preset-LITE.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| preset-LITE.ini | NO-OP | `Streaming/TimeLimitAttachingPerFrame` | same as default |  |
| preset-LITE.ini | CHANGED | `Streaming/TimeLimitSectorLoadPerFrame` | 2.000000 -> 3.0, higher (1.5x) | raises the per-frame streaming time budget 1.5x: more streaming work per frame (possible hitches) |
| preset-LITE.ini | CHANGED | `Streaming/TimeLimitSectorUnloadPerFrame` | 1.000000 -> 1.5, higher (1.5x) | raises the per-frame streaming time budget 1.5x: more streaming work per frame (possible hitches) |
| preset-LITE.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrame` | 6.000000 -> 7.0, higher (1.17x) | raises the per-frame streaming time budget 1.17x: more streaming work per frame (possible hitches) |
| preset-LITE.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrameWhileLoading` | 8.000000 -> 13.0, higher (1.63x) | raises the per-frame streaming time budget 1.63x: more streaming work per frame (possible hitches) |
| preset-LITE.ini | NO-OP | `Streaming/PrecacheDistance` | same as default |  |
| preset-LITE.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 800, higher (1.6x) |  |
| preset-LITE.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 600, higher (2x) | raises the per-frame streaming node cap 2x: more streaming work per frame (possible hitches) |
| preset-LITE.ini | NO-OP | `RayTracing/GeometryUpdateBufferSizeMB` | same as default |  |
| preset-LITE.ini | NO-OP | `RayTracing/ScratchBufferSizeMB` | same as default |  |
| preset-LITE.ini | CHANGED | `RayTracing/BlasCache/Budget` | 1468006400 -> 943718400, lower (0.64x) |  |
| preset-LITE.ini | NO-OP | `RayTracing/BlasCache/EvictTimeout` | same as default |  |
| preset-LITE.ini | NO-OP | `RayTracing/BlasCache/Reserve` | same as default |  |
| preset-LITE.ini | CHANGED | `Rendering/MeshLoading/AutoRefreshTime` | 0.100000 -> 0.08, lower (0.8x) |  |
| preset-LITE.ini | CHANGED | `Rendering/Video/MaxFrameUploadMB` | 10485760 -> 16777216, higher (1.6x) |  |
| preset-LITE.ini | CHANGED | `Rendering/Particles/OffscreenUpdateFrequency` | 3 -> 9, higher (3x) |  |
| preset-LITE.ini | CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 16777216, higher (16x) |  |
| preset-LITE.ini | NO-OP | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | same as default |  |
| preset-LITE.ini | CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> 4, higher (2x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| preset-LITE.ini | CHANGED | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | 1 -> 2, higher (2x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| preset-LITE.ini | CHANGED | `Streaming/Culling/ForceSSDMode` | 0 -> 1, higher |  |
| preset-LITE.ini | CHANGED | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 -> 16, higher (2x) |  |
| preset-LITE.ini | CHANGED | `World/Streaming/PersistencyCache/PoolBudgetKB` | 4096 -> 8192, higher (2x) |  |
| preset-NORMAL.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| preset-NORMAL.ini | CHANGED | `Streaming/TimeLimitAttachingPerFrame` | 0.500000 -> 0.75, higher (1.5x) | raises the per-frame streaming time budget 1.5x: more streaming work per frame (possible hitches) |
| preset-NORMAL.ini | CHANGED | `Streaming/TimeLimitSectorLoadPerFrame` | 2.000000 -> 4.0, higher (2x) | raises the per-frame streaming time budget 2x: more streaming work per frame (possible hitches) |
| preset-NORMAL.ini | CHANGED | `Streaming/TimeLimitSectorUnloadPerFrame` | 1.000000 -> 2.0, higher (2x) | raises the per-frame streaming time budget 2x: more streaming work per frame (possible hitches) |
| preset-NORMAL.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrame` | 6.000000 -> 9.0, higher (1.5x) | raises the per-frame streaming time budget 1.5x: more streaming work per frame (possible hitches) |
| preset-NORMAL.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrameWhileLoading` | 8.000000 -> 15.0, higher (1.88x) | raises the per-frame streaming time budget 1.88x: more streaming work per frame (possible hitches) |
| preset-NORMAL.ini | NO-OP | `Streaming/PrecacheDistance` | same as default |  |
| preset-NORMAL.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 1100, higher (2.2x) |  |
| preset-NORMAL.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 900, higher (3x) | raises the per-frame streaming node cap 3x: more streaming work per frame (possible hitches) |
| preset-NORMAL.ini | CHANGED | `RayTracing/GeometryUpdateBufferSizeMB` | 64 -> 96, higher (1.5x) |  |
| preset-NORMAL.ini | CHANGED | `RayTracing/ScratchBufferSizeMB` | 32 -> 64, higher (2x) |  |
| preset-NORMAL.ini | CHANGED | `RayTracing/BlasCache/Budget` | 1468006400 -> 1572864000, higher (1.07x) |  |
| preset-NORMAL.ini | CHANGED | `RayTracing/BlasCache/EvictTimeout` | 1200 -> 1440, higher (1.2x) |  |
| preset-NORMAL.ini | CHANGED | `RayTracing/BlasCache/Reserve` | 157286400 -> 235929600, higher (1.5x) |  |
| preset-NORMAL.ini | CHANGED | `Rendering/MeshLoading/AutoRefreshTime` | 0.100000 -> 0.05, lower (0.5x) |  |
| preset-NORMAL.ini | CHANGED | `Rendering/Video/MaxFrameUploadMB` | 10485760 -> 33554432, higher (3.2x) |  |
| preset-NORMAL.ini | CHANGED | `Rendering/Particles/OffscreenUpdateFrequency` | 3 -> 6, higher (2x) |  |
| preset-NORMAL.ini | CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 25165824, higher (24x) |  |
| preset-NORMAL.ini | NO-OP | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | same as default |  |
| preset-NORMAL.ini | CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> 6, higher (3x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| preset-NORMAL.ini | CHANGED | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | 1 -> 2, higher (2x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| preset-NORMAL.ini | CHANGED | `Streaming/Culling/ForceSSDMode` | 0 -> 1, higher |  |
| preset-NORMAL.ini | CHANGED | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 -> 32, higher (4x) |  |
| preset-NORMAL.ini | CHANGED | `World/Streaming/PersistencyCache/PoolBudgetKB` | 4096 -> 16384, higher (4x) |  |
| preset-POTATO.ini | CHANGED | `Rendering/AsyncCompute/Enable` | true -> false |  |
| preset-POTATO.ini | NO-OP | `Streaming/TimeLimitAttachingPerFrame` | same as default |  |
| preset-POTATO.ini | NO-OP | `Streaming/TimeLimitSectorLoadPerFrame` | same as default |  |
| preset-POTATO.ini | NO-OP | `Streaming/TimeLimitSectorUnloadPerFrame` | same as default |  |
| preset-POTATO.ini | NO-OP | `Streaming/TimeLimitStreamedPerFrame` | same as default |  |
| preset-POTATO.ini | NO-OP | `Streaming/TimeLimitStreamedPerFrameWhileLoading` | same as default |  |
| preset-POTATO.ini | NO-OP | `Streaming/PrecacheDistance` | same as default |  |
| preset-POTATO.ini | NO-OP | `Streaming/EditorThrottledMaxNodesPerFrame` | same as default |  |
| preset-POTATO.ini | NO-OP | `Streaming/MaxNodesPerFrame` | same as default |  |
| preset-POTATO.ini | NO-OP | `RayTracing/GeometryUpdateBufferSizeMB` | same as default |  |
| preset-POTATO.ini | NO-OP | `RayTracing/ScratchBufferSizeMB` | same as default |  |
| preset-POTATO.ini | CHANGED | `RayTracing/BlasCache/Budget` | 1468006400 -> 943718400, lower (0.64x) |  |
| preset-POTATO.ini | CHANGED | `RayTracing/BlasCache/EvictTimeout` | 1200 -> 960, lower (0.8x) |  |
| preset-POTATO.ini | NO-OP | `RayTracing/BlasCache/Reserve` | same as default |  |
| preset-POTATO.ini | NO-OP | `Rendering/MeshLoading/AutoRefreshTime` | same as default |  |
| preset-POTATO.ini | NO-OP | `Rendering/Video/MaxFrameUploadMB` | same as default |  |
| preset-POTATO.ini | CHANGED | `Rendering/Particles/OffscreenUpdateFrequency` | 3 -> 12, higher (4x) |  |
| preset-POTATO.ini | CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 8388608, higher (8x) |  |
| preset-POTATO.ini | CHANGED | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | 2 -> 3, higher (1.5x) | reserves more threads away from loading: slower streaming, less contention with frame jobs |
| preset-POTATO.ini | NO-OP | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | same as default |  |
| preset-POTATO.ini | NO-OP | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | same as default |  |
| preset-POTATO.ini | CHANGED | `Streaming/Culling/ForceSSDMode` | 0 -> 1, higher |  |
| preset-POTATO.ini | NO-OP | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | same as default |  |
| preset-POTATO.ini | NO-OP | `World/Streaming/PersistencyCache/PoolBudgetKB` | same as default |  |

Status meanings:

- **DEAD:** the option is not in this game version, so the line is ignored.
- **NO-OP:** the value is the same as the game's default.
- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements.
- **UNVERIFIED:** the option dump could not confirm the name.

Duplicate keys within one file: the engine probably keeps the last value, which is unverified.
