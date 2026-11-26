# Sweep sweep-20261126-022814

- Blocks: 369 (8 s measured each), variants: 90, passes: 2
- Baseline: median **20.33 ms** (= 49.2 fps), GPU utilisation 98%, board power 79.6 W
- Baseline spread over the whole run (drift + noise): SD 7.72 ms; min 17.81 / max 81.69 ms
- Noise floor: placebo paired-delta SD = 0.121 ms over 36 samples -> REAL threshold |median delta| > 0.36 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

## Location: start_save

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_002_variant_VolumetricFog.png) | true -> false | **1.62** | 1.48, 1.76 | 54.0 -> 59.2 | 1.22 | 99/99 | 79/81 | 0/0 | 4853/4733 | 0.164 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **0.87** | 1.03, 0.71 | 55.9 -> 58.8 | 0.83 | 99/100 | 78/80 | 0/0 | 4822/4833 | 0.163 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_004_variant_GlobalIllumination.png) | true -> false | **0.85** | 0.77, 0.92 | 54.2 -> 56.8 | 0.51 | 100/99 | 78/79 | 0/0 | 4868/4592 | 0.412 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_008_variant_SSAO.png) | true -> false | **0.64** | 0.71, 0.57 | 55.2 -> 57.3 | 0.72 | 99/99 | 80/81 | 0/0 | 4840/4825 | 0.149 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_005_variant_LocalShadows.png) | true -> false | **0.25** | 0.25 | 55.2 -> 56.0 | 0.49 | 99/99 | 80/80 | 0/0 | 4868/4817 | 0.110 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_007_variant_DistantShadows.png) | true -> false | **0.25** | 0.25 | 55.1 -> 55.9 | 0.39 | 100/99 | 80/81 | 0/0 | 4898/4843 | 0.458 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_009_variant_VolumetricClouds.png) | true -> false | **0.15** | 0.45, -0.15 | 54.9 -> 55.4 | 0.45 | 100/99 | 79/80 | 0/0 | 4854/4874 | 0.176 | below noise |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L1_p1_006_variant_CascadeShadows.png) | true -> false | **0.13** | 0.44, -0.18 | 55.5 -> 55.9 | 0.36 | 99/99 | 80/81 | 0/0 | 4902/4822 | 0.191 | below noise |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L1_p1_001_variant_Bloom.png) | true -> true | **0.07** | -0.07, 0.20 | 54.8 -> 55.0 | 0.31 | 99/100 | 80/81 | 0/0 | 4797/4821 | 0.161 | placebo |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L1_p1_010_variant_Hair.png) | true -> true | **0.05** | -0.13, 0.22 | 55.2 -> 55.3 | 0.18 | 99/99 | 80/80 | 0/0 | 4854/4859 | 0.231 | placebo |

## Location: jp_jigjig_street

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_002_variant_VolumetricFog.png) | true -> false | **2.31** | 2.24, 2.38 | 45.7 -> 51.1 | 1.66 | 99/100 | 81/80 | 0/2 | 5019/4971 | 0.104 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.44** | 1.41, 1.47 | 45.5 -> 48.7 | 1.48 | 99/99 | 81/80 | 0/0 | 5092/5074 | 0.219 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_004_variant_GlobalIllumination.png) | true -> false | **0.83** | 1.06, 0.60 | 45.6 -> 47.4 | 0.23 | 100/99 | 80/81 | 0/0 | 5103/4628 | 0.218 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_005_variant_LocalShadows.png) | true -> false | **0.62** | 0.62, 0.62 | 45.6 -> 46.9 | 0.66 | 99/99 | 80/80 | 0/0 | 5100/5060 | 0.109 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_008_variant_SSAO.png) | true -> false | **0.46** | 0.45, 0.48 | 45.9 -> 46.9 | 0.42 | 99/99 | 80/80 | 0/0 | 5112/5075 | 0.216 | REAL |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_007_variant_DistantShadows.png) | true -> false | **0.21** | 0.30, 0.13 | 45.7 -> 46.1 | 5.37 | 99/99 | 80/80 | 0/0 | 5090/5086 | 0.404 | below noise |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_009_variant_VolumetricClouds.png) | true -> false | **0.18** | 0.34, 0.02 | 45.5 -> 45.9 | 0.37 | 100/99 | 81/81 | 1/0 | 5081/5093 | 0.088 | below noise |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L2_p1_006_variant_CascadeShadows.png) | true -> false | **0.16** | 0.19, 0.13 | 45.8 -> 46.2 | -0.28 | 99/99 | 81/79 | 0/0 | 5090/5039 | 0.070 | below noise |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L2_p1_010_variant_Hair.png) | true -> true | **0.07** | 0.12, 0.02 | 45.4 -> 45.5 | 0.02 | 99/100 | 80/80 | 0/0 | 5082/5095 | 0.083 | placebo |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L2_p1_001_variant_Bloom.png) | true -> true | **0.03** | 0.05, 0.00 | 45.4 -> 45.4 | 0.04 | 100/100 | 78/80 | 0/0 | 5018/5015 | 0.100 | placebo |

