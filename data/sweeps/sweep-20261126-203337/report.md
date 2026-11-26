# Sweep sweep-20261126-203337

- Blocks: 39 (20 s measured each), variants: 3, passes: 6
- Baseline: median **18.11 ms** (= 55.2 fps), GPU utilisation 85%, board power 79.7 W
- Baseline spread over the whole run (drift + noise): SD 0.92 ms; min 16.37 / max 18.81 ms
- Noise floor (from NOT-APPLIED variants (no placebo in this run: weaker control)): paired-delta SD = - ms over 0 samples -> REAL threshold |median delta| > 0.30 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

## Location: jp_jigjig_street

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvLoadFixMode=1 | 0 -> 1 | **0.03** | -0.11, 0.05, 0.02, 0.03, -0.06, 0.29 | 0.07 | [-0.19, 0.11] | 60.6 -> 60.8 | -0.01 | 99/99 | 80/80 | 0/0 | 4954/4944 | - | below noise |

## Location: cc_arasaka_tower_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvLoadFixMode=1 | 0 -> 1 | **-0.25** | -0.32, -0.07, -0.27, -0.38, 0.31, -0.23 | -0.27 | [-0.11, 0.43] | 54.5 -> 53.9 | -0.38 | 71/70 | 79/80 | 0/0 | 4635/4627 | - | below noise |

## Location: kb_kabuki_market_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvLoadFixMode=1 | 0 -> 1 | **0.10** | -0.09, 0.51, 0.06, -0.35, 0.31, 0.15 | 0.38 | [-0.41, 0.22] | 55.5 -> 55.7 | -0.02 | 84/85 | 80/80 | 0/0 | 4933/4935 | - | below noise |

## Stall episodes (blocks with > 5 frames over 50 ms)

- none

## Hitches vs VRAM budget (sdv_vram)

- Frames > 50 ms in measured blocks: **3** (worst 151 ms)
- Share of hitches with game VRAM >= 95 % of the DXGI budget: **67 %**, against **54 %** of all 10 Hz samples in the run (12096 samples; loading screens included)
- Excluding stall-episode blocks: **3** hitches remain; 67 % of them near the budget
- Budget seen: 4925-5226 MB; peak game usage 5079 MB; non-local (system memory) 636-700 MB
- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.
  - location L1: 1 hitches, median 125 ms, VRAM 4958/5087 MB
  - location L2: 1 hitches, median 127 ms, VRAM 4641/5087 MB
  - location L3: 1 hitches, median 151 ms, VRAM 4962/5087 MB
