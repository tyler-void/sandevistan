# sandevistan

> A research log: making Cyberpunk 2077 feel better to play on limited hardware, from outside the engine.

The whole journey has one purpose: to make Cyberpunk 2077 (patch 2.5, REDengine 4) **feel better to play on limited hardware**, an 80 W laptop GPU, by finding and fixing engine-level inefficiencies, not by lowering settings. A steady 60 fps was the dream that started it; the measurements say that dream is out of reach here, and they also show what is not. This log documents the method, the tools, the results that held up, and (the larger part) the ideas that did not work. Negative results are kept on purpose.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/img/kpi-dark.svg">
  <img src="docs/img/kpi-light.svg" alt="Headline numbers: autosave freeze minus 26 percent; loader scratch buffer 254 to 1.1 microseconds; 8 render ideas measured as noise; 77 D3D12 methods hooked">
</picture>

**Short version:** two real engine flaws in the autosave path were found and fixed (the freeze is 26 % shorter, with byte-identical saves). A third, in the streaming loader, was found and fixed: it removes about 170 s of wasted CPU work per session, but changes nothing the player can see. Every rendering-side idea we tried measured as noise. The renderer turned out to be well engineered, and the honest conclusion is that this hardware cannot reach 60 fps at native resolution through outside fixes.

## Credit where it is due: the engine team

The deeper we looked, the more careful engineering we found. Things we expected to be flaws turned out to be already solved by CD PROJEKT RED's engineers:

- **Volumetric fog shader:** it already uses wave-scalarised light loops (`WaveReadLaneFirst` peeling) and cooperative per-group light culling. That is the technique outside reviewers proposed to us as a "fix".
- **Memory:** transient render targets are already aliased (3.0 GB of resources in 1.94 GB of heaps), HDR targets already use the compact 32-bit format, and textures are fully block-compressed.
- **Shadows:**
  - per-cascade caster culling against convex volumes and an occlusion buffer;
  - distant shadows amortised over frames;
  - local shadow maps split into static and dynamic slices;
  - time-of-day visibility baking (their SIGGRAPH 2021 talk, "Shadows Optimizations in Cyberpunk 2077").

  All of it together costs under 1 ms of frame time here.
- **Barriers:** resource barriers are already batched (2.8 per call; only 6 % of calls are adjacent).
- **Modding support:** they ship an address database with over a million named function addresses, and official script sources through REDmod. None of this work would have been possible without them.

A game this large, running a dense open world in 22 ms per frame on a 6 GB laptop GPU, is an achievement. The few flaws we found sit in cold paths: save serialisation and loader scratch buffers.

## Hardware and baseline

| | |
|---|---|
| Laptop | Acer Predator Triton 500 SE |
| CPU / GPU | i7-11800H / RTX 3060 Laptop 6 GB at stock ~80 W |
| Display | 3440x1440, HDMI (fixed refresh) |
| Game | Cyberpunk 2077 2.5, High-class settings, crowd density Medium, no ray tracing |

Crowded-street frame rate, measured in the open world:

| Mode | fps |
|---|---|
| Native, no upscaler | 34-41 |
| DLSS Transformer Quality | ~45 |
| DLSS Transformer Balanced | ~53 |
| DLSS CNN Balanced | ~60 |

## What worked

| Finding | Fix | Result |
|---|---|---|
| Autosave: the crowd system inserts into a sorted array by deep-copying ~0.9 M records per save | memmove instead of deep copies (RED4ext hook, `sdv_savefix` fix A) | -15 to -19 ms per save, saved data byte-identical |
| Autosave: every 256 KB save chunk is LZ4-compressed on the one save thread | compress on 6 workers with the game's own LZ4, write in order (fix B) | -20 to -30 ms per save, chunks identical, saves load |
| Both, in a 10-minute travel stress test | | freeze median 178 -> 132 ms (-26 %), worst 220 -> 155 ms, 0 bad saves |
| Streaming loader zero-fills a fresh 1 MiB scratch buffer about 600 times a second while loading and travelling (~one core of memset) | same function without the fill (`sdv_loadfix`, fix C) | 254 us -> 1.1 us per buffer, 174 s -> 4.6 s of CPU per session; hitches, 1 % lows and load time unchanged over four launches (the cores were idle anyway) |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/img/autosave-dark.svg">
  <img src="docs/img/autosave-light.svg" alt="Autosave freeze before and after: standing still 142 to 101 ms, travelling median 178 to 132 ms, travelling worst 220 to 155 ms">
</picture>

## What did not work (negative results)

