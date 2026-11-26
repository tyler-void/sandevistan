# Sweep sweep-20261126-040644

- Blocks: 27 (8 s measured each), variants: 6, passes: 2
- Baseline: median **19.91 ms** (= 50.2 fps), GPU utilisation 98%, board power 79.9 W
- Baseline spread over the whole run (drift + noise): SD 0.27 ms; min 19.49 / max 20.38 ms
- Noise floor: placebo paired-delta SD = 0.232 ms over 12 samples -> REAL threshold |median delta| > 0.70 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

## Location: start_save

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| toggle:Hair=true | true -> true | **-0.06** | -0.17, 0.05 | 50.3 -> 50.2 | -0.41 | 99/99 | 80/80 | 0/0 | 5151/5169 | - | placebo |
| toggle:Bloom=true | true -> true | **-0.16** | -0.16, -0.16 | 50.2 -> 49.8 | -0.18 | 96/99 | 80/80 | 1/0 | 5209/5172 | - | placebo |

## Location: kb_kabuki_market_ft

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| toggle:Hair=true | true -> true | **0.30** | 0.10, 0.50 | 48.8 -> 49.5 | 0.15 | -/- | -/- | 0/0 | 5170/5146 | - | placebo |
| toggle:Bloom=true | true -> true | **-0.30** | -0.42, -0.18 | 49.8 -> 49.1 | -0.23 | -/- | -/- | 0/0 | 5160/5157 | - | placebo |

## Location: bl_sunset_motel_ext

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---|---:|---|---|---|---|---:|---|
| toggle:Hair=true | true -> true | **-0.04** | -0.01, -0.06 | 50.5 -> 50.4 | -0.23 | 98/99 | 80/80 | 0/0 | 4813/4823 | - | placebo |
| toggle:Bloom=true | true -> true | **-0.06** | -0.25, 0.12 | 50.4 -> 50.3 | 0.06 | 98/97 | 80/80 | 0/0 | 4827/4819 | - | placebo |

## Stall episodes (blocks with > 5 frames over 50 ms)

- none

## Hitches vs VRAM budget (sdv_vram)

- Frames > 50 ms in measured blocks: **1** (worst 165 ms)
- Share of hitches with game VRAM >= 95 % of the DXGI budget: **100 %**, against **74 %** of all 10 Hz samples in the run (9471 samples; loading screens included)
- Excluding stall-episode blocks: **1** hitches remain; 100 % of them near the budget
- Budget seen: 4767-5226 MB; peak game usage 5480 MB; non-local (system memory) 637-725 MB
- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.
  - location L1: 1 hitches, median 165 ms, VRAM 4902/5014 MB
