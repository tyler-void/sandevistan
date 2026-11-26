# Sweep sweep-20261126-175821

- Blocks: 27 (10 s measured each), variants: 3, passes: 4
- Baseline: median **22.04 ms** (= 45.4 fps), GPU utilisation 98%, board power 79.9 W
- Baseline spread over the whole run (drift + noise): SD 1.10 ms; min 20.02 / max 22.74 ms
- Noise floor (from NOT-APPLIED variants (no placebo in this run: weaker control)): paired-delta SD = - ms over 0 samples -> REAL threshold |median delta| > 0.30 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

## Location: jp_jigjig_street

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvBarrierMode=2 | 1 -> 2 | **0.15** | 0.34, 0.17, 0.12, 0.09 | 0.44 | [-0.36, -0.01] | 44.1 -> 44.6 | 0.14 | 98/98 | 81/80 | 0/0 | 5033/5031 | - | below noise |

## Location: cc_arasaka_tower_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvBarrierMode=2 | 1 -> 2 | **0.06** | 0.12, 0.21, 0.00, -0.02 | 0.23 | [-0.25, 0.10] | 49.7 -> 49.9 | -0.11 | 97/97 | 80/79 | 0/0 | 4762/4764 | - | below noise |

## Location: kb_kabuki_market_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| native:SdvBarrierMode=2 | 1 -> 2 | **0.04** | -0.32, 0.02, 0.11, 0.05 | -0.07 | [-0.27, 0.34] | 45.2 -> 45.3 | -0.13 | 98/98 | 79/79 | 0/0 | 4999/5000 | - | below noise |

## Stall episodes (blocks with > 5 frames over 50 ms)

- none

## Hitches vs VRAM budget (sdv_vram)

- Frames > 50 ms in measured blocks: **0** (worst - ms)
- Share of hitches with game VRAM >= 95 % of the DXGI budget: **- %**, against **79 %** of all 10 Hz samples in the run (6643 samples; loading screens included)
- Excluding stall-episode blocks: **0** hitches remain; - % of them near the budget
- Budget seen: 4848-5226 MB; peak game usage 5276 MB; non-local (system memory) 639-723 MB
- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.
