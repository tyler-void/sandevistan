# Optimization pack audits (Cyberpunk 2077 2.5)

Each audit checks every line of a performance "optimization" pack against the **actual engine options of game 2.5**: the 1,537 options in `data/gameoptions-2.5.txt`, dumped from the running game with CET.

The audits are **static**. They show whether each line *can* do anything and what it changes, not how many fps it gains or loses. Measured results come later from `tools/autobench.ps1`.

| Status | Meaning |
|---|---|
| DEAD | The option does not exist in 2.5. The game ignores the line. |
| NO-OP | The value equals the game's default. The line changes nothing (sometimes on purpose: see notes). |
| CHANGED | A real change. Risk notes are name/value heuristics, not measurements. |
| UNVERIFIED | The dump can't confirm the name (one dump line is truncated). |

## Results (audited 2026-11-25)

| Pack | Version | Lines | DEAD | NO-OP | CHANGED | Perf-risk notes | Report |
|---|---|---|---|---|---|---|---|
| General AIO Optimization(s) (Nexus 786) | 1.01, Jan 2021 | 36 | 1 | 6 | 29 | 11 | [report](general-aio-optimization-786.md) |
| CPU Optimization, Classic (Nexus 23053) | 3.0.1, Aug 2025 | 127 | 5 | 30 | 91 | 8 | [report](cpu-optimization-classic-23053.md) |
| Engine Oil (Nexus 23394), all 5 presets + enforced ini | 4.06.00, Nov 2025 | 138 | 1 | 70 | 67 | 23 | [report](engine-oil-23394.md) |
| NVMe Power Tweaks and Stutter Aid (Nexus 26578) | 1.04, Feb 2026 | 38 | 1 | 13 | 24 | 6 | [report](nvme-power-tweaks-26578.md) |
| OAI Tweaks (Nexus 23257), tweaks + sanitizer | 1.26, Apr 2026 | 112 | 1 | 58 | 53 | 14 | [report](oai-tweaks-23257.md) |
| Low-VRAM and Potato PC Optimization Suite (Nexus 39602), 3 variants | 1.0.0, Nov 2026 | 33 | 6 | 8 | 19 | 6 | [report](potato-optimization-suite-39602.md) |
| Stutter Fix and Streaming Optimizer (Nexus 39495), 3 variants | 1.0.0, Nov 2026 | 21 | 3 | 3 | 15 | 12 | [report](stutter-fix-streaming-optimizer-39495.md) |
| **Total** | | **505** | **18** | **188** | **298** | | |

Multi-variant packs count every variant's lines. Users install only one variant.

## What the audits found

**Dead keys spread between packs.**
- `Rendering/AsyncCompute/ExtendedDuringSSR` is set in three separate packs (Engine Oil, NVMe Power Tweaks, OAI Tweaks) and does not exist in 2.5.
- `CrowdMovement/SingleThread` from the 2021 AIO pack reappears in CPU Optimization (2025).
- CPU Optimization also sets two lowercase keys that match no engine option (`CrowdMovement/crowd_navigation_adjustment`, `crowd_repath_timer`).

**Section written as an option.**
- Every variant of Stutter Fix and Streaming Optimizer sets `Rendering/AsyncCompute = ...`. That is a section name; the switch inside it is `Rendering/AsyncCompute/Enable`, so the line does nothing.
- Every variant of the Potato Optimization Suite sets `Streaming/MinNodesPerFrame` and `Streaming/MaxAllocatedBudget`, neither of which exists. That is 2 of its 11 lines per variant.

**Throttles removed, not tuned.**
- NVMe Power Tweaks sets the four per-frame streaming time limits to 999, as the 2021 AIO pack did.
- The 2.5 defaults are 0.5 / 2 / 1 / 6 ms. These limits keep world streaming from taking over a frame, so 999 effectively removes them.

**Variant names vs. what the lines do.**
- The "Low VRAM Potato & Handhelds" variant of Stutter Fix raises `Streaming/MinStreamingDistance` from 1 to 45. That keeps more of the world loaded, which works against low VRAM. It also halves the loading threads.
- The "High-End" variant raises `MaxNodesPerFrame` 13x (300 → 4000).
- All three Potato Suite variants raise `MaxNodesPerFrame` 3–4.7x.
- These are heuristic readings. Measurements will settle them.

**Deliberate NO-OPs (not a flaw).**
- OAI's `Sanitizer` file sets 53 of its 54 lines to the game defaults. That is intentional: it resets values other mods may have changed.
- Engine Oil's DEFAULT preset is 23 of 24 defaults, by design.
- Engine Oil's timing profiles stay bounded: TimeLimitStreamedPerFrame goes from 6 ms up to 12 ms at most.

**Changes that are real and plausible GPU savers.**
- The Potato Suite shortens shadow cascade ranges (for example 100 → 50 m for the last cascade) and decal draw distance.
- These are the kind of lines worth measuring for cost against the visual change.

## Caveats

- **What "DEAD" means:** "not in the 2.5 option dump". The dump came from `GameOptions.Dump()` and is the engine's registered option list. An ini key outside it has no option to set.
- **Engine Oil is a CET mod.** Its presets were converted to ini form with `tools/convert-engineoil-presets.ps1` (same section/key mapping as its own `expert_options.lua`). It applies values live through `GameOptions`.
- **Ini load order is not modelled.** It matters when several packs or files set the same key.
- **No fps claims.** Nothing here says a pack makes the game faster or slower. That requires `tools/autobench-batch.ps1` runs with a noise floor.

## Reproduce

```powershell
# any ini / folder / zip / rar / 7z
& tools\audit-ini.ps1 -Path "mods\<pack archive>" -Report docs\audits\<name>.md -Title "<Pack> <version> (Nexus <id>)"

# Engine Oil: convert first
& tools\convert-engineoil-presets.ps1 -Source <extracted Engine Oil folder> -Out <empty folder>
& tools\audit-ini.ps1 -Path <that folder> -Report docs\audits\engine-oil-23394.md -Title "Engine Oil 4.06.00 (Nexus 23394)"
```
