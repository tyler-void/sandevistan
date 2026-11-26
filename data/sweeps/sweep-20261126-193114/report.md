# Sweep sweep-20261126-193114

- Blocks: 27 (10 s measured each), variants: 3, passes: 2
- Baseline: median **29.43 ms** (= 34.0 fps), GPU utilisation 97%, board power 79.9 W
- Baseline spread over the whole run (drift + noise): SD 2.19 ms; min 24.74 / max 31.22 ms
- Noise floor (from NOT-APPLIED variants (no placebo in this run: weaker control)): paired-delta SD = - ms over 0 samples -> REAL threshold |median delta| > 0.30 ms with a consistent sign in every pass

saved ms = MEDIAN (p50) frame time the variant removes (robust to hitch frames; mean differences can be dominated by a few 100 ms hitches) vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

FLIP = perceptual difference of the pass-1 screenshots (placebo pairs = noise level). hitches = frames > 50 ms per block (median over passes). VRAM = peak MiB in the block.

## Location: jp_jigjig_street

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| multi:AllShadowsOff=- | true+true+true -> false+false+false | **1.00** | 1.35, 0.65 | 1.06 | - | 33.7 -> 34.9 | 1.14 | 99/99 | 79/80 | 0/0 | 5272/5124 | - | REAL (2 pair storm-excluded) |

## Location: cc_arasaka_tower_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| multi:AllShadowsOff=- | true+true+true -> false+false+false | **-** |  | 0.00 | - | - -> - | - | -/- | -/- | 13/7 | -/- | - | storm (all pairs excluded) |

## Location: kb_kabuki_market_ft

| Variant | engine readback | saved ms (median) | per pass | saved ms, clock-normalised | 95 % CI of mean delta | fps base -> var | p95 saved | GPU % base/var | W base/var | hitches base/var | game VRAM MB base/var (sdv_vram) | FLIP | verdict |
|---|---|---:|---|---:|---|---|---:|---|---|---|---|---:|---|
| multi:AllShadowsOff=- | true+true+true -> false+false+false | **-** |  | 0.00 | - | - -> - | - | -/- | -/- | 11/11 | -/- | - | storm (all pairs excluded) |

## Stall episodes (blocks with > 5 frames over 50 ms)

| location | block | p50 ms | frames > 50 / > 100 ms | change just before |
|---|---|---:|---|---|
| jp_jigjig_street | L1_p1_001_variant_AllShadowsOff | 29.1 | 72 / 2 | AllShadowsOff variant applied |
| jp_jigjig_street | L1_p3_001_variant_AllShadowsOff | 29.6 | 6 / 1 | AllShadowsOff variant applied |
| cc_arasaka_tower_ft | L2_p1_001_variant_AllShadowsOff | 24.9 | 29 / 25 | AllShadowsOff variant applied |
| cc_arasaka_tower_ft | L2_p2_001_baseline_AllShadowsOff | 25.0 | 41 / 0 | AllShadowsOff restored (after its variant block) |
| cc_arasaka_tower_ft | L2_p3_001_variant_AllShadowsOff | 24.4 | 13 / 9 | AllShadowsOff variant applied |
| cc_arasaka_tower_ft | L2_p4_001_baseline_AllShadowsOff | 24.9 | 25 / 0 | AllShadowsOff restored (after its variant block) |
| kb_kabuki_market_ft | L3_p1_001_variant_AllShadowsOff | 27.0 | 21 / 16 | AllShadowsOff variant applied |
| kb_kabuki_market_ft | L3_p2_001_baseline_AllShadowsOff | 27.9 | 23 / 0 | AllShadowsOff restored (after its variant block) |
| kb_kabuki_market_ft | L3_p3_001_variant_AllShadowsOff | 27.0 | 22 / 0 | AllShadowsOff variant applied |
| kb_kabuki_market_ft | L3_p4_001_baseline_AllShadowsOff | 27.8 | 21 / 0 | AllShadowsOff restored (after its variant block) |

- 6 x after: AllShadowsOff variant applied
- 4 x after: AllShadowsOff restored (after its variant block)

## Hitches vs VRAM budget (sdv_vram)

- Frames > 50 ms in measured blocks: **273** (worst 202 ms)
- Share of hitches with game VRAM >= 95 % of the DXGI budget: **95 %**, against **91 %** of all 10 Hz samples in the run (7142 samples; loading screens included)
- Excluding stall-episode blocks: **0** hitches remain; - % of them near the budget
- Budget seen: 4899-5226 MB; peak game usage 5441 MB; non-local (system memory) 636-741 MB
- Reading: if hitches sit near the budget far more often than the baseline share, VRAM pressure is a likely cause. If the shares are similar, look elsewhere (streaming, CPU, BLAS). Correlation only; non-local also includes normal upload heaps.
  - location L1: 78 hitches, median 55 ms, VRAM 5111/5087 MB
  - location L2: 108 hitches, median 71 ms, VRAM 4932/5087 MB
  - location L3: 87 hitches, median 71 ms, VRAM 5143/5087 MB
