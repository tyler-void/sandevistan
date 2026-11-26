# Shader diff: A = Cyberpunk2077_2026_11_26_17_42_19.ngfx-gputrace, B = Cyberpunk2077_2026_11_26_18_24_08.ngfx-gputrace

GPU action time per frame: A 25.93 ms (3 frames), B 20.55 ms (3 frames)

| queue / kind | A ms/frame | B ms/frame | A count | B count |
|---|---:|---:|---:|---:|
| ID3D12Device queue 0|copy | 0.66 | 0.66 | 136 | 131 |
| ID3D12Device queue 0|draw | 9.64 | 8.55 | 830 | 790 |
| ID3D12Device queue 0|dispatch | 9.66 | 5.28 | 116 | 108 |
| ID3D12Device queue 0|cu_launch_kernel | 4.08 | 4.05 | 17 | 16 |
| ID3D12Device queue 1|dispatch | 1.76 | 1.95 | 20 | 20 |
| ID3D12Device queue 1|copy | 0.13 | 0.05 | 2 | 2 |

Top 20 shaders by estimated ms in A; ratio B/A near 1 = resolution-independent, near the pixel ratio = scales with pixels.

| shader (hash) | stage | A ms | B ms | B/A | A stalls |
|---|---|---:|---:|---:|---|
| NVIDIA SDK/compute | compute | 4.883 | 4.701 | 0.96 | Math Pipe Throttle, Not Selected, Wait |
| e12176aac04188c2 | compute | 2.345 | 0.000 | 0.00 | Wait, Not Selected, Barrier |
| be8aec8a36fa32a6 | fragment | 1.857 | 1.768 | 0.95 | Wait, Long Scoreboard, Selected |
| 9b6e262370ea98a5 | compute | 1.624 | 1.642 | 1.01 | Not Selected, Wait, Selected |
| b938687e526553d8 | fragment | 1.531 | 1.383 | 0.90 | Long Scoreboard, Wait, Selected |
| 17aa5680c25f4ab7 | compute | 1.352 | 1.169 | 0.86 | Long Scoreboard, Wait, Selected |
| 2b92ca32abad010e | compute | 0.619 | 0.594 | 0.96 | Long Scoreboard, Not Selected, Selected |
| a91ab865d0270279 | fragment | 0.605 | 0.562 | 0.93 | Not Selected, Math Pipe Throttle, Wait |
| 26a8ca4c56e93794 | compute | 0.548 | 0.034 | 0.06 | Long Scoreboard, Immediate Constant Cache Miss, Miscellaneous |
| 0b3bef537fcf3740 | compute | 0.318 | 0.322 | 1.01 | Long Scoreboard, Miscellaneous, Wait |
| b195317ee1d9a110 | fragment | 0.316 | 0.304 | 0.96 | Not Selected, MIO Throttle, Long Scoreboard |
| 118cd4ab6347f731 | fragment | 0.306 | 0.076 | 0.25 | Texture Throttle, Long Scoreboard, Not Selected |
| a0949472a3ee908a | compute | 0.296 | 0.290 | 0.98 | Long Scoreboard, Wait, Miscellaneous |
| 2f6454280d576474 | fragment | 0.280 | 0.271 | 0.97 | Texture Throttle, Long Scoreboard, Wait |
| af3f6b049c549488 | compute | 0.247 | 0.261 | 1.06 | Long Scoreboard, Not Selected, Wait |
| 155c0bcf79053508 | compute | 0.232 | 0.226 | 0.98 | Long Scoreboard, Wait, Miscellaneous |
| 69db17d198c9591e | compute | 0.215 | 0.089 | 0.42 | Barrier, Long Scoreboard, Not Selected |
| a144886321e75a2f | fragment | 0.211 | 0.270 | 1.28 | MIO Throttle, Not Selected, Wait |
| 3d3987c0ccb4730f | compute | 0.210 | 0.000 | 0.00 | Long Scoreboard, Miscellaneous, Wait |
| 4d3bfe15a052722c | compute | 0.205 | 0.224 | 1.09 | Long Scoreboard, Not Selected, Wait |

Shaders in both traces: 373. Estimated A time in shaders that keep >= 85 % of their cost in B: 19.03 ms/frame.