## Location: cc_arasaka_tower_ft

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.68** | 1.75, 1.61 | 51.8 -> 56.8 | 1.81 | 98/98 | 80/81 | 0/0 | 4749/4742 | 0.153 | REAL |
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_002_variant_VolumetricFog.png) | true -> false | **1.56** | 1.63, 1.49 | 51.9 -> 56.5 | 1.55 | 98/98 | 81/78 | 0/0 | 4738/4642 | 0.150 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_004_variant_GlobalIllumination.png) | true -> false | **0.67** | 0.70, 0.63 | 52.1 -> 53.9 | 0.54 | 98/98 | 80/80 | 0/0 | 4744/4749 | 0.354 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_008_variant_SSAO.png) | true -> false | **0.63** | 0.68, 0.59 | 51.9 -> 53.7 | 0.62 | 98/98 | 80/80 | 0/0 | 4745/4704 | 0.140 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_005_variant_LocalShadows.png) | true -> false | **0.40** | 0.19, 0.60 | 51.8 -> 52.9 | 0.70 | 97/99 | 80/80 | 0/0 | 4737/4733 | 0.108 | REAL |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L3_p1_001_variant_Bloom.png) | true -> true | **0.20** | 0.31, 0.10 | 51.5 -> 52.0 | 0.32 | 98/98 | 79/80 | 0/0 | 4740/4772 | 0.105 | placebo |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_006_variant_CascadeShadows.png) | true -> false | **0.09** | 0.31, -0.14 | 51.8 -> 52.1 | -0.33 | 98/98 | 79/78 | 0/0 | 4726/4662 | 0.135 | below noise |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_009_variant_VolumetricClouds.png) | true -> false | **0.07** | 0.00, 0.13 | 51.6 -> 51.8 | -0.07 | 98/98 | 79/79 | 0/0 | 4747/4750 | 0.105 | below noise |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L3_p1_007_variant_DistantShadows.png) | true -> false | **-0.05** | -0.05 | 52.1 -> 52.0 | -0.16 | 99/99 | 81/80 | 0/0 | 4759/4732 | 0.429 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L3_p1_010_variant_Hair.png) | true -> true | **-0.10** | -0.08, -0.12 | 52.0 -> 51.7 | 0.00 | 98/99 | 81/80 | 0/0 | 4728/4733 | 0.094 | placebo |

