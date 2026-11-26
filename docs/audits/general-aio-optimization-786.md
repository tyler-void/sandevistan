# Audit: General AIO Optimization(s) v1.01 (Nexus 786, Jan 2021)

Checked against the Cyberpunk 2077 **2.5** engine option dump (`data/gameoptions-2.5.txt`) by `tools/audit-ini.ps1` on 2026-11-25.
This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps.

**36 keys: 1 DEAD (not in 2.5), 6 NO-OP (= default), 29 CHANGED (11 with a performance-risk note)**

| Status | Key | Change | Risk / note |
|---|---|---|---|
| CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 10485760, higher (10x) |  |
| CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> 1, lower (0.5x) | fewer resource-loading threads: slower streaming / more pop-in on multi-core CPUs |
| NO-OP | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | same as default |  |
| CHANGED | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | 2 -> 5, higher (2.5x) | reserves more threads away from loading: slower streaming, less contention with frame jobs |
| CHANGED | `SaveConfig/CheckpointSavePeriod` | 60 -> 600, higher (10x) |  |
| CHANGED | `Developer/FeatureToggles/FilmGrain` | true -> false | disables a render feature: visible change, GPU saving |
| CHANGED | `Developer/FeatureToggles/DistantVolFog` | true -> false | disables a render feature: visible change, GPU saving |
| CHANGED | `Developer/FeatureToggles/DistantFog` | true -> false | disables a render feature: visible change, GPU saving |
| CHANGED | `Developer/FeatureToggles/DistantGI` | true -> false | disables a render feature: visible change, GPU saving |
| CHANGED | `Rendering/AsyncCompute/HairClears` | false -> true |  |
| CHANGED | `Editor/Characters/Hair/RoughnessFactor` | 1.000000 -> 0.65, lower (0.65x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| CHANGED | `Editor/Characters/Hair/SpecularRandom_Max` | 0.200000 -> 0.50000, higher (2.5x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| CHANGED | `Crowd/UseFrustum` | true -> false | turns off view-based crowd culling: likely more CPU work |
| DEAD | `CrowdMovement/SingleThread` |  |  |
| CHANGED | `Rendering/UseExperimentalVolFog` | true -> false |  |
| CHANGED | `Rendering/MeshLoading/AutoRefreshTime` | 0.100000 -> 2.000000, higher (20x) |  |
| CHANGED | `Rendering/MeshLoading/LoadingDelay` | 0 -> 1, higher |  |
| CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 99999, higher (200x) |  |
| CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 99999, higher (333.33x) | effectively removes the per-frame streaming node cap (stutter risk) |
| CHANGED | `Streaming/MaxStreamingDistance` | 23170.251953 -> 4000, lower (0.17x) | keeps/draws less of the world loaded: possible pop-in |
| NO-OP | `Streaming/MinStreamingDistance` | same as default |  |
| CHANGED | `Streaming/MaxStreamingObserverHeight` | 3.000000 -> 6.000000, higher (2x) |  |
| CHANGED | `Streaming/TimeLimitAttachingPerFrame` | 0.500000 -> 999.000000, higher (1998x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| CHANGED | `Streaming/TimeLimitSectorLoadPerFrame` | 2.000000 -> 999.000000, higher (499.5x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| CHANGED | `Streaming/TimeLimitSectorUnloadPerFrame` | 1.000000 -> 999.000000, higher (999x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| CHANGED | `Streaming/TimeLimitStreamedPerFrame` | 6.000000 -> 999.000000, higher (166.5x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| CHANGED | `Streaming/ObserverVelocityOffsetEnabled` | false -> true |  |
| NO-OP | `Streaming/ObserverMaxNonAirVehicleForwardVelocity` | same as default |  |
| NO-OP | `Streaming/ObserverMaxOnFootForwardVelocity` | same as default |  |
| NO-OP | `Streaming/ObserverMaxAirVehicleForwardVelocity` | same as default |  |
| CHANGED | `Streaming/RadiusNearSecondaryRefPointAddend` | 200.000000 -> 1000.000000, higher (5x) | keeps/draws more of the world loaded: more memory and VRAM |
| CHANGED | `Editor/Streaming/ForceAutoHideDistanceMax` | 16384.000000 -> 10000.000000, lower (0.61x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| NO-OP | `Streaming/Culling/AutoHideDistanceNear/Enabled` | same as default |  |
| CHANGED | `Streaming/Culling/NonAirVehicle/MaxStreamingRadius` | 64.000000 -> 200.000000, higher (3.13x) | keeps/draws more of the world loaded: more memory and VRAM |
| CHANGED | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 -> 16, higher (2x) |  |
| CHANGED | `Editor/VolumetricFog/Exponent` | 2.000000 -> 5.000000, higher (2.5x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |

Status meanings:

- **DEAD:** the option is not in this game version, so the line is ignored.
- **NO-OP:** the value is the same as the game's default.
- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements.
- **UNVERIFIED:** the option dump could not confirm the name.

Duplicate keys within one file: the engine probably keeps the last value, which is unverified.
