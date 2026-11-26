# Series report

Runs: sweep-20261126-110714, sweep-20261126-112342, sweep-20261126-114012, sweep-20261126-115642; labels: Transformer, Legacy(CNN), Transformer2, Transformer(repeat).

## Launch conditions (relaunch A/B: check these match before comparing configurations)

| config | run | GPU core MHz (median, busy) | GPU temp C (median / max) | board W (median) | rain intensity (min-max over blocks) | game time (first block) |
|---|---|---:|---|---:|---|---|
| Transformer | sweep-20261126-110714 | 1357 | 79 / 79 | 79.8 | 0.000-0.000 | 5494125 |
| Legacy(CNN) | sweep-20261126-112342 | 1387 | 79 / 80 | 79.9 | 0.000-0.000 | 5494108 |
| Transformer2 | sweep-20261126-114012 | 1372 | 79 / 80 | 79.9 | 0.000-0.000 | 5494106 |
| Transformer(repeat) | sweep-20261126-115642 | 1372 | 79 / 81 | 79.8 | 0.000-0.000 | 5494100 |

## Baseline per configuration and location (baseline blocks only)

| config | location | blocks | CET p50 ms | fps | CET p95 ms | PresentMon frame ms | PM p95 ms | GPU busy ms | CPU busy ms | frames > 50 ms |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Transformer | jp_jigjig_street | 5 | 21.65 | 46.2 | 22.26 | 21.57 | 23.23 | 21.53 | 21.20 | 0 |
| Transformer | cc_arasaka_tower_ft | 5 | 19.06 | 52.5 | 20.05 | 19.08 | 22.13 | 18.81 | 18.70 | 0 |
| Transformer | kb_kabuki_market_ft | 5 | 21.53 | 46.5 | 22.64 | 21.58 | 24.43 | 21.25 | 21.14 | 1 |
| Legacy(CNN) | jp_jigjig_street | 5 | 19.57 | 51.1 | 20.57 | 19.57 | 21.87 | 19.50 | 19.20 | 17 |
| Legacy(CNN) | cc_arasaka_tower_ft | 5 | 16.42 | 60.9 | 17.33 | 16.41 | 19.93 | 16.30 | 15.99 | 0 |
| Legacy(CNN) | kb_kabuki_market_ft | 5 | 18.80 | 53.2 | 19.56 | 18.67 | 22.69 | 18.35 | 18.23 | 1 |
| Transformer2 | jp_jigjig_street | 5 | 22.11 | 45.2 | 22.85 | 22.15 | 23.62 | 22.06 | 21.79 | 0 |
| Transformer2 | cc_arasaka_tower_ft | 5 | 19.46 | 51.4 | 20.28 | 19.43 | 22.43 | 19.31 | 19.06 | 0 |
| Transformer2 | kb_kabuki_market_ft | 5 | 21.74 | 46.0 | 22.50 | 21.76 | 24.12 | 21.64 | 21.40 | 1 |
| Transformer(repeat) | jp_jigjig_street | 5 | 22.05 | 45.4 | 22.70 | 22.04 | 23.84 | 21.95 | 21.68 | 0 |
| Transformer(repeat) | cc_arasaka_tower_ft | 5 | 19.27 | 51.9 | 20.22 | 19.33 | 22.62 | 19.05 | 18.95 | 20 |
| Transformer(repeat) | kb_kabuki_market_ft | 5 | 22.13 | 45.2 | 22.89 | 22.12 | 24.46 | 21.74 | 21.71 | 0 |

## Plan variants: paired delta (variant minus the baseline block before it), median over passes

| config | location | variant | readback | CET p50 delta ms | PM GPU-busy delta ms | PM CPU-busy delta ms | pairs |
|---|---|---|---|---:|---:|---:|---:|
| Transformer | jp_jigjig_street | toggle:Bloom=true | true -> true | 0.12 | 0.10 | 0.10 | 2 |
| Transformer | jp_jigjig_street | setting:CrowdDensity=High | Medium -> High | 0.06 | 0.12 | 0.06 | 2 |
| Transformer | cc_arasaka_tower_ft | toggle:Bloom=true | true -> true | 0.10 | 0.08 | 0.16 | 2 |
| Transformer | cc_arasaka_tower_ft | setting:CrowdDensity=High | Medium -> High | 0.20 | 0.20 | 0.15 | 2 |
| Transformer | kb_kabuki_market_ft | toggle:Bloom=true | true -> true | -0.12 | 0.06 | -0.62 | 2 |
| Transformer | kb_kabuki_market_ft | setting:CrowdDensity=High | Medium -> High | -0.22 | -0.20 | -0.28 | 2 |
| Legacy(CNN) | jp_jigjig_street | toggle:Bloom=true | true -> true | -0.06 | -0.03 | -0.16 | 2 |
| Legacy(CNN) | jp_jigjig_street | setting:CrowdDensity=High | Medium -> High | -0.17 | -0.19 | -0.14 | 2 |
| Legacy(CNN) | cc_arasaka_tower_ft | toggle:Bloom=true | true -> true | 0.00 | 0.00 | -0.02 | 2 |
| Legacy(CNN) | cc_arasaka_tower_ft | setting:CrowdDensity=High | Medium -> High | 1.28 | -0.40 | 1.33 | 2 |
| Legacy(CNN) | kb_kabuki_market_ft | toggle:Bloom=true | true -> true | -0.13 | -0.14 | -0.16 | 2 |
| Legacy(CNN) | kb_kabuki_market_ft | setting:CrowdDensity=High | Medium -> High | 0.07 | 0.20 | 0.14 | 2 |
| Transformer2 | jp_jigjig_street | toggle:Bloom=true | true -> true | 0.07 | 0.07 | 0.06 | 2 |
| Transformer2 | jp_jigjig_street | setting:CrowdDensity=High | Medium -> High | 0.20 | 0.21 | 0.13 | 2 |
| Transformer2 | cc_arasaka_tower_ft | toggle:Bloom=true | true -> true | -0.04 | -0.06 | -0.05 | 2 |
| Transformer2 | cc_arasaka_tower_ft | setting:CrowdDensity=High | Medium -> High | 0.12 | 0.02 | 0.11 | 2 |
| Transformer2 | kb_kabuki_market_ft | toggle:Bloom=true | true -> true | -0.01 | 0.00 | 0.00 | 2 |
| Transformer2 | kb_kabuki_market_ft | setting:CrowdDensity=High | Medium -> High | 0.55 | 0.46 | 0.43 | 2 |
| Transformer(repeat) | jp_jigjig_street | toggle:Bloom=true | true -> true | 0.04 | 0.02 | -0.02 | 2 |
| Transformer(repeat) | jp_jigjig_street | setting:CrowdDensity=High | Medium -> High | 0.06 | 0.03 | 0.09 | 2 |
| Transformer(repeat) | cc_arasaka_tower_ft | toggle:Bloom=true | true -> true | 0.02 | 0.02 | -0.13 | 2 |
| Transformer(repeat) | cc_arasaka_tower_ft | setting:CrowdDensity=High | Medium -> High | 0.13 | 0.12 | 0.13 | 2 |
| Transformer(repeat) | kb_kabuki_market_ft | toggle:Bloom=true | true -> true | 0.02 | -0.03 | 0.09 | 2 |
| Transformer(repeat) | kb_kabuki_market_ft | setting:CrowdDensity=High | Medium -> High | 0.46 | 0.37 | 0.49 | 2 |

- Frame time target (owner): 16.7 ms (60 fps) in crowded areas. GPU busy close to the frame time means GPU-bound; CPU busy close to it means CPU-bound.