## Location: cc_memorial_park_seating

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_002_variant_VolumetricFog.png) | true -> false | **2.01** | 2.00, 2.02 | 49.3 -> 54.8 | 1.84 | 99/98 | 80/79 | 0/0 | 4629/4481 | 0.138 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.52** | 1.55, 1.48 | 49.8 -> 53.8 | 1.86 | 98/99 | 80/81 | 0/0 | 4587/4593 | 0.228 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_004_variant_GlobalIllumination.png) | true -> false | **0.80** | 0.81, 0.79 | 49.8 -> 51.8 | 0.76 | 98/98 | 80/80 | 0/0 | 4587/4595 | 0.182 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_008_variant_SSAO.png) | true -> false | **0.68** | 0.74, 0.62 | 50.0 -> 51.8 | 0.90 | 99/99 | 82/80 | 0/0 | 4579/4571 | 0.122 | REAL |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_006_variant_CascadeShadows.png) | true -> false | **0.63** | 0.70, 0.57 | 49.6 -> 51.2 | 0.57 | 99/99 | 79/79 | 0/0 | 4556/4499 | 0.067 | REAL |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_007_variant_DistantShadows.png) | true -> false | **0.15** | 0.15 | 50.0 -> 50.4 | 0.18 | 99/99 | 81/80 | 0/0 | 4589/4589 | 0.358 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_009_variant_VolumetricClouds.png) | true -> false | **0.13** | -0.06, 0.32 | 49.8 -> 50.1 | 0.06 | 99/99 | 80/80 | 0/0 | 4583/4592 | 0.085 | below noise |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L4_p1_001_variant_Bloom.png) | true -> true | **0.01** | -0.08, 0.09 | 49.5 -> 49.5 | -0.02 | 99/99 | 81/80 | 0/0 | 4588/4608 | 0.116 | placebo |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L4_p1_010_variant_Hair.png) | true -> true | **-0.04** | -0.07, -0.01 | 49.8 -> 49.7 | 0.16 | 99/99 | 80/79 | 1/0 | 4582/4581 | 0.118 | placebo |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L4_p1_005_variant_LocalShadows.png) | true -> false | **-0.06** | -0.01, -0.11 | 49.7 -> 49.5 | 0.08 | 99/99 | 80/80 | 0/0 | 4586/4575 | 0.097 | below noise |

## Location: in_lizzies_bar

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_002_variant_VolumetricFog.png) | true -> false | **2.01** | 2.11, 1.91 | 49.6 -> 55.1 | 1.35 | 99/97 | 80/81 | 0/1 | 4842/4731 | 0.264 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.49** | 1.58, 1.41 | 49.4 -> 53.3 | 1.84 | 99/98 | 79/81 | 0/0 | 4854/4849 | 0.132 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_005_variant_LocalShadows.png) | true -> false | **0.84** | -0.17, 1.85 | 47.4 -> 49.4 | 5.32 | 99/98 | 79/80 | 0/0 | 4876/4836 | 0.128 | inconsistent |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_004_variant_GlobalIllumination.png) | true -> false | **0.76** | 0.87, 0.65 | 49.6 -> 51.6 | 0.82 | 99/99 | 80/80 | 0/0 | 4834/4440 | 0.188 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_008_variant_SSAO.png) | true -> false | **0.47** | 0.63, 0.30 | 49.5 -> 50.7 | 0.47 | 99/98 | 80/80 | 0/1 | 4858/4872 | 0.132 | REAL |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_007_variant_DistantShadows.png) | true -> false | **0.07** | -0.32, 0.46 | 49.4 -> 49.6 | 0.37 | 98/99 | 80/79 | 0/0 | 4856/4862 | 0.108 | below noise |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_009_variant_VolumetricClouds.png) | true -> false | **0.06** | 0.04, 0.08 | 49.8 -> 49.9 | -0.17 | 99/98 | 80/81 | 0/0 | 4878/4858 | 0.071 | below noise |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L5_p1_001_variant_Bloom.png) | true -> true | **-0.03** | -0.05, -0.02 | 49.7 -> 49.6 | -0.04 | 99/99 | 80/80 | 0/0 | 4810/4790 | 0.103 | placebo |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L5_p1_006_variant_CascadeShadows.png) | true -> false | **-0.07** | -0.07 | 50.2 -> 50.0 | -1.27 | 97/99 | 82/79 | 0/0 | 4838/4812 | 0.101 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L5_p1_010_variant_Hair.png) | true -> true | **-0.18** | -0.22, -0.13 | 49.9 -> 49.4 | -0.11 | 99/99 | 80/80 | 0/0 | 4858/4858 | 0.103 | placebo |

