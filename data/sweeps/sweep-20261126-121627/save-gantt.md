# Autosave Gantt (sdv_stall save trace)

2832 hook calls in 8 save(s). Main thread (most OnBeforeGameSave calls): tid 69136.

## Save 1 at 12:17:56.580: span 129.8 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 127.5 ms over 150 calls; OnGameSave 64.7 ms over 54 calls; OnAfterGameSave 2.0 ms over 150 calls
- busy per thread: tid 39460 64.7 ms (75 calls), tid 66968 63.0 ms (10 calls), tid 26972 44.6 ms (10 calls), tid 53652 12.7 ms (39 calls), tid 13080 3.5 ms (30 calls), tid 56420 2.1 ms (20 calls), tid 45424 1.9 ms (10 calls), tid 38640 0.7 ms (20 calls)
- sum of all hook time 194.1 ms vs span 129.8 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 2.04 | 56420 | gamePersistencySystem | OnBeforeGameSave |
| 0.1 | 1.28 | 26972 | gameStatPoolsSystem | OnBeforeGameSave |
| 0.1 | 1.84 | 13080 | scnSceneSystem | OnBeforeGameSave |
| 0.1 | 12.65 | 53652 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 62.90 | 66968 | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.81 | 45424 | questQuestsSystem | OnBeforeGameSave |
| 1.4 | 43.25 | 26972 | gameStatsSystem | OnBeforeGameSave |
| 63.4 | 34.24 | 39460 | gamePersistencySystem | OnGameSave |
| 98.2 | 11.15 | 39460 | gameCommunitySystem | OnGameSave |
| 109.4 | 3.61 | 39460 | gameContainerManager | OnGameSave |
| 113.0 | 2.68 | 39460 | gameDeviceSystem | OnGameSave |
| 115.8 | 3.06 | 39460 | gameInventoryManager | OnGameSave |
| 119.6 | 1.40 | 39460 | gameScriptableSystemsContainer | OnGameSave |
| 121.0 | 2.25 | 39460 | gameStatsSystem | OnGameSave |
| 123.3 | 1.44 | 39460 | gameTransformAnimatorSaveSystem | OnGameSave |
| 125.9 | 1.35 | 39460 | scnSceneSystem | OnGameSave |
| 128.2 | 1.61 | 13080 | gameCommunitySystem | OnAfterGameSave |

## Save 2 at 12:18:17.610: span 131.4 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 130.4 ms over 150 calls; OnGameSave 64.5 ms over 54 calls; OnAfterGameSave 2.1 ms over 150 calls
- busy per thread: tid 13080 65.7 ms (74 calls), tid 56420 64.7 ms (30 calls), tid 73020 45.7 ms (30 calls), tid 26972 14.1 ms (10 calls), tid 53652 3.8 ms (20 calls), tid 26748 1.6 ms (10 calls), tid 38640 0.4 ms (24 calls), main 0.3 ms (24 calls)
- sum of all hook time 196.9 ms vs span 131.4 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 2.05 | 53652 | gamePersistencySystem | OnBeforeGameSave |
| 0.0 | 1.08 | 13080 | scnSceneSystem | OnBeforeGameSave |
| 0.0 | 14.12 | 26972 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.0 | 64.66 | 56420 | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.61 | 26748 | questQuestsSystem | OnBeforeGameSave |
| 0.9 | 44.66 | 73020 | gameStatsSystem | OnBeforeGameSave |
| 65.0 | 34.09 | 13080 | gamePersistencySystem | OnGameSave |
| 99.7 | 11.20 | 13080 | gameCommunitySystem | OnGameSave |
| 110.9 | 3.53 | 13080 | gameContainerManager | OnGameSave |
| 114.5 | 2.78 | 13080 | gameDeviceSystem | OnGameSave |
| 117.3 | 2.92 | 13080 | gameInventoryManager | OnGameSave |
| 121.1 | 1.51 | 13080 | gameScriptableSystemsContainer | OnGameSave |
| 122.6 | 2.37 | 13080 | gameStatsSystem | OnGameSave |
| 125.0 | 1.41 | 13080 | gameTransformAnimatorSaveSystem | OnGameSave |
| 126.5 | 1.08 | 13080 | questQuestsSystem | OnGameSave |
| 127.6 | 1.20 | 13080 | scnSceneSystem | OnGameSave |
| 129.7 | 1.70 | 53652 | gameCommunitySystem | OnAfterGameSave |

