# Autosave Gantt (sdv_stall save trace)

1416 hook calls in 4 save(s). Main thread (most OnBeforeGameSave calls): tid 17868.

## Save 1 at 14:12:47.106: span 86.8 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 96.9 ms over 150 calls; OnGameSave 40.3 ms over 54 calls; OnAfterGameSave 1.9 ms over 150 calls
- busy per thread: tid 3124 43.7 ms (60 calls), tid 50620 40.3 ms (64 calls), main 33.5 ms (20 calls), tid 53440 13.5 ms (10 calls), tid 54424 2.1 ms (20 calls), tid 15492 1.7 ms (20 calls), tid 79732 1.6 ms (30 calls), tid 32424 1.2 ms (10 calls)
- sum of all hook time 139.0 ms vs span 86.8 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 13.49 | 53440 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 33.43 | main | gameCommunitySystem | OnBeforeGameSave |
| 1.3 | 42.32 | 3124 | gameStatsSystem | OnBeforeGameSave |
| 44.0 | 19.77 | 50620 | gamePersistencySystem | OnGameSave |
| 64.0 | 7.97 | 50620 | gameCommunitySystem | OnGameSave |
| 76.4 | 3.19 | 50620 | gameInventoryManager | OnGameSave |

## Save 2 at 14:13:08.118: span 90.5 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 101.6 ms over 150 calls; OnGameSave 40.9 ms over 54 calls; OnAfterGameSave 2.3 ms over 150 calls
- busy per thread: tid 3124 48.2 ms (20 calls), tid 67720 41.2 ms (64 calls), main 33.2 ms (30 calls), tid 53440 15.5 ms (20 calls), tid 21336 2.7 ms (20 calls), tid 45584 1.7 ms (50 calls), tid 26188 1.3 ms (10 calls), tid 32424 0.4 ms (30 calls)
- sum of all hook time 144.8 ms vs span 90.5 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 15.45 | 53440 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 33.14 | main | gameCommunitySystem | OnBeforeGameSave |
| 0.9 | 45.37 | 3124 | gameStatsSystem | OnBeforeGameSave |
| 46.7 | 20.10 | 67720 | gamePersistencySystem | OnGameSave |
| 67.0 | 8.47 | 67720 | gameCommunitySystem | OnGameSave |
| 79.8 | 3.11 | 67720 | gameInventoryManager | OnGameSave |

## Save 3 at 14:13:29.160: span 90.3 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 102.2 ms over 150 calls; OnGameSave 40.7 ms over 54 calls; OnAfterGameSave 2.2 ms over 150 calls
- busy per thread: main 46.4 ms (10 calls), tid 50620 41.2 ms (74 calls), tid 54424 34.9 ms (20 calls), tid 32424 14.8 ms (20 calls), tid 31220 2.3 ms (10 calls), tid 66092 2.1 ms (20 calls), tid 3124 1.4 ms (30 calls), tid 64416 1.3 ms (20 calls)
- sum of all hook time 145.1 ms vs span 90.3 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 14.77 | 32424 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 34.90 | 54424 | gameCommunitySystem | OnBeforeGameSave |
| 1.6 | 44.72 | main | gameStatsSystem | OnBeforeGameSave |
| 46.8 | 20.24 | 50620 | gamePersistencySystem | OnGameSave |
| 67.2 | 8.05 | 50620 | gameCommunitySystem | OnGameSave |

## Save 4 at 14:13:50.210: span 93.6 ms, 354 calls

- time inside hooks, by kind: OnBeforeGameSave 107.6 ms over 150 calls; OnGameSave 40.2 ms over 54 calls; OnAfterGameSave 2.7 ms over 150 calls
- busy per thread: tid 53440 49.6 ms (20 calls), tid 50620 41.5 ms (74 calls), tid 15492 36.7 ms (20 calls), tid 45584 15.7 ms (20 calls), tid 54424 2.6 ms (20 calls), tid 21336 2.2 ms (30 calls), tid 31220 1.2 ms (10 calls), tid 26188 0.3 ms (20 calls)
- sum of all hook time 150.5 ms vs span 93.6 ms: hooks overlap (parallel)

| start ms | dur ms | thread | system | hook |
|---:|---:|---|---|---|
| 0.0 | 15.70 | 45584 | gameScriptableSystemsContainer | OnBeforeGameSave |
| 0.1 | 36.69 | 15492 | gameCommunitySystem | OnBeforeGameSave |
| 1.5 | 48.06 | 53440 | gameStatsSystem | OnBeforeGameSave |
| 49.9 | 20.39 | 50620 | gamePersistencySystem | OnGameSave |
| 70.5 | 7.88 | 50620 | gameCommunitySystem | OnGameSave |
| 82.5 | 3.02 | 50620 | gameInventoryManager | OnGameSave |

