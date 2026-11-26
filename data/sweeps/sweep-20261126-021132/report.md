# Sweep sweep-20261126-021132

- Blocks: 41 (8 s measured each), variants: 10, passes: 2
- Baseline: median **18.69 ms** (= 53.5 fps), GPU utilisation 99%, board power 79.4 W
- Baseline spread over the whole run (drift + noise): SD 2.01 ms; min 17.63 / max 25.28 ms
- Noise floor: placebo paired-delta SD = 0.247 ms over 4 samples -> REAL threshold |median delta| > 0.74 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

## Location: start_save

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_002_variant_VolumetricFog.png) | true -> false | **1.43** | 1.08, 1.79 | 55.3 -> 60.1 | 1.23 | 99/99 | 80/80 | 0/0 | 4823/4728 | 0.170 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.37** | 1.37, 1.37 | 53.9 -> 58.2 | 1.37 | 99/99 | 80/80 | 0/0 | 4901/4880 | 0.144 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_004_variant_GlobalIllumination.png) | true -> false | **0.83** | 0.98, 0.68 | 53.5 -> 55.9 | 0.62 | 99/98 | 80/80 | 0/0 | 4905/4435 | 0.369 | REAL |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_007_variant_DistantShadows.png) | true -> false | **0.55** | 1.00, 0.11 | 53.4 -> 55.0 | 38.42 | 99/99 | 77/80 | 12/0 | 4867/4853 | 0.450 | below noise |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_005_variant_LocalShadows.png) | true -> false | **0.48** | 0.36, 0.60 | 52.9 -> 54.2 | 37.60 | 98/99 | 77/80 | 12/0 | 4918/4871 | 0.148 | below noise |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_008_variant_SSAO.png) | true -> false | **0.37** | 0.30, 0.45 | 53.6 -> 54.7 | 0.19 | 99/99 | 80/79 | 0/0 | 4892/4881 | 0.137 | below noise |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-021132/L1_p1_010_variant_Hair.png) | true -> true | **0.17** | 0.11, 0.23 | 53.5 -> 54.0 | -0.13 | 99/98 | 80/81 | 0/1 | 4897/4895 | 0.058 | placebo |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_006_variant_CascadeShadows.png) | true -> false | **0.09** | -0.38, 0.55 | 54.0 -> 54.3 | -0.14 | 99/99 | 80/80 | 0/0 | 4903/4814 | 0.064 | below noise |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-021132/L1_p1_001_variant_Bloom.png) | true -> true | **-0.02** | -0.28, 0.25 | 53.6 -> 53.5 | -0.15 | 99/98 | 80/80 | 0/0 | 4844/4869 | 0.191 | placebo |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-021132/L1_p1_009_variant_VolumetricClouds.png) | true -> false | **-0.24** | 0.20, -0.69 | 54.4 -> 53.7 | -0.74 | 99/99 | 79/80 | 0/0 | 4892/4923 | 0.111 | below noise |

## Hitches vs VRAM budget (sdv_vram)

- Frames > 50 ms in measured blocks: **50** (worst 155 ms)
- Share of hitches with game VRAM >= 95 % of the DXGI budget: **100 %**, against **87 %** of all 10 Hz samples in the run (6921 samples; loading screens included)
- Budget seen: 4746-5226 MB; peak game usage 5002 MB; non-local (system memory) 636-719 MB
- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.
  - location L1: 49 hitches, median 95 ms, VRAM 4896/5014 MB
  - location L2: 1 hitches, median 105 ms, VRAM 4926/5014 MB