## Save 3 at 12:18:38.628: span 126.8 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 124.7 ms over 150 calls; OnGameSave 62.5 ms over 54 calls; OnAfterGameSave 1.9 ms over 150 calls
- busy per thread: tid 13080 62.5 ms (63 calls), main 62.2 ms (20 calls), tid 66968 44.2 ms (10 calls), tid 26972 13.9 ms (20 calls), tid 56420 2.1 ms (20 calls), tid 49600 1.4 ms (20 calls), tid 73020 1.3 ms (17 calls), tid 53652 0.6 ms (30 calls)
- sum of all hook time 189.1 ms vs span 126.8 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 2.06 | 56420 | gamePersistencySystem | OnBeforeGameSave |
| 0.0 | 1.42 | 49600 | scnSceneSystem | OnBeforeGameSave |
| 0.0 | 12.36 | 26972 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.0 | 62.20 | main | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.22 | 73020 | questQuestsSystem | OnBeforeGameSave |
| 0.9 | 43.27 | 66968 | gameStatsSystem | OnBeforeGameSave |
| 62.6 | 32.94 | 13080 | gamePersistencySystem | OnGameSave |
| 96.1 | 11.10 | 13080 | gameCommunitySystem | OnGameSave |
| 107.2 | 3.36 | 13080 | gameContainerManager | OnGameSave |
| 110.6 | 2.50 | 13080 | gameDeviceSystem | OnGameSave |
| 113.2 | 2.82 | 13080 | gameInventoryManager | OnGameSave |
| 116.7 | 1.35 | 13080 | gameScriptableSystemsContainer | OnGameSave |
| 118.1 | 2.31 | 13080 | gameStatsSystem | OnGameSave |
| 120.4 | 1.44 | 13080 | gameTransformAnimatorSaveSystem | OnGameSave |
| 122.9 | 1.20 | 13080 | scnSceneSystem | OnGameSave |
| 125.2 | 1.51 | 26972 | gameCommunitySystem | OnAfterGameSave |

## Save 4 at 12:18:59.645: span 127.1 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 127.6 ms over 150 calls; OnGameSave 62.6 ms over 54 calls; OnAfterGameSave 2.1 ms over 150 calls
- busy per thread: tid 19992 62.7 ms (83 calls), tid 53652 62.4 ms (47 calls), tid 73020 44.5 ms (34 calls), tid 49600 14.5 ms (10 calls), tid 26972 2.6 ms (40 calls), tid 10752 1.9 ms (20 calls), main 1.7 ms (20 calls), tid 38640 1.3 ms (20 calls)
- sum of all hook time 192.3 ms vs span 127.1 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 2.40 | 26972 | gamePersistencySystem | OnBeforeGameSave |
| 0.0 | 1.34 | 73020 | gameStatPoolsSystem | OnBeforeGameSave |
| 0.0 | 1.09 | 38640 | scnSceneSystem | OnBeforeGameSave |
| 0.0 | 14.45 | 49600 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 62.38 | 53652 | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.63 | main | questQuestsSystem | OnBeforeGameSave |
| 1.3 | 43.06 | 73020 | gameStatsSystem | OnBeforeGameSave |
| 62.7 | 32.62 | 19992 | gamePersistencySystem | OnGameSave |
| 96.0 | 11.38 | 19992 | gameCommunitySystem | OnGameSave |
| 107.4 | 3.38 | 19992 | gameContainerManager | OnGameSave |
| 110.8 | 2.69 | 19992 | gameDeviceSystem | OnGameSave |
| 113.6 | 2.72 | 19992 | gameInventoryManager | OnGameSave |
| 117.2 | 1.40 | 19992 | gameScriptableSystemsContainer | OnGameSave |
| 118.6 | 2.18 | 19992 | gameStatsSystem | OnGameSave |
| 120.8 | 1.62 | 19992 | gameTransformAnimatorSaveSystem | OnGameSave |
| 123.4 | 1.17 | 19992 | scnSceneSystem | OnGameSave |
| 125.5 | 1.61 | 10752 | gameCommunitySystem | OnAfterGameSave |

