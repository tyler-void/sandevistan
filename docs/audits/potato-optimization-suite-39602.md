# Audit: Low-VRAM and Potato PC Optimization Suite 1.0.0 (Nexus 39602, Nov 2026)

Checked against the Cyberpunk 2077 **2.5** engine option dump (`data/gameoptions-2.5.txt`) by `tools/audit-ini.ps1` on 2026-11-25.
This audit is static: it shows whether each line *can* do anything and what it changes. It does not measure fps.

**33 keys: 6 DEAD (not in 2.5), 8 NO-OP (= default), 19 CHANGED (6 with a performance-risk note)**

Per file:

- `01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini`: 11 keys, 2 DEAD, 3 NO-OP, 6 CHANGED
- `02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini`: 11 keys, 2 DEAD, 3 NO-OP, 6 CHANGED
- `03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini`: 11 keys, 2 DEAD, 2 NO-OP, 7 CHANGED

| File | Status | Key | Change | Risk / note |
|---|---|---|---|---|
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange0` | 6.000000 -> 8.0, higher (1.33x) |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Rendering/Shadows/CascadeRange1` | same as default |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange2` | 50.000000 -> 45.0, lower (0.9x) |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange3` | 100.000000 -> 90.0, lower (0.9x) |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `LevelOfDetail/DecalsHideDistance` | 40.000000 -> 30.0, lower (0.75x) | keeps/draws less of the world loaded: possible pop-in |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/AsyncCompute/DynamicTexture` | true -> false |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 1400, higher (4.67x) | raises the per-frame streaming node cap 4.67x: more streaming work per frame (possible hitches) |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | DEAD | `Streaming/MinNodesPerFrame` |  |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Streaming/DistanceBoost` | same as default |  |
| 01_SteamDeck_Handheld/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | DEAD | `Streaming/MaxAllocatedBudget` |  |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Rendering/Shadows/CascadeRange0` | same as default |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange1` | 20.000000 -> 16.0, lower (0.8x) |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange2` | 50.000000 -> 40.0, lower (0.8x) |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange3` | 100.000000 -> 80.0, lower (0.8x) |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `LevelOfDetail/DecalsHideDistance` | 40.000000 -> 35.0, lower (0.88x) | keeps/draws less of the world loaded: possible pop-in |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/AsyncCompute/DynamicTexture` | true -> false |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 1200, higher (4x) | raises the per-frame streaming node cap 4x: more streaming work per frame (possible hitches) |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | DEAD | `Streaming/MinNodesPerFrame` |  |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Streaming/DistanceBoost` | same as default |  |
| 02_PotatoPC_LowVRAM/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | DEAD | `Streaming/MaxAllocatedBudget` |  |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange0` | 6.000000 -> 4.0, lower (0.67x) |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange1` | 20.000000 -> 12.0, lower (0.6x) |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange2` | 50.000000 -> 25.0, lower (0.5x) |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/Shadows/CascadeRange3` | 100.000000 -> 50.0, lower (0.5x) |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `LevelOfDetail/DecalsHideDistance` | 40.000000 -> 20.0, lower (0.5x) | keeps/draws less of the world loaded: possible pop-in |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Rendering/AsyncCompute/Enable` | same as default |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Rendering/AsyncCompute/DynamicTexture` | true -> false |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | CHANGED | `Streaming/MaxNodesPerFrame` | 300 -> 900, higher (3x) | raises the per-frame streaming node cap 3x: more streaming work per frame (possible hitches) |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | DEAD | `Streaming/MinNodesPerFrame` |  |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | NO-OP | `Streaming/DistanceBoost` | same as default |  |
| 03_UltraLow_ExtremeBoost/engine/config/platform/pc/PotatoOptimizer_Fwaadi.ini | DEAD | `Streaming/MaxAllocatedBudget` |  |  |

Status meanings:

- **DEAD:** the option is not in this game version, so the line is ignored.
- **NO-OP:** the value is the same as the game's default.
- **CHANGED:** a real change. Risk notes are heuristics based on names and values, not measurements.
- **UNVERIFIED:** the option dump could not confirm the name.

Duplicate keys within one file: the engine probably keeps the last value, which is unverified.
