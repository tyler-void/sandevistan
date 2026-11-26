# Shader diff: A = Cyberpunk2077_2026_11_26_17_42_19.ngfx-gputrace, B = Cyberpunk2077_2026_11_26_18_15_54.ngfx-gputrace

GPU action time per frame: A 25.93 ms (3 frames), B 16.96 ms (3 frames)

| queue / kind | A ms/frame | B ms/frame | A count | B count |
|---|---:|---:|---:|---:|
| ID3D12Device queue 0|copy | 0.66 | 0.60 | 136 | 165 |
| ID3D12Device queue 0|draw | 9.64 | 5.40 | 830 | 831 |
| ID3D12Device queue 0|dispatch | 9.66 | 3.88 | 116 | 112 |
| ID3D12Device queue 0|cu_launch_kernel | 4.08 | 6.31 | 17 | 13 |
| ID3D12Device queue 1|dispatch | 1.76 | 0.71 | 20 | 20 |
| ID3D12Device queue 1|copy | 0.13 | 0.05 | 2 | 2 |

Top 25 shaders by estimated ms in A; ratio B/A near 1 = resolution-independent, near the pixel ratio = scales with pixels.

| shader (hash) | stage | A ms | B ms | B/A | A stalls |
|---|---|---:|---:|---:|---|
| NVIDIA SDK/compute | compute | 4.883 | 7.413 | 1.52 | Math Pipe Throttle, Not Selected, Wait |
| e12176aac04188c2 | compute | 2.345 | 0.614 | 0.26 | Wait, Not Selected, Barrier |
| be8aec8a36fa32a6 | fragment | 1.857 | 0.468 | 0.25 | Wait, Long Scoreboard, Selected |
| 9b6e262370ea98a5 | compute | 1.624 | 0.463 | 0.29 | Not Selected, Wait, Selected |
| b938687e526553d8 | fragment | 1.531 | 0.517 | 0.34 | Long Scoreboard, Wait, Selected |
| 17aa5680c25f4ab7 | compute | 1.352 | 0.277 | 0.21 | Long Scoreboard, Wait, Selected |
| 2b92ca32abad010e | compute | 0.619 | 0.132 | 0.21 | Long Scoreboard, Not Selected, Selected |
| a91ab865d0270279 | fragment | 0.605 | 0.148 | 0.25 | Not Selected, Math Pipe Throttle, Wait |
| 26a8ca4c56e93794 | compute | 0.548 | 0.033 | 0.06 | Long Scoreboard, Immediate Constant Cache Miss, Miscellaneous |
| 0b3bef537fcf3740 | compute | 0.318 | 0.286 | 0.90 | Long Scoreboard, Miscellaneous, Wait |
| b195317ee1d9a110 | fragment | 0.316 | 0.303 | 0.96 | Not Selected, MIO Throttle, Long Scoreboard |
| 118cd4ab6347f731 | fragment | 0.306 | 0.076 | 0.25 | Texture Throttle, Long Scoreboard, Not Selected |
| a0949472a3ee908a | compute | 0.296 | 0.284 | 0.96 | Long Scoreboard, Wait, Miscellaneous |
| 2f6454280d576474 | fragment | 0.280 | 0.268 | 0.96 | Texture Throttle, Long Scoreboard, Wait |
| af3f6b049c549488 | compute | 0.247 | 0.238 | 0.96 | Long Scoreboard, Not Selected, Wait |
| 155c0bcf79053508 | compute | 0.232 | 0.222 | 0.96 | Long Scoreboard, Wait, Miscellaneous |
| 69db17d198c9591e | compute | 0.215 | 0.169 | 0.79 | Barrier, Long Scoreboard, Not Selected |
| a144886321e75a2f | fragment | 0.211 | 0.268 | 1.27 | MIO Throttle, Not Selected, Wait |
| 3d3987c0ccb4730f | compute | 0.210 | 0.050 | 0.24 | Long Scoreboard, Miscellaneous, Wait |
| 4d3bfe15a052722c | compute | 0.205 | 0.053 | 0.26 | Long Scoreboard, Not Selected, Wait |
| f12f8df545c28d30 | compute | 0.198 | 0.186 | 0.94 | Long Scoreboard, Short Scoreboard, Wait |
| 4f8e74866d0a62cd | fragment | 0.188 | 0.146 | 0.78 | Miscellaneous, Wait, Short Scoreboard |
| 68b0580c2279e4bb | fragment | 0.174 | 0.043 | 0.24 | Long Scoreboard, Not Selected, Immediate Constant Cache Miss |
| 059d69043dadd18b | compute | 0.172 | 0.030 | 0.18 | Long Scoreboard, Miscellaneous, Texture Throttle |
| ae5abb23507c90ac | vertex | 0.167 | 0.026 | 0.15 | Immediate Constant Cache Miss, Long Scoreboard, Selected |

Shaders in both traces: 373. Estimated A time in shaders that keep >= 85 % of their cost in B: 9.04 ms/frame.