## Save 5 at 12:19:20.683: span 129.7 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 127.4 ms over 150 calls; OnGameSave 63.9 ms over 54 calls; OnAfterGameSave 2.1 ms over 150 calls
- busy per thread: tid 19992 65.3 ms (30 calls), tid 39460 64.0 ms (84 calls), tid 53652 45.6 ms (34 calls), tid 45424 12.2 ms (10 calls), tid 49600 2.8 ms (17 calls), tid 62428 1.1 ms (10 calls), tid 26748 0.9 ms (10 calls), tid 13080 0.4 ms (30 calls)
- sum of all hook time 193.4 ms vs span 129.7 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 2.75 | 49600 | gamePersistencySystem | OnBeforeGameSave |
| 0.0 | 12.17 | 45424 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 63.65 | 19992 | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.08 | 62428 | questQuestsSystem | OnBeforeGameSave |
| 0.9 | 44.54 | 53652 | gameStatsSystem | OnBeforeGameSave |
| 64.0 | 33.65 | 39460 | gamePersistencySystem | OnGameSave |
| 98.3 | 11.34 | 39460 | gameCommunitySystem | OnGameSave |
| 109.6 | 3.44 | 39460 | gameContainerManager | OnGameSave |
| 113.1 | 2.74 | 39460 | gameDeviceSystem | OnGameSave |
| 115.9 | 2.95 | 39460 | gameInventoryManager | OnGameSave |
| 119.6 | 1.54 | 39460 | gameScriptableSystemsContainer | OnGameSave |
| 121.1 | 2.27 | 39460 | gameStatsSystem | OnGameSave |
| 123.4 | 1.42 | 39460 | gameTransformAnimatorSaveSystem | OnGameSave |
| 124.9 | 1.04 | 39460 | questQuestsSystem | OnGameSave |
| 126.0 | 1.22 | 39460 | scnSceneSystem | OnGameSave |
| 128.1 | 1.58 | 19992 | gameCommunitySystem | OnAfterGameSave |

## Save 6 at 12:19:41.712: span 139.6 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 133.6 ms over 150 calls; OnGameSave 70.0 ms over 54 calls; OnAfterGameSave 2.3 ms over 150 calls
- busy per thread: tid 26748 70.1 ms (73 calls), tid 13080 69.1 ms (20 calls), tid 53652 45.6 ms (50 calls), tid 33596 14.3 ms (10 calls), main 2.5 ms (20 calls), tid 56420 1.7 ms (20 calls), tid 39460 1.2 ms (20 calls), tid 49600 0.7 ms (20 calls)
- sum of all hook time 205.9 ms vs span 139.6 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 2.39 | main | gamePersistencySystem | OnBeforeGameSave |
| 0.0 | 1.46 | 53652 | gameStatPoolsSystem | OnBeforeGameSave |
| 0.0 | 1.17 | 39460 | scnSceneSystem | OnBeforeGameSave |
| 0.0 | 14.24 | 33596 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 67.36 | 13080 | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.44 | 56420 | questQuestsSystem | OnBeforeGameSave |
| 1.5 | 44.05 | 53652 | gameStatsSystem | OnBeforeGameSave |
| 67.8 | 37.32 | 26748 | gamePersistencySystem | OnGameSave |
| 106.1 | 12.09 | 26748 | gameCommunitySystem | OnGameSave |
| 118.2 | 3.67 | 26748 | gameContainerManager | OnGameSave |
| 121.9 | 2.88 | 26748 | gameDeviceSystem | OnGameSave |
| 124.8 | 3.13 | 26748 | gameInventoryManager | OnGameSave |
| 128.8 | 1.54 | 26748 | gameScriptableSystemsContainer | OnGameSave |
| 130.3 | 2.34 | 26748 | gameStatsSystem | OnGameSave |
| 132.7 | 1.59 | 26748 | gameTransformAnimatorSaveSystem | OnGameSave |
| 134.4 | 1.03 | 26748 | questQuestsSystem | OnGameSave |
| 135.5 | 1.37 | 26748 | scnSceneSystem | OnGameSave |
| 137.9 | 1.72 | 13080 | gameCommunitySystem | OnAfterGameSave |

