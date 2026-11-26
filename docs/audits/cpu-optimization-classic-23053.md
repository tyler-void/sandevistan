# Audit: CPU Optimization - Classic version 3.0.1 (Nexus 23053, Aug 2025)

Checked against the Cyberpunk 2077 **2.5** engine option dump (`data/gameoptions-2.5.txt`) by `tools/audit-ini.ps1` on 2026-11-25.
This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps.

**127 keys: 5 DEAD (not in 2.5), 30 NO-OP (= default), 91 CHANGED (8 with a performance-risk note), 1 UNVERIFIED**

Per file:

- `engine/config/platform/pc/~zzz_CPUOCrowds.ini`: 91 keys, 3 DEAD, 21 NO-OP, 66 CHANGED
- `engine/config/platform/pc/~zzz_CPUOThrottler.ini`: 36 keys, 2 DEAD, 9 NO-OP, 25 CHANGED

| File | Status | Key | Change | Risk / note |
|---|---|---|---|---|
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/AppropriateMinDistToPlayer` | 10.000000 -> 1.3, lower (0.13x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/AppropriateMinLastSeenTime` | 10.000000 -> 9.0, lower (0.9x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/BaseParkedCarProbability` | 0.800000 -> 0.750000, lower (0.94x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `Crowd/DespawnLastSeenMinTime` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/EnablePedestrians` | true -> false |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `Crowd/EnableVehicles` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `Crowd/Enabled` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/MinStreamingVelocityNormalizedToBlockSpawn` | 10.000000 -> 15.000000, higher (1.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `Crowd/OnlyCorpoMan` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/PassengerProbabilityModifierOnConsoles` | 0.300000 -> 0.250000, lower (0.83x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/SpawnLimit` | 1 -> 20, higher (20x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/UseFrustum` | true -> false | turns off view-based crowd culling: likely more CPU work |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowd/ZCutoff` | 20 -> 30, higher (1.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `Crowd/ZCutoffEnabled` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/AheadAngleMax` | 45.000000 -> 125.000000, higher (2.78x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/AheadAngleMin` | 30.000000 -> 45.000000, higher (1.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/AheadDistanceMax` | 2.000000 -> 20.000000, higher (10x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/AheadDistanceMin` | 1.000000 -> 3.50000, higher (3.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/AngularSpeedFactor` | 5.000000 -> 3.5000, lower (0.7x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/BlockingObstaclesDetectionDistance` | 2.000000 -> 4.000000, higher (2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/BorderRepulsionSpeed` | 7.000000 -> 5.000000, lower (0.71x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/CAPlayerDistanceThresholdBack` | 10.000000 -> 40.000000, higher (4x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/CAPlayerDistanceThresholdFront` | 30.000000 -> 115.0, higher (3.83x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/ClosestObstacleToStayInPlace` | 2.000000 -> 1.050000, lower (0.53x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/ComfortZoneRadiusFactor` | 1.250000 -> 0.9000, lower (0.72x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | DEAD | `CrowdMovement/crowd_navigation_adjustment` |  |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | DEAD | `CrowdMovement/crowd_repath_timer` |  |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/DesiredForwardLookupDistance` | 0.750000 -> 0.8000, higher (1.07x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/DilationClamp` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/DilationLimit` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/DirectionSmoothingAngleTolerance` | 45.000000 -> 50.000000, higher (1.11x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/DistanceToStopBuffer` | 0.250000 -> 0.800000, higher (3.2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/EnableDirectionPostProcess` | false -> true |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/EnableDirectionSmoothing` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/EntryPathPositionFastExitAngle` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/EntryPathPositionSearchDistance` | 10.000000 -> 7.40000, lower (0.74x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/EntryPathPositionSearchStep` | 1.000000 -> 0.500000, lower (0.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/FearSpreadRadius` | 10.000000 -> 12.000000, higher (1.2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/FenceGapRepulsors` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/FixedTimeStep` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/ForceStopColliders` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/FrontViewAngle` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/GlobalDisableLOD` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/InjectedCollidersZTolerance` | 2.500000 -> 2.000000, lower (0.8x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/LaneLightsRecognitionDistance` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/MarbleDirectionLookUp` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/MarblePathDisplayMaxPoints` | 5 -> 8, higher (1.6x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/MaxChancesToUseZebra` | 4 -> 3, lower (0.75x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/MaxDirectionChangeAttempts` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/MaxInterpAngle` | 179.000000 -> 160.000000, lower (0.89x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/MaxLanesCheckToJoinTrafficIfNotRelaxed` | 10 -> 8, lower (0.8x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/MaxLanesCheckToJoinTrafficIfRelaxed` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/MaxResumeMoveAttempts` | 10 -> 5, lower (0.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/MinValidLanesCheckToJoinTraffic` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/NPCObstaclesMass` | 0.950000 -> 0.750000, lower (0.79x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/NPCSeparationSpeed` | 4.000000 -> 6.500000, higher (1.63x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/NarrowGapRepulsors` | false -> true |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/NearEndDistance` | 2.000000 -> 0.50000, lower (0.25x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `CrowdMovement/NoGameplayNoUpdate` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/ObstacleMarbleRadiusMultiplier` | 1.200000 -> 1.05000, lower (0.88x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/OppositePathToleranceInDeg` | 20.000000 -> 18.000000, lower (0.9x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/OverlapTolerance` | 0.100000 -> 0.150000, higher (1.5x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/PassingPoseStopAnimationTolerance` | 0.100000 -> 0.22500, higher (2.25x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/PathConvergenceSpeed` | 10.000000 -> 11.00000, higher (1.1x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/PathRefreshPlayerRadiusLimit` | 10.000000 -> 12.000000, higher (1.2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/PlanLimitDistanceToReplan` | 2.000000 -> 4.000000, higher (2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/PlayerObstaclesMass` | 1.000000 -> 0.90000, lower (0.9x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/PostProcessPositionCorrectionSpeed` | 5.000000 -> 5.500000, higher (1.1x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/RotationSpeedFactor` | 5.000000 -> 3.0000, lower (0.6x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/SeparationSpeedFactor` | 2.000000 -> 2.80000, higher (1.4x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/SeparationSpringTime` | 5.000000 -> 10.000000, higher (2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/SharpAngle` | 120.000000 -> 100.000000, lower (0.83x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/SlopeSamples` | 10 -> 12, higher (1.2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/SpeedCompensationFactor` | 0.100000 -> 2.200000, higher (22x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `CrowdMovement/TrafficLightRelevantDistance` | 4.000000 -> 8.00000, higher (2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | DEAD | `CrowdMovement/SingleThread` |  |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowds/BufferForAllowedDrivingOffRoadPercentOfCarWidth` | 0.800000 -> 0.33, lower (0.41x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowds/BufferForAllowedDrivingOnPavementPercentOfPavementSide` | 0.500000 -> 0.450000, lower (0.9x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowds/CheckOnLaneUseLookup` | false -> true |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | NO-OP | `Crowds/EnableItems` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowds/EnterWorkspotDelay` | 10.000000 -> 3.000000, lower (0.3x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowds/MarblePathsHistoryEnabled` | false -> true |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowds/MaxSpeedDrivingOnPavement` | 40.000000 -> 1200.0, higher (30x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Crowds/ExponentDrivingOnPavement` | 2.000000 -> 4.0, higher (2x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Traffic/PathLaneIntersectionDownTolerance` | 1.000000 -> 1.8, higher (1.8x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Traffic/PathLaneIntersectionUpTolerance` | 2.000000 -> 2.2, higher (1.1x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Traffic/UncrowdOneLaneRoads` | true -> false |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Traffic/UncrowdMultiLaneRoads` | true -> false |  |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Traffic/SlotLaneOccupancyArea_Vehicle_Length` | 6.000000 -> 1.0, lower (0.17x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | CHANGED | `Traffic/leftLaneSpeedIncrease` | 0.100000 -> 2.666666, higher (26.67x) | changes crowd/AI/traffic behaviour tuning (gameplay feel + CPU; effect unmeasured) |
| engine/config/platform/pc/~zzz_CPUOCrowds.ini | UNVERIFIED | `Editor/Navigation/TrafficDistanceThreshold` | name matches an entry truncated in the option dump; existence unconfirmed |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes` | 1048576 -> 16777216, higher (16x) |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> -1, lower (-0.5x) | set to -1 (negative values often mean 'auto/unlimited' in this engine; meaning unverified) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | 2 -> 1, lower (0.5x) | reserves fewer threads away from loading: faster streaming, more contention with frame jobs |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Rendering/AsyncCompute/HairClears` | false -> true |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Editor/Characters/Skin/AllowSkinAmbientMix` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Editor/Characters/Skin/SkinAmbientMix_Factor` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Characters/Skin/SubsurfaceSpecularTintWeight` | 0.300000 -> 0.900000, higher (3x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Characters/Skin/SkinAmbientIntensity_Factor` | 0.400000 -> 0.300000, lower (0.75x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Characters/Skin/SubsurfaceSpecularTint_R` | 0.210000 -> 0.380000, higher (1.81x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Characters/Skin/SubsurfaceSpecularTint_G` | 0.260000 -> 0.360000, higher (1.38x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Characters/Skin/SubsurfaceSpecularTint_B` | 0.290000 -> 0.400000, higher (1.38x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Characters/Hair/RoughnessFactor` | 1.000000 -> 0.65, lower (0.65x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Characters/Hair/SpecularRandom_Max` | 0.200000 -> 0.50000, higher (2.5x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Editor/Characters/Hair/UseGlobalContactShadowsOnHair` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | DEAD | `AI/Vehicle/ChaseTarget/KeepDistanceEnabled` |  |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `ReactionSystem/MergingFearAreasEnabled` | true -> false |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Marble/EnableZebraSpread` | false -> true |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 999999, higher (2000x) |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Streaming/MaxStreamingDistance` | 23170.251953 -> 5700, lower (0.25x) | keeps/draws less of the world loaded: possible pop-in |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Streaming/MinStreamingDistance` | 1.000000 -> 4.00000, higher (4x) | keeps/draws more of the world loaded: more memory and VRAM |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Streaming/MaxStreamingObserverHeight` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Streaming/TimeLimitAttachingPerFrame` | 0.500000 -> 999.000000, higher (1998x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Streaming/TimeLimitSectorLoadPerFrame` | 2.000000 -> 999.000000, higher (499.5x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Streaming/TimeLimitSectorUnloadPerFrame` | 1.000000 -> 999.000000, higher (999x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Streaming/TimeLimitStreamedPerFrame` | 6.000000 -> 999.000000, higher (166.5x) | removes the per-frame time budget: streaming work can take whole frames (stutter risk) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | DEAD | `Editor/Navigation/DebugDrawDistance` | section [Editor/Navigation] does not exist either |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Editor/Snapping/Socket/Range` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Editor/Snapping/Socket/RenderDistance` | 10000.000000 -> 3000.000000, lower (0.3x) | Editor/ prefix: unverified whether the game reads it outside CDPR's editor (some Editor/* keys, e.g. RT denoiser settings, are live) |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Rendering/MeshLoading/ForceSyncMeshLoading` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Rendering/MeshLoading/AutoRefreshTime` | 0.100000 -> 10.000000, higher (100x) |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `Rendering/MeshLoading/LoadingDelay` | 0 -> 2, higher |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `World/Streaming/PersistencyCache/MaxEntriesPerPage` | 8 -> 128, higher (16x) |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | CHANGED | `World/Streaming/PersistencyCache/PoolBudgetKB` | 4096 -> 8192, higher (2x) |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Streaming/Culling/Fallback/DirectionTreshold` | same as default |  |
| engine/config/platform/pc/~zzz_CPUOThrottler.ini | NO-OP | `Streaming/Culling/Fallback/DistanceTreshold` | same as default |  |

Status meanings:

- **DEAD:** the option is not in this game version, so the line is ignored.
- **NO-OP:** the value is the same as the game's default.
- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements.
- **UNVERIFIED:** the option dump could not confirm the name.

Duplicate keys within one file: the engine probably keeps the last value, which is unverified.