## Location: kb_kabuki_market_ft

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_002_variant_VolumetricFog.png) | true -> false | **2.03** | 2.09, 1.97 | 48.7 -> 54.0 | 2.25 | 98/99 | 80/79 | 0/0 | 5095/5028 | 0.260 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.13** | 1.07, 1.18 | 48.3 -> 51.1 | 1.29 | 98/99 | 81/78 | 0/0 | 5145/5142 | 0.288 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_008_variant_SSAO.png) | true -> false | **0.83** | 0.65, 1.00 | 47.3 -> 49.2 | 0.81 | 99/99 | 80/80 | 0/0 | 5134/5102 | 0.265 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_004_variant_GlobalIllumination.png) | true -> false | **0.67** | 0.53, 0.81 | 48.0 -> 49.6 | 0.51 | 99/98 | 80/80 | 0/0 | 5126/4717 | 0.336 | REAL |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_007_variant_DistantShadows.png) | true -> false | **0.29** | 0.29 | 48.7 -> 49.4 | 0.37 | 99/99 | 80/81 | 0/0 | 5034/5040 | 0.246 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_009_variant_VolumetricClouds.png) | true -> false | **0.27** | 0.12, 0.42 | 47.4 -> 48.0 | 0.40 | 98/98 | 80/80 | 0/1 | 5100/5087 | 0.182 | below noise |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_005_variant_LocalShadows.png) | true -> false | **0.21** | 0.21 | 47.8 -> 48.3 | -0.06 | 98/99 | 81/79 | 0/0 | 5080/5048 | 0.226 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L6_p1_006_variant_CascadeShadows.png) | true -> false | **0.05** | -0.15, 0.24 | 48.0 -> 48.1 | 0.13 | 99/98 | 80/80 | 0/0 | 5114/5084 | 0.284 | below noise |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L6_p1_010_variant_Hair.png) | true -> true | **0.04** | -0.03, 0.11 | 47.1 -> 47.1 | -0.03 | 99/99 | 79/79 | 0/0 | 5065/5046 | 0.193 | placebo |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L6_p1_001_variant_Bloom.png) | true -> true | **0.03** | -0.08, 0.15 | 48.6 -> 48.7 | -0.19 | 99/98 | 79/79 | 0/0 | 5079/5120 | 0.312 | placebo |

## Location: dt_eden_plaza

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_002_variant_VolumetricFog.png) | true -> false | **2.10** | 2.32, 1.87 | 43.7 -> 48.1 | 2.00 | 99/100 | 80/79 | 0/1 | 5233/5137 | 0.140 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.58** | 1.73, 1.43 | 43.0 -> 46.1 | 1.98 | 99/98 | 80/79 | 1/0 | 5218/5198 | 0.166 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_004_variant_GlobalIllumination.png) | true -> false | **0.99** | 1.01, 0.97 | 43.4 -> 45.4 | 0.33 | 99/99 | 81/80 | 0/1 | 5229/4858 | 0.230 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_008_variant_SSAO.png) | true -> false | **0.45** | 0.52, 0.38 | 43.3 -> 44.2 | 0.73 | 99/99 | 80/80 | 0/0 | 5188/5203 | 0.158 | REAL |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_006_variant_CascadeShadows.png) | true -> false | **0.42** | 0.23, 0.62 | 43.6 -> 44.4 | 0.51 | 99/99 | 81/80 | 0/0 | 5241/5187 | 0.129 | REAL |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_007_variant_DistantShadows.png) | true -> false | **0.39** | 0.48, 0.29 | 42.7 -> 43.4 | 0.49 | 94/99 | 79/80 | 1/0 | 5276/5230 | 0.399 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_005_variant_LocalShadows.png) | true -> false | **0.27** | 0.27 | 43.7 -> 44.2 | -0.08 | 99/99 | 80/80 | 0/0 | 5293/5273 | 0.111 | below noise (1 pass) (1 pair storm-excluded) |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L7_p1_009_variant_VolumetricClouds.png) | true -> false | **0.15** | 0.03, 0.28 | 43.1 -> 43.3 | 0.35 | 99/99 | 79/80 | 0/0 | 5226/5254 | 0.099 | below noise |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L7_p1_001_variant_Bloom.png) | true -> true | **0.13** | 0.16, 0.09 | 43.1 -> 43.4 | -0.05 | 99/100 | 79/81 | 0/0 | 5233/5247 | 0.105 | placebo |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L7_p1_010_variant_Hair.png) | true -> true | **-0.05** | -0.04, -0.05 | 42.9 -> 42.8 | 0.16 | 99/99 | 80/78 | 0/0 | 5207/5258 | 0.114 | placebo |

