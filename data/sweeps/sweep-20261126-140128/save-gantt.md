# Autosave Gantt (sdv_stall save trace)

1416 hook calls in 4 save(s). Main thread (most OnBeforeGameSave calls): tid 10280.

## Save 1 at 14:02:59.015: span 108.9 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 132.7 ms over 150 calls; OnGameSave 40.5 ms over 54 calls; OnAfterGameSave 2.2 ms over 150 calls
- busy per thread: tid 11084 65.2 ms (30 calls), tid 44156 46.9 ms (30 calls), tid 82040 40.5 ms (74 calls), tid 51316 13.5 ms (40 calls), tid 64376 2.6 ms (10 calls), tid 66200 1.9 ms (50 calls), tid 17664 1.9 ms (20 calls), tid 33460 1.4 ms (10 calls)
- sum of all hook time 175.4 ms vs span 108.9 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 13.31 | 51316 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 65.13 | 11084 | gameCommunitySystem | OnBeforeGameSave |
| 1.4 | 45.40 | 44156 | gameStatsSystem | OnBeforeGameSave |
| 65.5 | 19.61 | 82040 | gamePersistencySystem | OnGameSave |
| 85.4 | 8.20 | 82040 | gameCommunitySystem | OnGameSave |
| 98.1 | 3.08 | 82040 | gameInventoryManager | OnGameSave |

## Save 2 at 14:03:20.015: span 106.4 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 125.3 ms over 150 calls; OnGameSave 42.3 ms over 54 calls; OnAfterGameSave 2.2 ms over 150 calls
- busy per thread: tid 51316 61.0 ms (20 calls), tid 14624 55.9 ms (74 calls), tid 55512 45.2 ms (30 calls), tid 33460 2.2 ms (20 calls), main 1.8 ms (30 calls), tid 11084 1.7 ms (20 calls), tid 17664 0.9 ms (20 calls), tid 57888 0.3 ms (10 calls)
- sum of all hook time 169.8 ms vs span 106.4 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 13.55 | 14624 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 60.75 | 51316 | gameCommunitySystem | OnBeforeGameSave |
| 1.4 | 43.66 | 55512 | gameStatsSystem | OnBeforeGameSave |
| 61.1 | 21.30 | 14624 | gamePersistencySystem | OnGameSave |
| 82.7 | 8.71 | 14624 | gameCommunitySystem | OnGameSave |
| 95.7 | 3.01 | 14624 | gameInventoryManager | OnGameSave |

## Save 3 at 14:03:41.034: span 110.0 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 139.8 ms over 150 calls; OnGameSave 39.9 ms over 54 calls; OnAfterGameSave 2.5 ms over 150 calls
- busy per thread: tid 33460 66.5 ms (10 calls), tid 50668 52.9 ms (20 calls), tid 44156 40.1 ms (64 calls), tid 82040 15.7 ms (20 calls), tid 57888 2.5 ms (10 calls), tid 17664 2.0 ms (10 calls), tid 66200 1.2 ms (10 calls), tid 50168 0.3 ms (30 calls)
- sum of all hook time 182.3 ms vs span 110.0 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 15.71 | 82040 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 66.38 | 33460 | gameCommunitySystem | OnBeforeGameSave |
| 1.6 | 49.18 | 50668 | gameStatsSystem | OnBeforeGameSave |
| 66.8 | 20.34 | 44156 | gamePersistencySystem | OnGameSave |
| 87.4 | 8.19 | 44156 | gameCommunitySystem | OnGameSave |
| 99.6 | 3.09 | 44156 | gameInventoryManager | OnGameSave |

## Save 4 at 14:04:02.044: span 103.2 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 124.6 ms over 150 calls; OnGameSave 38.9 ms over 54 calls; OnAfterGameSave 2.2 ms over 150 calls
- busy per thread: tid 14624 61.1 ms (30 calls), tid 44156 44.0 ms (10 calls), tid 72412 39.0 ms (74 calls), tid 17664 13.5 ms (20 calls), tid 51316 2.2 ms (20 calls), tid 55016 1.8 ms (10 calls), tid 55512 1.5 ms (20 calls), main 1.0 ms (20 calls)
- sum of all hook time 165.7 ms vs span 103.2 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.1 | 13.42 | 17664 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 61.07 | 14624 | gameCommunitySystem | OnBeforeGameSave |
| 1.2 | 42.75 | 44156 | gameStatsSystem | OnBeforeGameSave |
| 61.5 | 20.19 | 72412 | gamePersistencySystem | OnGameSave |
| 81.9 | 7.71 | 72412 | gameCommunitySystem | OnGameSave |

