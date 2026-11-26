# Sweep sweep-20261126-011905

- Blocks: 3 (10 s measured each), variants: 1, passes: 1
- Baseline: median **18.77 ms** (= 53.3 fps), GPU utilisation 100%, board power 79.7 W
- Baseline spread over the whole run (drift + noise): SD 0.46 ms; min 18.45 / max 19.10 ms
- Noise floor: placebo paired-delta SD = - ms over 1 samples -> REAL threshold |median delta| > 0.30 ms with a consistent sign in every pass

saved ms = frame time the variant removes vs the baseline right before it (negative = the variant costs more). p95 = 95th-percentile frame time (stutter side).

| Variant | engine readback | saved ms (median) | per pass | fps base -> var | p95 saved | GPU % base/var | W base/var | verdict |
|---|---|---:|---|---|---:|---|---|---|
| toggle:Bloom=true | true -> true | **-0.37** | -0.37 | 54.2 -> 53.1 | -0.71 | 99/99 | 79/80 | placebo |