## Location: bl_sunset_motel_ext

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_002_variant_VolumetricFog.png) | true -> false | **1.70** | 1.72, 1.69 | 48.5 -> 52.9 | 1.56 | 99/99 | 80/80 | 0/0 | 4623/4522 | 0.122 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.13** | 1.29, 0.97 | 48.3 -> 51.1 | 1.29 | 99/99 | 80/80 | 0/0 | 4616/4605 | 0.071 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_005_variant_LocalShadows.png) | true -> false | **1.08** | 0.26, 1.91 | 46.8 -> 49.3 | 4.45 | 99/99 | 76/81 | 0/0 | 4608/4611 | 0.078 | REAL |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_006_variant_CascadeShadows.png) | true -> false | **0.72** | 0.88, 0.55 | 48.9 -> 50.7 | -0.12 | 99/98 | 80/79 | 0/0 | 4617/4547 | 0.112 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_008_variant_SSAO.png) | true -> false | **0.54** | 0.63, 0.46 | 48.7 -> 50.0 | 0.72 | 93/99 | 79/80 | 1/0 | 4632/4606 | 0.133 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_004_variant_GlobalIllumination.png) | true -> false | **0.30** | 0.35, 0.24 | 49.0 -> 49.7 | 0.43 | 99/100 | 81/80 | 0/0 | 4614/4598 | 0.193 | below noise |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_009_variant_VolumetricClouds.png) | true -> false | **0.28** | 0.25, 0.32 | 48.8 -> 49.4 | 0.28 | 100/99 | 80/79 | 0/0 | 4622/4621 | 0.049 | below noise |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L8_p1_010_variant_Hair.png) | true -> true | **0.08** | 0.21, -0.06 | 48.4 -> 48.5 | 0.03 | 100/99 | 80/80 | 0/0 | 4636/4626 | 0.060 | placebo |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L8_p1_001_variant_Bloom.png) | true -> true | **0.05** | 0.16, -0.06 | 48.8 -> 48.9 | 0.00 | 100/96 | 79/78 | 0/1 | 4618/4610 | 0.087 | placebo |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L8_p1_007_variant_DistantShadows.png) | true -> false | **0.03** | 0.03 | 48.7 -> 48.7 | 0.02 | 99/99 | 80/81 | 0/0 | 4613/4598 | 0.163 | below noise (1 pass) (1 pair storm-excluded) |

## Location: end_save

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_002_variant_VolumetricFog.png) | true -> false | **1.42** | 1.47, 1.36 | 52.5 -> 56.7 | 1.24 | 99/97 | 80/79 | 0/0 | 5079/4952 | 0.174 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_003_variant_ScreenSpaceReflection.png) | true -> false | **1.38** | 1.56, 1.21 | 52.5 -> 56.7 | 1.22 | 97/97 | 80/80 | 0/0 | 5040/5062 | 0.144 | REAL |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_008_variant_SSAO.png) | true -> false | **0.84** | 0.33, 1.34 | 52.9 -> 55.3 | 0.71 | 97/98 | 80/80 | 0/0 | 5047/5016 | 0.191 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_005_variant_LocalShadows.png) | true -> false | **0.73** | 0.83, 0.63 | 52.2 -> 54.2 | 0.89 | 96/97 | 79/81 | 0/0 | 5030/4997 | 0.154 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_004_variant_GlobalIllumination.png) | true -> false | **0.62** | 0.72, 0.51 | 53.3 -> 55.1 | 0.02 | 96/96 | 80/80 | 0/1 | 5034/4596 | 0.349 | REAL |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_006_variant_CascadeShadows.png) | true -> false | **0.41** | 0.50, 0.32 | 52.3 -> 53.5 | 0.15 | 97/97 | 79/80 | 0/0 | 5095/5018 | 0.099 | REAL |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_009_variant_VolumetricClouds.png) | true -> false | **0.12** | 0.35, -0.11 | 52.7 -> 53.0 | 0.17 | 96/95 | 80/80 | 0/0 | 5059/5053 | 0.188 | below noise |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-022814/L9_p1_010_variant_Hair.png) | true -> true | **0.10** | 0.04, 0.15 | 52.6 -> 52.9 | 0.01 | 97/97 | 78/80 | 0/0 | 5049/5020 | 0.190 | placebo |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-022814/L9_p1_001_variant_Bloom.png) | true -> true | **0.03** | -0.04, 0.09 | 51.7 -> 51.8 | -0.18 | 97/96 | 80/79 | 0/0 | 5033/5014 | 0.150 | placebo |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-022814/L9_p1_007_variant_DistantShadows.png) | true -> false | **-0.48** | -0.48 | 54.3 -> 52.9 | -0.52 | 97/97 | 80/79 | 0/0 | 5026/5034 | 0.390 | likely (1 pass) (1 pair storm-excluded) |

