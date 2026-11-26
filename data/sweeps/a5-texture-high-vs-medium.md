# Measured hops: streaming load test

## Texture High (sweep-20261126-042508)

- 9 hops, 26.9 km at 20 m/s; frames > 50 ms: **13** (0.48 per km), > 100 ms: 7; time in frames > 50 ms: **1.6 s**

| # | to | km | s | p50 ms | p99 ms | max ms | >50 | >100 | stall s | VRAM start/end MB (budget) | hitches near budget | GPU core MHz / W / util | ok |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---|---|
| 2 | jp_jigjig_street | 1.73 | 86 | 16.9 | 21.7 | 133 | 1 | 1 | 0.1 | 4822/4827 (5014) | 0 % | 1353 / 80 / 97 | ok |
| 3 | kb_kabuki_market_ft | 1.26 | 63 | 17.7 | 22.4 | 25 | 0 | 0 | 0.0 | 5011/4883 (5014) | - | 1345 / 80 / 98 | ok |
| 4 | dt_eden_plaza | 4.56 | 228 | 17.6 | 24.1 | 71 | 2 | 0 | 0.1 | 4970/5314 (5014) | 100 % | 1344 / 80 / 97 | ok |
| 5 | bl_sunset_motel_ext | 3.78 | 189 | 17.9 | 23.3 | 187 | 4 | 2 | 0.5 | 5232/4645 (5014) | 25 % | 1358 / 80 / 98 | ok |
| 6 | jp_jigjig_street_2 | 2.82 | 141 | 17.6 | 21.8 | 34 | 0 | 0 | 0.0 | 4602/4992 (5014) | - | 1362 / 80 / 98 | ok |
| 7 | kb_kabuki_market_ft_2 | 1.26 | 63 | 17.8 | 22.8 | 29 | 0 | 0 | 0.0 | 5063/4964 (5014) | - | 1350 / 80 / 97 | ok |
| 8 | dt_eden_plaza_2 | 4.56 | 228 | 17.6 | 23.9 | 184 | 2 | 1 | 0.3 | 4943/5325 (5014) | 100 % | 1352 / 80 / 97 | ok |
| 9 | bl_sunset_motel_ext_2 | 3.78 | 189 | 17.8 | 23.0 | 186 | 2 | 1 | 0.3 | 5161/4584 (5014) | 100 % | 1347 / 80 / 98 | ok |
| 10 | end_save | 3.19 | 159 | 18.1 | 21.8 | 183 | 2 | 2 | 0.4 | 4546/4935 (5014) | 0 % | 1340 / 79 / 98 | ok |

## Texture Medium (sweep-20261126-050527)

- 9 hops, 26.9 km at 20 m/s; frames > 50 ms: **11** (0.41 per km), > 100 ms: 7; time in frames > 50 ms: **1.5 s**

| # | to | km | s | p50 ms | p99 ms | max ms | >50 | >100 | stall s | VRAM start/end MB (budget) | hitches near budget | GPU core MHz / W / util | ok |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---:|---|---|
| 2 | jp_jigjig_street | 1.73 | 86 | 16.9 | 21.3 | 143 | 1 | 1 | 0.1 | 3861/3884 (4967) | 0 % | 1347 / 80 / 97 | ok |
| 3 | kb_kabuki_market_ft | 1.26 | 63 | 17.7 | 22.6 | 25 | 0 | 0 | 0.0 | 4007/3982 (4967) | - | 1346 / 79 / 98 | ok |
| 4 | dt_eden_plaza | 4.56 | 228 | 17.5 | 23.8 | 65 | 1 | 0 | 0.1 | 3932/4246 (5014) | 0 % | 1348 / 80 / 98 | ok |
| 5 | bl_sunset_motel_ext | 3.78 | 189 | 17.6 | 21.9 | 179 | 3 | 2 | 0.4 | 4185/3743 (5226) | 0 % | 1356 / 80 / 98 | ok |
| 6 | jp_jigjig_street_2 | 2.82 | 141 | 17.3 | 21.3 | 31 | 0 | 0 | 0.0 | 3707/4034 (5014) | - | 1350 / 80 / 98 | ok |
| 7 | kb_kabuki_market_ft_2 | 1.26 | 63 | 17.7 | 22.7 | 25 | 0 | 0 | 0.0 | 4021/4000 (4967) | - | 1347 / 80 / 97 | ok |
| 8 | dt_eden_plaza_2 | 4.56 | 228 | 17.6 | 23.6 | 183 | 2 | 1 | 0.2 | 3959/4257 (5014) | 0 % | 1336 / 80 / 98 | ok |
| 9 | bl_sunset_motel_ext_2 | 3.78 | 189 | 17.6 | 22.0 | 184 | 2 | 1 | 0.3 | 4213/3756 (5226) | 0 % | 1365 / 80 / 97 | ok |
| 10 | end_save | 3.19 | 159 | 17.9 | 21.3 | 189 | 2 | 2 | 0.4 | 3737/4117 (5014) | 0 % | 1348 / 80 / 97 | ok |

## Texture Medium vs Texture High, hop by hop

| to | >50 ms per km A/B | stall s A/B | p99 ms A/B | VRAM end MB A/B |
|---|---|---|---|---|
| jp_jigjig_street | 0.58 / 0.58 | 0.1 / 0.1 | 21.7 / 21.3 | 4827 / 3884 |
| kb_kabuki_market_ft | 0.00 / 0.00 | 0.0 / 0.0 | 22.4 / 22.6 | 4883 / 3982 |
| dt_eden_plaza | 0.44 / 0.22 | 0.1 / 0.1 | 24.1 / 23.8 | 5314 / 4246 |
| bl_sunset_motel_ext | 1.06 / 0.79 | 0.5 / 0.4 | 23.3 / 21.9 | 4645 / 3743 |
| jp_jigjig_street_2 | 0.00 / 0.00 | 0.0 / 0.0 | 21.8 / 21.3 | 4992 / 4034 |
| kb_kabuki_market_ft_2 | 0.00 / 0.00 | 0.0 / 0.0 | 22.8 / 22.7 | 4964 / 4000 |
| dt_eden_plaza_2 | 0.44 / 0.44 | 0.3 / 0.2 | 23.9 / 23.6 | 5325 / 4257 |
| bl_sunset_motel_ext_2 | 0.53 / 0.53 | 0.3 / 0.3 | 23.0 / 22.0 | 4584 / 3756 |
| end_save | 0.63 / 0.63 | 0.4 / 0.4 | 21.8 / 21.3 | 4935 / 4117 |

- Texture Medium had fewer hitch frames per km on **2** of 9 hops, more on 0, equal on 7. Sign test (two-sided, ties dropped): p = 0.500.
- Reading: a VRAM-pressure cause predicts B (more headroom) better on nearly every hop. A split result means the hitches come from something that texture memory does not change (CPU-side streaming, PSO/shader work, BLAS builds).
