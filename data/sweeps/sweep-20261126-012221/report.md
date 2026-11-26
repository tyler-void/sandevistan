# Sweep sweep-20261126-012221

- Blocks: 187 (10 s measured each), variants: 31, passes: 3
- Baseline: median **18.88 ms** (= 53.0 fps), GPU utilisation 99%, board power 79.9 W
- Baseline spread over the whole run (drift + noise): SD 0.58 ms; min 18.27 / max 23.98 ms
- Noise floor: placebo paired-delta SD = 0.432 ms over 6 samples -> REAL threshold |median delta| > 1.30 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| [toggle:VolumetricFog=false](../../../logs/sweeps/sweep-20261126-012221/p1_002_variant_VolumetricFog.jpg) | true -> false | **2.08** | 2.08, 1.59, 2.55 | 53.4 -> 59.6 | 2.15 | 99/99 | 80/80 | 0/0 | -/- | 0.148 | REAL |
| [toggle:ScreenSpaceReflection=false](../../../logs/sweeps/sweep-20261126-012221/p1_006_variant_ScreenSpaceReflection.jpg) | true -> false | **1.93** | 1.97, 0.88, 1.93 | 53.7 -> 59.9 | 1.56 | 99/99 | 80/80 | 0/0 | -/- | 0.128 | REAL |
| [toggle:GlobalIllumination=false](../../../logs/sweeps/sweep-20261126-012221/p1_013_variant_GlobalIllumination.jpg) | true -> false | **1.34** | 1.34, 1.32, 1.59 | 52.2 -> 56.1 | 1.58 | 99/99 | 80/81 | 0/0 | -/- | 0.281 | REAL |
| [toggle:LocalShadows=false](../../../logs/sweeps/sweep-20261126-012221/p1_011_variant_LocalShadows.jpg) | true -> false | **0.73** | 0.73, 0.02, 0.78 | 51.5 -> 53.2 | 0.92 | 99/99 | 79/81 | 0/0 | -/- | 0.097 | below noise |
| [toggle:Bloom=false](../../../logs/sweeps/sweep-20261126-012221/p1_021_variant_Bloom.jpg) | true -> false | **0.47** | 0.47, 0.85, 0.20 | 53.0 -> 54.6 | 0.50 | 99/99 | 80/80 | 0/0 | -/- | 0.216 | below noise |
| [toggle:MotionBlur=false](../../../logs/sweeps/sweep-20261126-012221/p1_025_variant_MotionBlur.jpg) | true -> false | **0.40** | 0.65, 0.03, 0.40 | 53.1 -> 54.3 | 0.45 | 98/99 | 80/79 | 0/0 | -/- | 0.082 | below noise |
| [toggle:EyeAdaptation=false](../../../logs/sweeps/sweep-20261126-012221/p1_023_variant_EyeAdaptation.jpg) | true -> false | **0.38** | 0.38, 0.19, 0.41 | 53.1 -> 53.6 | 0.28 | 99/99 | 80/80 | 0/0 | -/- | 0.516 | below noise |
| [toggle:Hair=true](../../../logs/sweeps/sweep-20261126-012221/p1_031_variant_Hair.jpg) | true -> true | **0.37** | 0.37, -0.05, 0.49 | 52.4 -> 52.9 | 0.36 | 98/98 | 80/80 | 0/0 | -/- | 0.100 | placebo |
| [toggle:VolumetricClouds=false](../../../logs/sweeps/sweep-20261126-012221/p1_005_variant_VolumetricClouds.jpg) | true -> false | **0.36** | 0.23, 0.36, 0.37 | 52.3 -> 53.4 | 0.58 | 100/99 | 80/80 | 0/0 | -/- | 0.092 | below noise |
| [toggle:SSAO=false](../../../logs/sweeps/sweep-20261126-012221/p1_008_variant_SSAO.jpg) | true -> false | **0.31** | 0.31, 0.01, 0.50 | 53.8 -> 55.2 | 0.34 | 99/99 | 81/80 | 0/0 | -/- | 0.137 | below noise |
| [toggle:ScreenSpaceRain=false](../../../logs/sweeps/sweep-20261126-012221/p1_028_variant_ScreenSpaceRain.jpg) | true -> false | **0.25** | 0.25, 0.41, -0.45 | 52.2 -> 53.2 | 0.50 | 99/99 | 80/80 | 0/0 | -/- | 0.084 | below noise |
| [toggle:ImageBasedFlares=false](../../../logs/sweeps/sweep-20261126-012221/p1_022_variant_ImageBasedFlares.jpg) | true -> false | **0.22** | -0.05, 0.33, 0.22 | 53.0 -> 53.3 | -0.04 | 99/97 | 79/79 | 0/0 | -/- | 0.142 | below noise |
| [toggle:DepthOfField=false](../../../logs/sweeps/sweep-20261126-012221/p1_024_variant_DepthOfField.jpg) | true -> false | **0.17** | 0.17, 0.35, -0.17 | 52.7 -> 53.2 | 0.26 | 99/98 | 80/80 | 0/0 | -/- | 0.092 | below noise |
| [toggle:DistantGI=false](../../../logs/sweeps/sweep-20261126-012221/p1_014_variant_DistantGI.jpg) | true -> false | **0.10** | 0.10, -0.44, 0.26 | 52.9 -> 53.3 | -0.14 | 99/99 | 80/80 | 0/0 | -/- | 0.131 | below noise |
| [toggle:CharacterLightBlockers=false](../../../logs/sweeps/sweep-20261126-012221/p1_019_variant_CharacterLightBlockers.jpg) | true -> false | **0.09** | -0.24, 0.09, 0.30 | 52.8 -> 52.7 | 0.19 | 99/99 | 80/80 | 0/0 | -/- | 0.133 | below noise |
| [toggle:Hair=false](../../../logs/sweeps/sweep-20261126-012221/p1_016_variant_Hair.jpg) | true -> false | **0.06** | 0.20, 0.02, 0.06 | 53.0 -> 53.4 | 0.36 | 99/99 | 80/79 | 0/0 | -/- | 0.086 | below noise |
| [toggle:CharacterRimEnhancement=false](../../../logs/sweeps/sweep-20261126-012221/p1_018_variant_CharacterRimEnhancement.jpg) | true -> false | **0.03** | 0.08, 0.03, -0.33 | 53.5 -> 53.2 | -0.01 | 99/98 | 80/80 | 0/0 | -/- | 0.102 | below noise |
| [toggle:DistantFog=false](../../../logs/sweeps/sweep-20261126-012221/p1_004_variant_DistantFog.jpg) | true -> false | **-0.01** | -0.01, -0.04, 0.17 | 53.4 -> 53.5 | 0.07 | 99/99 | 80/80 | 0/0 | -/- | 0.126 | below noise |
| [toggle:RainMap=false](../../../logs/sweeps/sweep-20261126-012221/p1_029_variant_RainMap.jpg) | true -> false | **-0.03** | -0.03, -0.15, 0.32 | 51.6 -> 52.4 | -0.12 | 99/98 | 80/79 | 0/0 | -/- | 0.111 | below noise |
| [toggle:ContactShadows=false](../../../logs/sweeps/sweep-20261126-012221/p1_009_variant_ContactShadows.jpg) | true -> false | **-0.06** | -0.10, 0.38, -0.06 | 53.2 -> 53.3 | 0.17 | 99/99 | 80/79 | 0/0 | -/- | 0.069 | below noise |
| [toggle:ScreenSpacePlanarReflection=false](../../../logs/sweeps/sweep-20261126-012221/p1_007_variant_ScreenSpacePlanarReflection.jpg) | true -> false | **-0.06** | -0.06, 0.73, -0.09 | 53.5 -> 53.7 | 0.07 | 99/99 | 80/80 | 0/0 | -/- | 0.086 | below noise |
| [toggle:DynamicDecals=false](../../../logs/sweeps/sweep-20261126-012221/p1_015_variant_DynamicDecals.jpg) | true -> false | **-0.06** | -0.35, 0.55, -0.06 | 52.3 -> 52.9 | -0.21 | 99/99 | 80/79 | 0/0 | -/- | 0.065 | below noise |
| [toggle:ScreenSpaceHeatHaze=false](../../../logs/sweeps/sweep-20261126-012221/p1_027_variant_ScreenSpaceHeatHaze.jpg) | true -> false | **-0.07** | -0.05, -0.18, -0.07 | 53.2 -> 52.7 | -0.19 | 98/99 | 79/80 | 0/0 | -/- | 0.099 | below noise |
| [toggle:CharacterSubsurfaceScattering=false](../../../logs/sweeps/sweep-20261126-012221/p1_017_variant_CharacterSubsurfaceScattering.jpg) | true -> false | **-0.08** | -0.11, -0.08, 0.07 | 52.9 -> 52.7 | 0.11 | 99/99 | 80/80 | 0/0 | -/- | 0.099 | below noise |
| [toggle:CascadeShadows=false](../../../logs/sweeps/sweep-20261126-012221/p1_010_variant_CascadeShadows.jpg) | true -> false | **-0.09** | -0.22, 0.04, -0.09 | 53.1 -> 53.2 | 0.03 | 99/99 | 80/77 | 0/0 | -/- | 0.125 | below noise |
| [toggle:ConstrastAdaptiveSharpening=false](../../../logs/sweeps/sweep-20261126-012221/p1_030_variant_ConstrastAdaptiveSharpening.jpg) | true -> false | **-0.09** | -0.02, -0.09, -0.43 | 53.2 -> 52.5 | -0.33 | 99/99 | 80/80 | 0/0 | -/- | 0.088 | below noise |
| [toggle:DistantShadows=false](../../../logs/sweeps/sweep-20261126-012221/p1_012_variant_DistantShadows.jpg) | true -> false | **-0.10** | -0.31, 0.30, -0.10 | 53.3 -> 53.0 | -0.10 | 99/99 | 80/80 | 0/0 | -/- | 0.462 | below noise |
| [toggle:Bloom=true](../../../logs/sweeps/sweep-20261126-012221/p1_001_variant_Bloom.jpg) | true -> true | **-0.11** | -0.11, 0.17, -0.72 | 53.7 -> 53.4 | -0.40 | 99/99 | 80/80 | 0/0 | -/- | 0.054 | placebo |
| [toggle:RuntimeTangentUpdate=false](../../../logs/sweeps/sweep-20261126-012221/p1_020_variant_RuntimeTangentUpdate.jpg) | true -> false | **-0.17** | 0.01, -0.17, -0.32 | 53.3 -> 52.4 | -0.01 | 99/99 | 79/80 | 0/0 | -/- | 0.076 | below noise |
| [toggle:Distortion=false](../../../logs/sweeps/sweep-20261126-012221/p1_026_variant_Distortion.jpg) | true -> false | **-0.19** | -0.19, 0.29, -0.22 | 52.8 -> 53.2 | -0.26 | 98/99 | 80/80 | 0/0 | -/- | 0.070 | below noise |
| [toggle:DistantVolFog=false](../../../logs/sweeps/sweep-20261126-012221/p1_003_variant_DistantVolFog.jpg) | true -> false | **-0.21** | -0.21, 0.28, -0.43 | 53.2 -> 53.8 | -0.20 | 99/99 | 80/80 | 0/0 | -/- | 0.097 | below noise |