## Stall episodes (blocks with > 5 frames over 50 ms)

| location | block | p50 ms | frames > 50 / > 100 ms | change just before |
|---|---|---:|---|---|
| start_save | L1_p1_007_baseline_DistantShadows | 18.2 | 25 / 1 | CascadeShadows restored (after its variant block) |
| start_save | L1_p2_005_baseline_LocalShadows | 19.4 | 24 / 1 | CascadeShadows restored (after its variant block) |
| cc_arasaka_tower_ft | L3_p1_007_baseline_DistantShadows | 19.7 | 16 / 1 | CascadeShadows restored (after its variant block) |
| cc_memorial_park_seating | L4_p1_007_baseline_DistantShadows | 20.4 | 8 / 2 | CascadeShadows restored (after its variant block) |
| in_lizzies_bar | L5_p1_006_variant_CascadeShadows | 19.9 | 8 / 0 | CascadeShadows variant applied |
| kb_kabuki_market_ft | L6_p1_007_baseline_DistantShadows | 94.4 | 73 / 17 | CascadeShadows restored (after its variant block) |
| kb_kabuki_market_ft | L6_p2_005_baseline_LocalShadows | 21.9 | 33 / 29 | CascadeShadows restored (after its variant block) |
| dt_eden_plaza | L7_p2_005_baseline_LocalShadows | 92.2 | 77 / 20 | CascadeShadows restored (after its variant block) |
| bl_sunset_motel_ext | L8_p1_007_baseline_DistantShadows | 30.8 | 16 / 12 | CascadeShadows restored (after its variant block) |
| end_save | L9_p1_007_baseline_DistantShadows | 108.3 | 66 / 62 | CascadeShadows restored (after its variant block) |

- 9 x after: CascadeShadows restored (after its variant block)
- 1 x after: CascadeShadows variant applied

## Hitches vs VRAM budget (sdv_vram)

- Frames > 50 ms in measured blocks: **365** (worst 228 ms)
- Share of hitches with game VRAM >= 95 % of the DXGI budget: **88 %**, against **67 %** of all 10 Hz samples in the run (54461 samples; loading screens included)
- Excluding stall-episode blocks: **19** hitches remain; 74 % of them near the budget
- Budget seen: 4803-5226 MB; peak game usage 5546 MB; non-local (system memory) 636-766 MB
- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.
  - location L1: 49 hitches, median 93 ms, VRAM 4907/5014 MB
  - location L2: 4 hitches, median 79 ms, VRAM 4947/5014 MB
  - location L3: 16 hitches, median 86 ms, VRAM 4724/5014 MB
  - location L4: 9 hitches, median 98 ms, VRAM 4578/4967 MB
  - location L5: 11 hitches, median 84 ms, VRAM 4808/5014 MB
  - location L6: 107 hitches, median 96 ms, VRAM 5113/5014 MB
  - location L7: 83 hitches, median 93 ms, VRAM 5166/5014 MB
  - location L8: 18 hitches, median 113 ms, VRAM 4612/4967 MB
  - location L9: 68 hitches, median 110 ms, VRAM 5004/5014 MB
