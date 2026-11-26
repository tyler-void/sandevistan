# Nsight GPU Trace summary: Jig-Jig Street (sweep-20261126-122455)

The raw trace (37 MB) is kept outside git in logs\nsight\, because it contains the machine name.

**Capture settings:** Nsight Graphics 2026.4 GPU Trace, 3 frames, clocks unaltered (80 W cap), DLSS Quality Transformer, crowds Medium.

**Machine state during the trace:** 3440x1440, driver 610.88, VRAM 5013/5114 MiB requested (98 %), 128 MiB demoted.

- **GPU frame:** 22.3 / 23.0 / 22.9 ms.
- **D3D markers:** only `nv.ngx.dlss.Evaluate` (DLSS's own), at 4.20-4.25 ms per frame. The game emits no markers of its own.
- **Utilisation:** graphics engine active 99.3-99.4 %; SM throughput 47 % of peak; L1/texture throughput 25 % of peak; async-copy engine idle.

**Per frame, sum of action durations, from ngfx-mcp `actions` (3,290 actions / 3 frames):**

| Queue / kind | ms per frame | actions per frame |
|---|---:|---:|
| direct, draw | 9.35 | 803 |
| direct, dispatch | 7.69 | 116 |
| direct, cu_launch_kernel (DLSS) | 4.22 | 17 |
| direct, copy | 0.73 | 139 |
| async compute, dispatch (overlaps) | 2.14 | 20 |
| async compute, copy | 0.16 | 2 |

The direct queue sums to 22.0 ms, matching the GPU frame.

**Largest single actions** (each appears once per frame; ids are per-frame action ordinals):

| Action | Duration |
|---|---:|
| dispatch | 1.81-1.86 ms |
| DLSS kernel | 1.80-1.86 ms |
| draw (likely full-screen) | 1.48-1.50 ms |
| dispatch | 1.19-1.23 ms |
| dispatch | 0.99-1.02 ms |
| draws | 0.47-0.62 ms |
| async dispatches | 0.53-0.60 ms |

**Not available:** the shader profiler returned 447 rows with sample share 0 and no hash, so no samples were collected in this trace. That is not a measurement of zero.