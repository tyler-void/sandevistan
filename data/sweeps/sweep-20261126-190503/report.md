# Sweep sweep-20261126-190503

- Blocks: 27 (10 s measured each), variants: 3, passes: 4
- Baseline: median **27.40 ms** (= 36.5 fps), GPU utilisation 99%, board power 80.1 W
- Baseline spread over the whole run (drift + noise): SD 2.12 ms; min 24.13 / max 29.32 ms
- Noise floor (from NOT-APPLIED variants (no placebo in this run: weaker control)): paired-delta SD = - ms over 0 samples -> REAL threshold |median delta| > 0.30 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

## Location: jp_jigjig_street

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvShaderSwapMode=1 | 0 -> 1 | **0.06** | 0.10, 0.01, 0.37, -0.12 | 0.03 | [-0.42, 0.24] | 34.3 -> 34.4 | 0.18 | 99/99 | 80/80 | 0/0 | 5243/5221 | - | below noise |

## Location: cc_arasaka_tower_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvShaderSwapMode=1 | 0 -> 1 | **-0.07** | -0.01, -0.25, -0.13, 0.09 | 0.02 | [-0.16, 0.31] | 41.3 -> 41.1 | -0.01 | 98/98 | 80/80 | 0/0 | 4959/4955 | - | below noise |

## Location: kb_kabuki_market_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvShaderSwapMode=1 | 0 -> 1 | **0.07** | 0.08, 0.00, 0.35, 0.06 | 0.09 | [-0.37, 0.12] | 36.6 -> 36.9 | 0.10 | 99/99 | 80/80 | 0/0 | 5148/5152 | - | below noise |

## Stall episodes (blocks with > 5 frames over 50 ms)

- none

## Hitches vs VRAM budget (sdv_vram)

- Frames > 50 ms in measured blocks: **0** (worst - ms)
- Share of hitches with game VRAM >= 95 % of the DXGI budget: **- %**, against **95 %** of all 10 Hz samples in the run (6664 samples; loading screens included)
- Excluding stall-episode blocks: **0** hitches remain; - % of them near the budget
- Budget seen: 4897-5226 MB; peak game usage 5443 MB; non-local (system memory) 636-735 MB
- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.