## Save 7 at 12:20:02.739: span 127.4 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 123.7 ms over 150 calls; OnGameSave 63.0 ms over 54 calls; OnAfterGameSave 2.4 ms over 150 calls
- busy per thread: tid 13080 63.1 ms (81 calls), tid 26748 61.9 ms (20 calls), tid 62428 42.8 ms (20 calls), tid 26972 12.3 ms (30 calls), tid 19992 2.4 ms (10 calls), tid 53652 2.3 ms (20 calls), tid 45424 2.0 ms (14 calls), tid 39460 1.3 ms (20 calls)
- sum of all hook time 189.1 ms vs span 127.4 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 2.38 | 19992 | gamePersistencySystem | OnBeforeGameSave |
| 0.0 | 1.29 | 62428 | gameStatPoolsSystem | OnBeforeGameSave |
| 0.0 | 12.30 | 26972 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.0 | 1.98 | 45424 | scnSceneSystem | OnBeforeGameSave |
| 0.0 | 61.85 | 26748 | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.25 | 39460 | questQuestsSystem | OnBeforeGameSave |
| 1.3 | 41.33 | 62428 | gameStatsSystem | OnBeforeGameSave |
| 62.2 | 33.45 | 13080 | gamePersistencySystem | OnGameSave |
| 96.3 | 11.09 | 13080 | gameCommunitySystem | OnGameSave |
| 107.4 | 3.44 | 13080 | gameContainerManager | OnGameSave |
| 110.8 | 2.58 | 13080 | gameDeviceSystem | OnGameSave |
| 113.5 | 2.83 | 13080 | gameInventoryManager | OnGameSave |
| 117.1 | 1.44 | 13080 | gameScriptableSystemsContainer | OnGameSave |
| 118.5 | 2.10 | 13080 | gameStatsSystem | OnGameSave |
| 120.6 | 1.57 | 13080 | gameTransformAnimatorSaveSystem | OnGameSave |
| 123.3 | 1.16 | 13080 | scnSceneSystem | OnGameSave |
| 125.4 | 2.03 | 53652 | gameCommunitySystem | OnAfterGameSave |

## Save 8 at 12:20:23.765: span 124.8 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 123.9 ms over 150 calls; OnGameSave 61.5 ms over 54 calls; OnAfterGameSave 2.3 ms over 150 calls
- busy per thread: tid 62428 61.5 ms (80 calls), tid 13080 60.9 ms (40 calls), tid 19992 43.0 ms (20 calls), tid 33596 14.7 ms (20 calls), tid 73020 2.0 ms (20 calls), tid 56420 1.9 ms (10 calls), tid 45424 1.5 ms (10 calls), tid 26748 0.9 ms (10 calls)
- sum of all hook time 187.8 ms vs span 124.8 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 1.90 | 73020 | gamePersistencySystem | OnBeforeGameSave |
| 0.0 | 1.14 | 19992 | gameStatPoolsSystem | OnBeforeGameSave |
| 0.0 | 14.68 | 33596 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 60.80 | 13080 | gameCommunitySystem | OnBeforeGameSave |
| 0.1 | 1.48 | 45424 | questQuestsSystem | OnBeforeGameSave |
| 1.2 | 41.76 | 19992 | gameStatsSystem | OnBeforeGameSave |
| 61.1 | 31.93 | 62428 | gamePersistencySystem | OnGameSave |
| 93.7 | 11.21 | 62428 | gameCommunitySystem | OnGameSave |
| 104.9 | 3.33 | 62428 | gameContainerManager | OnGameSave |
| 108.2 | 2.64 | 62428 | gameDeviceSystem | OnGameSave |
| 111.0 | 2.78 | 62428 | gameInventoryManager | OnGameSave |
| 114.6 | 1.38 | 62428 | gameScriptableSystemsContainer | OnGameSave |
| 115.9 | 2.14 | 62428 | gameStatsSystem | OnGameSave |
| 118.1 | 1.51 | 62428 | gameTransformAnimatorSaveSystem | OnGameSave |
| 120.7 | 1.23 | 62428 | scnSceneSystem | OnGameSave |
| 122.9 | 1.94 | 56420 | gameCommunitySystem | OnAfterGameSave |

