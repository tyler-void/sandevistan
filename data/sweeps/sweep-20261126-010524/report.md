# Sweep sweep-20261126-010524

- Blocks: 37 (8 s measured each), variants: 9, passes: 2
- Baseline: median **18.58 ms** (= 53.8 fps), GPU utilisation 99%, board power 79.9 W
- Baseline spread over the whole run (drift + noise): SD 0.22 ms; min 18.13 / max 18.95 ms
- Noise floor: placebo paired-delta SD = 0.470 ms over 4 samples -> REAL threshold |median delta| > 1.41 ms with a consistent sign in every pass

saved ms = frame time the variant removes vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | VRAM MiB base/var | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| toggle:VolumetricFog=false | true -> false | **1.98** | 2.07, 1.90 | 53.3 -> 59.7 | 1.80 | 99/99 | 80/79 | 0/0 | 5806/5725 | 0.192 | REAL |
| toggle:SSAO=false | true -> false | **0.58** | 0.22, 0.93 | 53.7 -> 55.5 | 0.52 | 99/99 | 80/80 | 0/0 | 5752/5759 | 0.144 | below noise |
| setting:VolumetricFogResolution=Low | High -> Low | **0.44** | 0.70, 0.17 | 53.1 -> 54.4 | 0.53 | 99/99 | 80/80 | 0/0 | 5792/5732 | 0.080 | below noise |
| setting:ScreenSpaceReflectionsQuality=Off | Medium -> Off | **-0.05** | -0.06, -0.04 | 54.2 -> 54.1 | -0.11 | 99/99 | 80/80 | 0/0 | 5761/5742 | 0.055 | below noise |
| toggle:Bloom=true | true -> true | **-0.10** | -0.05, -0.15 | 54.5 -> 54.2 | -0.20 | 99/99 | 80/81 | 0/0 | 5744/5757 | 0.061 | placebo |
| setting:CascadedShadowsResolution=Low | High -> Low | **-0.12** | -0.12, -0.11 | 53.9 -> 53.5 | -0.22 | 99/99 | 80/79 | 0/0 | 5706/5725 | 0.071 | below noise |
| setting:DLSS=Balanced | Quality -> Balanced | **-0.26** | -0.40, -0.11 | 54.2 -> 53.5 | -0.63 | 99/99 | 80/79 | 0/0 | 5729/5781 | 0.090 | below noise |
| setting:CrowdDensity=High | Medium -> High | **-0.29** | -0.26, -0.31 | 54.0 -> 53.2 | -0.52 | 99/99 | 80/80 | 0/0 | 5776/5749 | 0.080 | below noise |
| toggle:Hair=true | true -> true | **-0.42** | -0.95, 0.11 | 53.8 -> 52.7 | -0.46 | 99/97 | 80/79 | 0/0 | 5815/5825 | 0.053 | placebo |