| Idea | Outcome |
|---|---|
| Popular ini "optimisation" packs | audited line by line against the engine's own option dump: mostly dead keys, no-ops, or removed streaming limits (docs/audits) |
| "VRAM budget" tweaks; Texture High -> Medium | no effect on hitches (hitches are not VRAM-driven here) |
| Merging adjacent D3D12 resource barriers (hooking all 77 command-list methods) | 0.04-0.15 ms, noise |
| Rewriting the fog shader's end-of-group synchronisation (DXIL IR edit, re-signed, swapped live) | no measurable change; image unchanged |
| Shadow-map caching | dropped: turning all shadows off saves only 0.4-1.0 ms |
| Memory aliasing / format downcasting | no room: the engine already does both |
| Wave-intrinsic scan and FP16 rewrites of the fog shader (reviewer proposals) | premises did not hold once the shader was read |
| Fixing "crowd stutter" while standing | no hot spot exists; slow frames there are rare |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/img/ideas-dark.svg">
  <img src="docs/img/ideas-light.svg" alt="Frame time saved per idea against the 8 to 12 ms needed for native 60 fps: whole fog off 2.0, all shadows off 0.4 to 1.0, barrier merging 0.04 to 0.15, fog shader rewrite 0, loader fix standing 0">
</picture>

Mistakes made along the way are listed in [docs/project-report-2026-11-26.md](docs/project-report-2026-11-26.md), section 4. The most instructive one: summed GPU job durations are not frame time (jobs overlap), which made shadows look like a 4.7 ms prize when they are under 1 ms.

## Method and tools (all in this repo)

- **Hands-free in-world harness** (`tools/sweep.ps1` + a CET mod):
  - loads a save, travels between districts, and A/B-tests switches in one session;
  - ABBA block order, placebo noise floor, a guard against transition hitches, screenshots;
  - never runs while the owner is at the PC.
- **Stack sampler** (`src/sdv_stall`): samples the main and worker threads in slow frames; symbolised through CDPR's address database.
- **D3D12 layer** (`src/sdv_barrier`): hooks every command-list method (detours generated from the Windows SDK header), pipeline creation and resource creation. On top of it: compute-shader dump, per-pipeline dispatch tally, memory census, live shader swap.
- **Shader pipeline:** dump -> `dxc` disassembly -> IR edit -> assemble, validate and sign (`tools/dxil-asm`) -> live swap in game.
- **Nsight Graphics GPU Trace**, queried through its MCP server (`tools/ngfx-mcp.ps1`, `tools/py/`).
- **Analysis scripts** in Python through `uv` (`tools/py/`), FLIP image comparison, PresentMon classification of slow frames.
- **Targeted Ghidra decompilation** of functions named by the sampler.

## What the frame looks like (measured)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/img/budget-dark.svg">
  <img src="docs/img/budget-light.svg" alt="Where a 22 ms frame goes: everything else 12.3, DLSS pass 4.2, volumetric fog 2.0, screen-space reflections 1.4, global illumination 0.8, shadows 0.4 to 1.0, ambient occlusion 0.6 ms">
</picture>

- GPU frame ~22 ms at DLSS Quality, 24-29 ms native. The GPU is 98-99 % busy at 80 W. VRAM sits at 98.5 % of its budget.
- By frame-time A/B: fog ~2.0 ms, SSR ~1.4, GI ~0.8, all shadows 0.4-1.0, SSAO ~0.6, the DLSS pass 4-6 ms.
- Most heavy shaders wait on memory latency; DLSS is limited by the math units.
- Standing in a crowd the game is CPU-limited at density High, with no single culprit. While travelling, the streaming loader is the heavy CPU consumer, and the worst frame of every trip is the periodic autosave (every 300 s, 110-170 ms even with the fixes).

## Rules this project keeps

- No leaked source code. Everything comes from the shipped game, official tools, public talks and our own measurements.
- No game files, decompiled game code or shader disassembly in this repository: only digests and derived counts.
- A result counts only if it ran hands-free and the logs show it. Retractions are written down.

## Layout

```
src/         our mods: sdv_savefix, sdv_loadfix, sdv_barrier, sdv_stall, sdv_vram, sdv_prof (RED4ext), autobench, sandevistan, perf_lab (CET)
tools/       harness, reports, generators; tools/py/ = analysis scripts run with uv
data/        engine option dump and atlas, sweep runs, shader digests and scans
docs/        findings.md (the full lab notebook), project report, design notes, audits
research_notes/, reports/   literature and outside-source research
installed/   manifest of every file we copied into the game folder
```

## Docs

- [docs/project-report-2026-11-26.md](docs/project-report-2026-11-26.md): the whole project in one report: what was done, what worked, what was placebo, errors, verdicts on outside suggestions
- [docs/findings.md](docs/findings.md): the lab notebook, every measurement with its run id
- [docs/design-autosave-fix.md](docs/design-autosave-fix.md): the autosave fixes and their validation
- [docs/audits/](docs/audits/README.md): audits of popular optimisation packs
- [research_notes/](research_notes/): shadow pipeline, algorithms per bottleneck, RT options

## Disclaimer

sandevistan is an unofficial fan work. It is not approved or endorsed by CD PROJEKT RED. Cyberpunk 2077 is a trademark of CD PROJEKT S.A. This repository contains no game files and no third-party SDK code.
