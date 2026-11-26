# Audit: OAI Tweaks 1.26 (Nexus 23257, Apr 2026)

Checked against the Cyberpunk 2077 **2.5** engine option dump (`data/gameoptions-2.5.txt`) by `tools/audit-ini.ps1` on 2026-11-25.
This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps.

**112 keys: 1 DEAD (not in 2.5), 58 NO-OP (= default), 53 CHANGED (14 with a performance-risk note)**

Per file:

- `engine/config/platform/pc/- 000_OAI_Tweaks.ini`: 58 keys, 0 DEAD, 5 NO-OP, 53 CHANGED
- `engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini`: 54 keys, 1 DEAD, 53 NO-OP, 0 CHANGED

| File | Status | Key | Change | Risk / note |
|---|---|---|---|---|
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `AI/EnableLowFPSDetection` | true -> false |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `AI/LOD2BucketSize` | 16 -> 48, higher (3x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `AI/LOD2TickRate` | 8 -> 10, higher (1.25x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `AI/LOD3TickRate` | 16 -> 20, higher (1.25x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | NO-OP | `CrowdMovement/EnableDirectionSmoothing` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | NO-OP | `Editor/MipBias/EnableCustomMipBias` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Editor/MipBias/ForceCustomMipBias` | 1.000000 -> 0.0, lower (0x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/Video/MaxFrameUploadMB` | 10485760 -> 13107200, higher (1.25x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 16777216, higher (16x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | 2 -> 1, lower (0.5x) | reserves fewer threads away from loading: faster streaming, more contention with frame jobs |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> 1, lower (0.5x) | fewer resource-loading threads: slower streaming / more pop-in on multi-core CPUs |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | NO-OP | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | NO-OP | `Streaming/PrecacheDistance` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 -> 32, higher (4x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `World/Streaming/PersistencyCache/PoolBudgetKB` | 4096 -> 12288, higher (3x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `AI/LOD0BucketSize` | 0 -> 10, higher | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `AI/LOD1BucketSize` | 16 -> 32, higher (2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `AI/LODUpdatePeriod` | 1.000000 -> 1.500000, higher (1.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Crowd/MinStreamingVelocityNormalizedToBlockSpawn` | 10.000000 -> 15.000000, higher (1.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Crowd/ZCutoff` | 20 -> 15, lower (0.75x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `CrowdMovement/FearSpreadRadius` | 10.000000 -> 5.000000, lower (0.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `CrowdMovement/LaneLightsRecognitionDistance` | 25.000000 -> 15.000000, lower (0.6x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `CrowdMovement/MaxDirectionChangeAttempts` | 4 -> 3, lower (0.75x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Crowds/EnterWorkspotDelay` | 10.000000 -> 20.000000, higher (2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `LevelOfDetail/DecalsHideDistance` | 40.000000 -> 35.000000, lower (0.88x) | keeps/draws less of the world loaded: possible pop-in |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `LevelOfDetail/DynamicDecalsHideDistance` | 20.000000 -> 25.000000, higher (1.25x) | keeps/draws more of the world loaded: more memory and VRAM |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/RainMapBatchMaxSize` | 500 -> 150, lower (0.3x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/RainMapBatchMaxTrianglesPerBatch` | 400000 -> 100000, lower (0.25x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/DistantShadowsMaxBatchSize` | 500 -> 250, lower (0.5x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/DistantShadowsMaxTrianglesPerBatch` | 400000 -> 250000, lower (0.63x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/LateVSAlloc/Grass` | 28 -> 12, lower (0.43x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/LateVSAlloc/Hair` | 28 -> 12, lower (0.43x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/LateVSAlloc/Particles` | 28 -> 12, lower (0.43x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/LateVSAlloc/Terrain` | 0 -> 12, higher |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/LateVSAlloc/Trees` | 50 -> 24, lower (0.48x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/MeshLoading/AutoRefreshTime` | 0.100000 -> 0.066, lower (0.66x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/MeshLoading/LoadingDelay` | 0 -> 0.1, higher |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/Particles/MaxNoRenderSimTime` | 100.000000 -> 8.000000, lower (0.08x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/Particles/MaxOffscreenSimTime` | 2.000000 -> 0.800000, lower (0.4x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Rendering/Particles/OffscreenUpdateFrequency` | 3 -> 4, higher (1.33x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/MaxStreamingObserverHeight` | 3.000000 -> 4.000000, higher (1.33x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/MinStreamingDistance` | 1.000000 -> 20.000000, higher (20x) | keeps/draws more of the world loaded: more memory and VRAM |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 500, higher (1.67x) | raises the per-frame streaming node cap 1.67x: more streaming work per frame (possible hitches) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 850, higher (1.7x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/MaxNodesPerFrameWHileLoading` | 999999 -> 65536, lower (0.07x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/TimeLimitAttachingPerFrame` | 0.500000 -> 0.625000, higher (1.25x) | raises the per-frame streaming time budget 1.25x: more streaming work per frame (possible hitches) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/TimeLimitSectorLoadPerFrame` | 2.000000 -> 2.500000, higher (1.25x) | raises the per-frame streaming time budget 1.25x: more streaming work per frame (possible hitches) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrame` | 6.000000 -> 8.000000, higher (1.33x) | raises the per-frame streaming time budget 1.33x: more streaming work per frame (possible hitches) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrameWhileLoading` | 8.000000 -> 12.000000, higher (1.5x) | raises the per-frame streaming time budget 1.5x: more streaming work per frame (possible hitches) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/Culling/StreamingQueryRoadDataMaxNN` | 5 -> 0, lower (0x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/Culling/VisibilityQueryActivationDistanceBoost` | 40.000000 -> 35.0, lower (0.88x) | keeps/draws less of the world loaded: possible pop-in |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/Culling/Fallback/DirectionTreshold` | 0.600000 -> 0.465000, lower (0.78x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/Culling/Fallback/PriorityTreshold` | 1 -> 0.2, lower (0.2x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/Culling/StaticDecals/PosterDecalDistance` | 40.000000 -> 35.0, lower (0.88x) | keeps/draws less of the world loaded: possible pop-in |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/Editor/TimeLimitAttachingPerFrame` | 10.000000 -> 15.000000, higher (1.5x) | raises the per-frame streaming time budget 1.5x: more streaming work per frame (possible hitches) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/Editor/TimeLimitStreamedPerFrame` | 12.000000 -> 20.000000, higher (1.67x) | raises the per-frame streaming time budget 1.67x: more streaming work per frame (possible hitches) |
| engine/config/platform/pc/- 000_OAI_Tweaks.ini | CHANGED | `Streaming/QueryZoom/CullingAngleDegrees` | 30.000000 -> 25.000000, lower (0.83x) |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `AI/CodeTweakActionsEnabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `AI/LOD0TickRate` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `AI/LOD1TickRate` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Crowd/ZCutoffEnabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Editor/Streaming/ForceAutoHideDistanceMax` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Occlusion/SortDist0` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Occlusion/SortDist1` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Occlusion/SortDist2` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/LightRadiusWarningTreshold` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/MaxGbufferSplits` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/BuildDepthChain` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/DPL` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/DynamicTexture` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/ExposureScaleBuffer` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | DEAD | `Rendering/AsyncCompute/ExtendedDuringSSR` |  |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/FlattenNormals` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/HairClears` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/LutGeneration` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/RaytraceASBuild` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/AsyncCompute/SSAO` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/LUT/MaxRange` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/LUT/MinRange` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/LUT/Size` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/MeshLoading/ForceSyncMeshLoading` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/VariableRateShading/Enable` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/VariableRateShading/MotionFactor` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/VariableRateShading/ScreenEdgeFactor` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/VariableRateShading/ShowOverlay` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Rendering/VariableRateShading/VarianceCutoff` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `SnapToTerrainIk/TraceAboveGroundDistance` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `SnapToTerrainIk/TraceBelowGroundDistance` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/DistanceBoost` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/MaxStreamingDistance` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/StreamingEnabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/TimeLimitSectorUnloadPerFrame` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/ObserverVelocityOffsetEnabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/ObserverMaxOnFootForwardVelocity` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/ObserverMaxNonAirVehicleForwardVelocity` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/ObserverMaxAirVehicleForwardVelocity` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/Enabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/ForceSSDMode` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/OnlyIfSingleObserver` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/VisibilityQuery` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/Strict` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/AutoHideDistanceNear/Enabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/DynamicSphere/Enabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/Fallback/Enabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Culling/StaticDecals/FlatDecalDistance` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/Editor/TimeLimitDetachingPerFrame` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/QueryZoom/Enabled` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/QueryZoom/MaxSpeed` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/QueryZoom/MaxZoomFactor` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `Streaming/QueryZoom/MinActivationZoomFactor` | same as default |  |
| engine/config/platform/pc/- 000_OAI_Tweaks_Sanitizer.ini | NO-OP | `TargetTracking/VariableTickRateEnabled` | same as default |  |

Status meanings:

- **DEAD:** the option is not in this game version, so the line is ignored.
- **NO-OP:** the value is the same as the game's default.
- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements.
- **UNVERIFIED:** the option dump could not confirm the name.

Duplicate keys within one file: the engine probably keeps the last value, which is unverified.
