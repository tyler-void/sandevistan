# Audit: Stutter Fix and Streaming Optimizer 1.0.0 (Nexus 39495, Nov 2026)

Checked against the Cyberpunk 2077 **2.5** engine option dump (`data/gameoptions-2.5.txt`) by `tools/audit-ini.ps1` on 2026-11-25.
This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps.

**21 keys: 3 DEAD (not in 2.5), 3 NO-OP (= default), 15 CHANGED (12 with a performance-risk note)**

Per file:

- `01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini`: 7 keys, 1 DEAD, 2 NO-OP, 4 CHANGED
- `02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini`: 7 keys, 1 DEAD, 0 NO-OP, 6 CHANGED
- `03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini`: 7 keys, 1 DEAD, 1 NO-OP, 5 CHANGED

| File | Status | Key | Change | Risk / note |
|---|---|---|---|---|
| 01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini | NO-OP | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | same as default |  |
| 01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini | NO-OP | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | same as default |  |
| 01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | 1 -> 2, higher (2x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| 01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 3500, higher (7x) |  |
| 01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 2200, higher (7.33x) | raises the per-frame streaming node cap 7.33x: more streaming work per frame (possible hitches) |
| 01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/MinStreamingDistance` | 1.000000 -> 60.000000, higher (60x) | keeps/draws more of the world loaded: more memory and VRAM |
| 01 - Balanced (4GB - 6GB VRAM - RTX 3050, GTX 1660)/engine/config/platform/pc/StutterFix_Fwaadi.ini | DEAD | `Rendering/AsyncCompute` | 'Rendering/AsyncCompute' is a section, not an option (did the author mean e.g. Rendering/AsyncCompute/Enable?) |  |
| 02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | 2 -> 3, higher (1.5x) | reserves more threads away from loading: slower streaming, less contention with frame jobs |
| 02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> 4, higher (2x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| 02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | 1 -> 3, higher (3x) | more resource-loading threads: faster streaming, more CPU contention (weak CPUs may hitch) |
| 02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 6000, higher (12x) |  |
| 02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 4000, higher (13.33x) | raises the per-frame streaming node cap 13.33x: more streaming work per frame (possible hitches) |
| 02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/MinStreamingDistance` | 1.000000 -> 80.000000, higher (80x) | keeps/draws more of the world loaded: more memory and VRAM |
| 02 - High-End (8GB+ VRAM - RTX 3070, 4070+)/engine/config/platform/pc/StutterFix_Fwaadi.ini | DEAD | `Rendering/AsyncCompute` | 'Rendering/AsyncCompute' is a section, not an option (did the author mean e.g. Rendering/AsyncCompute/Enable?) |  |
| 03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `ResourceLoaderThrottler/FloodMinNonLoadingThreads` | 2 -> 1, lower (0.5x) | reserves fewer threads away from loading: faster streaming, more contention with frame jobs |
| 03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `ResourceLoaderThrottler/StreamMaxLoadingThreads` | 2 -> 1, lower (0.5x) | fewer resource-loading threads: slower streaming / more pop-in on multi-core CPUs |
| 03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini | NO-OP | `ResourceLoaderThrottler/TrickleMaxLoadingThreads` | same as default |  |
| 03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/EditorThrottledMaxNodesPerFrame` | 500 -> 2000, higher (4x) |  |
| 03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 1400, higher (4.67x) | raises the per-frame streaming node cap 4.67x: more streaming work per frame (possible hitches) |
| 03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini | CHANGED | `Streaming/MinStreamingDistance` | 1.000000 -> 45.000000, higher (45x) | keeps/draws more of the world loaded: more memory and VRAM |
| 03 - Low VRAM Potato & Handhelds (Steam Deck, 4GB GPUs)/engine/config/platform/pc/StutterFix_Fwaadi.ini | DEAD | `Rendering/AsyncCompute` | 'Rendering/AsyncCompute' is a section, not an option (did the author mean e.g. Rendering/AsyncCompute/Enable?) |  |

Status meanings:

- **DEAD:** the option is not in this game version, so the line is ignored.
- **NO-OP:** the value is the same as the game's default.
- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements.
- **UNVERIFIED:** the option dump could not confirm the name.

Duplicate keys within one file: the engine probably keeps the last value, which is unverified.
