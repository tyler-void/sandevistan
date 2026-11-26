# Cyberpunk 2077 2.x (PC) bottlenecks: where frame time goes, and which hardware tiers matter most

Research date: 2026-11-25. The game is at 2.5 (released Oct 22, 2026). Most rigorous outlet testing dates from the 2.0/Phantom Liberty launch (Sep 2023). Later patches (2.1x, 2.2, 2.3, 2.5) mostly get patch-note or snippet-level coverage only. Each item is labelled with its version and test conditions. Several primary outlets (TechSpot/Hardware Unboxed, PCGH, DSOGaming, TechPowerUp's single-page view, Nexus Mods, PCGamingWiki) returned HTTP 403 to automated fetches. Items taken only from search-result snippets of those pages are marked "(snippet; page not directly readable)".

## 1. Per-setting performance cost in 2.x (no RT and with RT)

### Takeaway
Without RT, **Screen Space Reflections** (SSR) is the single biggest cost: Ultra is about 40% slower than Off, and Psycho about 33% slower. Next come **Volumetric Fog** (Ultra about 12% slower than Low), **Color Precision** (5–6%), **Ambient Occlusion** (up to 8%), **Local Shadows** (about 5%) and **Volumetric Clouds** (about 4%). Most other settings cost 1–3%. In the hybrid RT path, **RT Lighting** dominates: 35–40% at Medium and 50–55% at Psycho. Next is **RT Sun Shadows** (15% or more), then RT Reflections and RT Local Shadows at about 10% each. Path tracing costs several times more than any of these. Lowering fog, clouds, SSR and mirrors to Medium gave a measured 36% gain over Ultra in one 2.0 test.

### Cited Findings
- **Per-setting cost table** (pcoptimizedsettings, Jan 4 2025 = 2.2-era; baseline "versus 4K Ultra" on an RTX 4090. Note the GPU and resolution: relative costs on a 6–8 GB mid-range card at 1080p may differ.) Source for all items in this table: [PCOptimizedSettings](https://pcoptimizedsettings.com/cyberpunk-2077-optimized-settings-2024-graphics-benchmark/)
  - **Screen Space Reflections** is "the most taxing non-RT graphics setting". Compared with Off: Ultra is about 40% slower, High 22%, Medium 15% and Low 8–9%. Psycho "cuts frame rates by a third" and is "barely better than Ultra".
  - **Volumetric Fog:** Low and Medium perform the same. High is 8% slower and Ultra 12% slower than the lowest setting. The cost "only impacts the performance in areas with plenty of fog".
  - **Volumetric Clouds:** Off gives about +4%. Each quality step costs about 1%.
  - **Ambient Occlusion (SSAO):** compared with Off, Low costs 2–3%, Medium about 5% and High about 8%.
  - **Color Precision:** Medium gains 5–6%, with minimal quality loss.
  - **Local Shadow Quality:** Off is about 5% faster than High. Low costs 3% and Medium 4% versus Off.
  - **Cascaded Shadows Range:** lowering it gains 2–3%. **Cascaded Shadows Resolution:** High is 3% slower than the other levels.
  - **Small or negligible:** Distant Shadows Resolution (negligible), Local Shadow Mesh Quality (minimal), Level of Detail (about 3%), Anisotropy (lowest setting 2–3% faster), Contact Shadows, Subsurface Scattering, Max Dynamic Decals (marginal), Improved Facial Lighting (none), FOV (none), and post-processing (film grain, chromatic aberration, DOF, motion blur, lens flare): "don't impact performance".
  - **Crowd Density:** "Most PCs shouldn't have any issues running this at the high-quality option… If you have an older or particularly low-end CPU, you'll want to lower it." This is a CPU-side setting.
  - **RT costs:** RT Reflections about 10%. RT Local Shadows "up to 10%". RT Sun Shadows "15% or higher". RT Lighting 35–40% at Medium and 50–55% at Psycho.
  - **Preset scaling** (RTX 4090, 4K native): RT Ultra 40 fps, RT Medium 41, RT Low 62.5, Ultra 70, High 89 (+122% vs RT Ultra), Medium 111, Low 150 fps. That is about 275% scaling from RT Ultra to Low.
  - **Path tracing:** RTX 4090 at 4K Overdrive averages below 20 fps. With DLSS Quality + FG it averages about 75 fps, with Balanced 88.6 and with Performance 107.
  - **DLSS SR vs 4K native:** Quality about +90%, Balanced +125%, Performance +164%.
- **Ultra Plus** (community path-tracing mod), as measured in the same guide: its "PT20" mode is 40% faster than vanilla path tracing, and "RT+PT" is only 6% slower than base ray tracing. Recommended for 3060/4060-class cards. This shows a community renderer mod can move this cost bucket a lot. — [PCOptimizedSettings](https://pcoptimizedsettings.com/cyberpunk-2077-optimized-settings-2024-graphics-benchmark/)
- **OC3D** (2.0/PL, Sep 30 2023, i9-13900K test rig): starting from Ultra and setting Volumetric Fog, Volumetric Clouds, SSR and Mirrors to Medium gave a **36% performance gain on an RX 7900 XT**, with minimal visual impact. OC3D says "PC gamers should disable ray tracing first." — [OC3D Optimised Settings](https://overclock3d.net/reviews/software/cyberpunk-2077-phantom-liberty-pc-performance-review-and-optimisation-guide/6/)
- **OC3D:** RT Overdrive "requires an RTX 40 series GPU with DLSS Super Resolution and DLSS Frame Generation to run well in most instances". On the RX 7900 XTX, path tracing at 1080p averages lower than the RTX 4090 at 4K. — [OC3D RT page](https://overclock3d.net/reviews/software/cyberpunk-2077-phantom-liberty-pc-performance-review-and-optimisation-guide/5/)
- **TechSpot/Hardware Unboxed 2.0 + PL optimization guide** (snippet; page not directly readable; reportedly tested on an RTX 4070 at 1440p):
  - Mirror Quality: Medium about 21% faster than High, and Low about 31% faster than Ultra. However, mirrors "have no impact during regular gameplay in most areas".
  - High preset gives +14% over Ultra, and Medium is "nearly 40% faster".
  - Source: [TechSpot guide](https://www.techspot.com/guides/2745-cyberpunk-20-phantom-optimization/). One search summary wrongly called it pre-2.0. The guide is dated about Sep/Oct 2023, i.e. the 2.0 era.
- **TechPowerUp** (2.0/PL press build, i9-13900K, own Dogtown test scene, raster max settings): "To reach 60 FPS at 1080p you need a Radeon RX 7600 or RTX 4060". For 1440p60 you need an "RX 7700 XT or RTX 4070 or better". — [TechPowerUp conclusion](https://www.techpowerup.com/review/cyberpunk-2077-phantom-liberty-benchmark-test-performance-analysis/7.html)
- **TechPowerUp:** every preset auto-enables FSR or DLSS. Benchmarkers must disable upscaling manually after choosing a preset. — [TechPowerUp settings page](https://www.techpowerup.com/review/cyberpunk-2077-phantom-liberty-benchmark-test-performance-analysis/3.html)
- **Notebookcheck** (v2.0/2.01, built-in benchmark, FSR off; laptops paired with an i9-13900HX):
  - Column mapping is inferred: most rows show three of the four 1080p columns, presumably Medium/High/Ultra.
  - RTX 4060 Laptop (140 W, 8 GB): about 102 / 88.9 / 80.5 fps at 1080p. 1440p Ultra: 51.8 fps. 1080p RT Ultra (DLSS off): 35.8 fps.
  - RTX 4050 Laptop (140 W, 6 GB): 88.6 / 75 / 67.3 fps at 1080p. 1080p RT Ultra: 27.2 fps.
  - Radeon 780M iGPU: 44.6 fps at 1080p Low.
  - Source: [Notebookcheck](https://www.notebookcheck.com/Cyberpunk-2077-Phantom-Liberty-im-Test-Laptop-und-Desktop-Benchmarks.758157.0.html)
- **Older, pre-2.0 (2020 launch):** Tom's Hardware estimated that dropping Crowd Density to Low can add "10 percent or so", and that the gain "seems to be at least somewhat linked with your CPU's power". — [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-pc-benchmarks-settings-performance-analysis)
- **Patch 2.5** (Oct 22 2026) notes list "various performance optimizations, including improvements specifically for Ray Tracing". They also add DLSS 4.5, remove FSR 3 upscaling, keep FSR 2.1, FSR 4 and FSR 3.1 Frame Generation, and add an FSR Anti-Lag 2 toggle. No fps figures are given. — [DSOGaming 2.5 notes](https://www.dsogaming.com/patches/cyberpunk-2077-patch-2-5-release-notes-revealed/) (snippet; page not directly readable); [PCGH 2.5 news](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/News/Patch-25-Konsolen-Mod-DLSS-45-1557532/)

### Inferences
- **Biggest non-RT levers:** SSR, Volumetric Fog, AO, Color Precision and Local Shadows are where pixel/compute-bound frame time goes. This matches the SSR/fog/clouds/mirrors set that gave OC3D +36%.
- **Mod idea for these settings:** a "smart quality" mod that drops SSR and fog resolution dynamically, or exposes finer-grained engine options than the menu does, targets the costs that matter most for the GPU-bound majority. The ~1537 dumped engine options likely include SSR and volumetric resolution knobs below the menu's granularity. That needs verification with the harness.
- **Rasterized RT** is dominated by RT Lighting (GI). For 3060/4060-class users, "RT Reflections only" (about 10%) or a cheaper GI or path-tracing variant (as Ultra Plus shows) is the value frontier.
- **Most per-setting numbers come from 4K on an RTX 4090.** On a power-limited RTX 3060 Laptop at 1080p, fixed-cost passes may weigh more in percentage terms. Re-measure locally before relying on these ratios.

### Gaps
- No accessible 2.x per-setting sweep on a mainstream GPU (RTX 3060/4060/RX 6600 class). The HUB/TechSpot guide (RTX 4070) could not be read.
- No Digital Foundry 2.x PC optimized-settings article was found.
- No quantified per-setting data for patches 2.2–2.5. The 2.5 RT optimizations are not quantified anywhere I found.
- Texture Quality's fps cost (as opposed to its VRAM cost) was not quantified by any source.

## 2. CPU-bound scenarios in 2.x (crowds, driving, Dogtown, combat, RT/BVH, SMT, hybrid cores)

### Takeaway
2.0 made the game much more CPU-hungry. A CDPR engineer said to expect "90% on 8 core" CPUs. Real gameplay in crowded areas is far harder on the CPU than the built-in benchmark. An i9-13900K could not hold 120 fps at Tom's Diner. Scaling is strong up to 6 cores, weaker beyond, and falls off badly at 4 cores. Faster RAM helps 1% lows by about 11%. SMT and hybrid-core scheduling were fixed through in-game options in 2.0, 2.11 and 2.2. Crowd density is the main menu lever on the CPU side, but no controlled 2.x measurement of it exists.

### Cited Findings
- **CDPR engineer Filip Pierściński** (X, Sep 11 2023), before 2.0/PL launched: "We use all what you have, so workload on CPU 90% on 8 core is expected". He told players to check cooling with Cinebench. He confirmed native SMT support in 2.0. — [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-phantom-liberty-will-be-very-cpu-intensive)
- **RT and BVH:** Tom's Hardware *speculates* that the CPU load is "probably related to a combination of ray-tracing (i.e. BVH tree generation) combined with all the crowds", noting that BVH creation is done on the CPU. The developer did not confirm this. — [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-phantom-liberty-will-be-very-cpu-intensive)
- **CDPR 2.0 requirements** (published Jun 11 2023; apply to 2.0+ and PL):

  | Tier | Target | CPU |
  |---|---|---|
  | Minimum | Low 1080p30 | i7-6700 / Ryzen 5 1600 |
  | Recommended | High 1080p60 | i7-12700 / Ryzen 7 7800X3D |
  | Ultra | Ultra 4K60 | i9-12900 / Ryzen 9 7900X |
  | RT Minimum | RT Low 1080p30 | i7-9700 / Ryzen 5 5600 |
  | RT Overdrive | — | i9-12900 / R9 7900X |

  An SSD is required at every tier. — [CDPR](https://www.cyberpunk.net/en/news/48271/update-on-system-requirements)
- **OC3D** (2.0/PL; custom scene outside Tom's Diner, crowded with NPCs; i9-13900K):
  - "Cyberpunk 2077's built-in benchmark does not represent the true CPU performance of the game. The real game can be much harder on CPUs."
  - "Even… the i9-13900K cannot run Cyberpunk 2077 at 120+ FPS in this custom scene."
  - Core scaling: "performance gains above six cores are limited", while "framerates drop dramatically" at 4 cores. OC3D recommends 6 or more strong cores.
  - Source: [OC3D CPU page](https://overclock3d.net/reviews/software/cyberpunk-2077-phantom-liberty-pc-performance-review-and-optimisation-guide/2/); [OC3D conclusion](https://overclock3d.net/reviews/software/cyberpunk-2077-phantom-liberty-pc-performance-review-and-optimisation-guide/12/)
- **OC3D memory scaling:** moving from DDR5-4800 to DDR5-6000 gave **+11% in 1st-percentile fps** in the CPU scene. — [OC3D memory page](https://overclock3d.net/reviews/software/cyberpunk-2077-phantom-liberty-pc-performance-review-and-optimisation-guide/3/)
- **PCGH**, 60-CPU Phantom Liberty test (snippet; page not directly readable):
  - A Core i7-8700K or Ryzen 5 3600 "can be brought back from the reserve with fast system memory", so 6-cores are still viable.
  - CPU power draw ranged from 38 to 223 W across the 60 CPUs.
  - Sources: [PCGH CPU review](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/Specials/Phantom-Liberty-Release-CPU-Review-Test-AMD-Intel-Vergleich-1428779/); [PCGH power test](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/Specials/Phantom-Liberty-Leistungsaufnahme-Review-CPUs-im-Test-1429579/); [PCGH SMT fix results](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/Specials/Ueberraschende-Ergebnisse-mit-dem-AMD-SMT-Fix-1429580/)
- **AMD SMT:**
  - Since 2.0, a Gameplay option "AMD Simultaneous Multithreading (SMT)" offers Auto/On/Off. "On uses all logical cores, Off uses physical cores only." — [TechPowerUp](https://www.techpowerup.com/review/cyberpunk-2077-phantom-liberty-benchmark-test-performance-analysis/3.html)
  - Pre-2.0 context: ComputerBase community results showed 8-core Ryzens gaining from enabling SMT. — [ComputerBase Jul 2023](https://www.computerbase.de/2023-07/cyberpunk-2077-smt-problematik-8-kern-amd-prozessoren/)
  - Pre-2.0 PCGH testing reportedly showed the unofficial SMT fix raising average CPU utilization on a 7800X3D from 33–47% to 74%, with peaks at 95% (snippet; page not directly readable). — [PCGH "AMD-Akte"](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/Specials/Ryzen-SMT-Fix-Performance-1422710/)
- **Intel hybrid CPUs, patch 2.11** (Jan 2024): added Gameplay → Performance → "Hybrid CPU Utilization" with Auto (OS decides) or "Prioritize P-Cores". — [TechPowerUp news](https://www.techpowerup.com/318549/cyberpunk-2077-patch-2-11-adds-hybrid-cpu-utilization-setting-on-pc)
  - HotHardware found Prioritize P-Cores produced "a stutter-fest" and recommends Auto. — [HotHardware](https://hothardware.com/news/cyberpunk-2077-patch-211)
  - Beebom measured 74.93 → 77.66 fps on an i7-14700HX. — [Beebom](https://beebom.com/cyberpunk-2077-2-11-patch-intel-cpu-prioritize-p-cores-setting)
  - Tom's Hardware also reported problems with the forced mode. — [Tom's Hardware](https://www.tomshardware.com/pc-components/cpus/cyberpunk-2077-adds-core-prioritization-for-hybrid-cpus-which-would-be-great-if-it-didnt-cause-other-problems)
  - Patch 2.12 reportedly fixed "Prioritize P-cores stuttering" (snippet). — [DSOGaming](https://www.dsogaming.com/?p=178476)
- **Patch 2.2** (Dec 2024) notes promised "Optimized threading system to improve performance by up to 33% on Arrow Lake". PC Gamer measured a Core Ultra 9 285K going from 103 to 110 fps average and from 76 to 77 fps 1% low (about +6–8%). PC Gamer also says REDengine 4 is "primarily designed around an eight-core CPU that will make use of more cores if available". In its earlier tests, running mostly on E-cores cost 14% average and 22% in 1% lows. — [PC Gamer](https://www.pcgamer.com/hardware/cyberpunk-2077-update-promises-up-to-33-percent-higher-frame-rates-on-arrow-lake-and-at-the-very-least-we-gained-8-percent-in-the-benchmark/)
- **pcoptimizedsettings** (RTX 4090):
  - The game is "GPU-bottlenecked at 1440p and 4K, with a slight CPU bottleneck at 1080p (non-RT)", with "30% GPU-busy deviation (frame time/GPU-busy time) at 1080p".
  - With RT Ultra the deviation falls to 10%, as RT GPU cost outgrows the CPU cost.
  - 4K → 1440p → 1080p Ultra went 70 → 146 → 160 fps. The small 1440p→1080p gain indicates a CPU limit.
  - Source: [PCOptimizedSettings](https://pcoptimizedsettings.com/cyberpunk-2077-optimized-settings-2024-graphics-benchmark/)
- **Dogtown and driving** (user reports, anecdotal):
  - One user says Phantom Liberty is "significantly more dense with more draw calls and geometry", making higher CPU use "expected".
  - Another reports stutter in Dogtown's bus areas when CPU usage hits 100%.
  - Source: [Steam discussion](https://steamcommunity.com/app/1091500/discussions/0/4344355442314187485)
- **SEO-tier claim, low reliability, no methodology:** CPUs with fewer than 8 P-cores or low L3 "can drop by up to 35%" around the Dogtown stadium market versus Watson. — [EveZone](https://evezone.evetech.co.za/performance-pulse/best-cpu-cyberpunk-2077-phantom-liberty-2025)
- **Older CET "Performance Overhaul" mod** (pre-2.0) fixed AMD SMT usage and Spectre-mitigation overhead. It notes that if you are GPU-bound there is "no increase… on your average FPS but fewer FPS drops". The SMT part is now vanilla. — [Performance Overhaul description](https://www.modland.net/cyberpunk-2077-mods/tools/performance-overhaul.html)

### Inferences
- **The Xeon E5-2680 v4 tier.** This is the many-cores, low-clock, Broadwell IPC class, which also covers old Ryzen 1000/2000 and 4-core CPUs. The evidence points to a main/render-thread or per-core-speed limit in crowded areas rather than a core-count limit: gains above 6 cores are small, while memory speed and per-core speed matter. CPU-side mods that cut per-frame work would help this tier:
  - NPC/crowd simulation LOD
  - traffic density
  - vehicle and population spawn budgets
  - script polling (see Q5)
- **Benchmark harness caveat.** OC3D explicitly says the built-in benchmark understates CPU load. An automated harness that relies only on the built-in benchmark will under-measure the CPU wins that matter most to players on weak CPUs. A scripted Dogtown/Tom's Diner/driving route, e.g. via CET teleport plus an input replay, would be needed.
- **Crowd Density as a mod target.** It is the only menu-level CPU lever, and its menu granularity is coarse (Low/Med/High). Engine options for crowd and traffic population, if present in the 1537-option dump, are a promising CPU-side mod target.
- **Hybrid and SMT scheduling are largely solved in vanilla** (2.0 SMT toggle, 2.11 hybrid toggle, 2.2 threading). This is low value for new mods. The i7-11800H (8C/16T Tiger Lake, non-hybrid) is unaffected by the hybrid setting.

### Gaps
- No controlled 2.x crowd-density on-vs-off CPU benchmark was found.
- No quantified "driving at speed" CPU load test was found.
- Combat CPU cost was not quantified anywhere.
- No benchmark of Broadwell-EP Xeons (E5-2680 v4) in 2.x.
- The RT BVH CPU cost is unquantified. The CPU attribution of RT load is speculation by Tom's Hardware.
- PCGH's per-CPU fps table could not be read (403).

## 3. VRAM needs per resolution and texture setting; 6 GB and 8 GB behaviour

### Takeaway
Raster allocation runs about 8–9.6 GB from 1080p to 4K, and RT about 10–15 GB (measured on a 24 GB card, so these are allocation figures, not need). Even so, 8 GB cards mostly work at raster 1080p/1440p. Problems appear as worse 1% lows and frame pacing with RT, frame generation (FG adds VRAM) and high textures. 6 GB cards fall off a cliff with RT + FG (an RTX 4050 Laptop dropped to 8.3 fps where an 8 GB 4060 Laptop got 25.2). Guides recommend Medium textures on 6 GB cards.

### Cited Findings
- **pcoptimizedsettings** (2.2-era, likely on an RTX 4090):
  - Raster Ultra uses "up to 8 GB… at 1080p, 8.7 GB at 1440p, while 4K peaks at 9.64 GB".
  - RT: "10 GB at 1080p, 10.6 GB at 1440p, and 15 GB at 4K".
  - 4K ranges from 7.4 GB at Low to 9.64 GB at Ultra.
  - Recommended texture setting: Medium for 6 GB GPUs, High for 8 GB GPUs.
  - Source: [PCOptimizedSettings](https://pcoptimizedsettings.com/cyberpunk-2077-optimized-settings-2024-graphics-benchmark/)
- **TechPowerUp** (2.0/PL):
  - "Depending on the rendering settings, the VRAM requirements range from 'minimal' to 'serious'."
  - DLSS 3 FG at 4K with max settings and RT reached "a stunning 18 GB".
  - Upscaling lowers VRAM use "a lot".
  - TPU called PL "well-tuned to make the most out of available VRAM, on all cards".
  - Source: [TechPowerUp conclusion](https://www.techpowerup.com/review/cyberpunk-2077-phantom-liberty-benchmark-test-performance-analysis/7.html)
- **CDPR VRAM tiers** (2.0): Minimum 6 GB, Recommended 8 GB, Ultra 12 GB, RT Minimum 8 GB, RT Recommended 12 GB, RT Overdrive 16 GB. — [CDPR](https://www.cyberpunk.net/en/news/48271/update-on-system-requirements)
- **Notebookcheck, 6 GB vs 8 GB cliff** (v2.0/2.01, i9-13900HX laptops at 140 W):
  - At 4K RT Ultra + DLSS 3 Quality + FG, the **RTX 4050 Laptop (6 GB) got 8.3 fps (min 4)**, versus 25.2 fps on the RTX 4060 Laptop (8 GB).
  - At 1080p RT Ultra without DLSS the gap is normal: 27.2 vs 35.8 fps.
  - Source: [Notebookcheck](https://www.notebookcheck.com/Cyberpunk-2077-Phantom-Liberty-im-Test-Laptop-und-Desktop-Benchmarks.758157.0.html)
- **8 GB vs 16 GB, RTX 5060 Ti** (2025–26, snippets; pages not directly readable; Cyberpunk-specific attribution per the search summaries):
  - TechSpot, 1440p DLSS Quality + FG, Ultra: the 16 GB card was 24% faster on average with 30% better 1% lows. The 8 GB experience "felt noticeably worse". On the Medium preset the 8 GB card's frame pacing cleaned up, but 16 GB was still 12% faster with 11% better 1% lows. — [TechSpot](https://www.techspot.com/review/3004-nvidia-rtx-5060-ti-8gb-vs-16gb/)
  - PC Gamer, 1440p Ultra RT without FG: averages within about 2 fps, but the 8 GB card had noticeably worse 1% lows. — [PC Gamer](https://www.pcgamer.com/hardware/graphics-cards/my-real-world-testing-shows-8-gb-gpus-are-still-enough-for-gaming-in-2026-but-im-surprised-at-just-how-much-faster-the-16-gb-versions-are)
  - Notebookcheck, max settings + DLSS 4 Quality: 16 GB and 8 GB got about 18.5 vs 9.1 fps without FG, 61 vs 62 with 2× FG, and 113 vs 92.4 with 4× MFG. This may not be Cyberpunk-specific. — [Notebookcheck](https://www.notebookcheck.net/RTX-5060-Ti-8-GB-suffers-up-to-30-lower-1-lows-and-18-slower-Frame-Generation-vs-16-GB-model.1000540.0.html)
- **RTX 4060 Ti 8 GB** (2023): PCGamesN lists "1080p max. settings can be unachievable due to VRAM limitations" as a con, with Cyberpunk the only game in its suite under 80 fps. — [PCGamesN](https://www.pcgamesn.com/nvidia/geforce-rtx-4060-ti-8gb-review)
- **4 GB cards:** TechSpot's PL GPU benchmark reported the RX 6500 XT (4 GB) managing "a mere 24 fps and problematic 1% lows due to its 4GB VRAM buffer" (snippet). — [TechSpot PL benchmark](https://www.techspot.com/review/2743-cyberpunk-2077-phantom-liberty-benchmark/)
- **Anecdote:** an RTX 3070 (8 GB) user at 1440p fixed fps drops by setting textures to Medium, which kept VRAM below about 7.8 GB. — Steam Community discussion surfaced via search ([thread 1](https://steamcommunity.com/app/1091500/discussions/0/3875967769029474642) / [thread 2](https://steamcommunity.com/app/1091500/discussions/7/7953989649973385785); which of the two holds it is uncertain)
- **LOD pop-in:** ComputerBase (2.0) called the LOD "extrem aggressiv", with visible pop-in and LOD switching. This suggests streaming and LOD budgets are already tight. — [ComputerBase](https://www.computerbase.de/2023-09/cyberpunk-2077-phantom-liberty-benchmark-test/)

### Inferences
- **6 GB and 8 GB together are about 32% of Steam GPUs** (see Q6). For them the failure mode is not lower average fps but 1% lows and pacing when RT, FG or high textures push past budget. FG is a common crutch on weak CPUs, and it makes this worse.
- **Mod idea:** a VRAM-budget-aware mod (auto texture-pool / streaming-budget tuning by detected VRAM, or capping FG/RT buffers) would serve this group. The engine options dump should be checked for texture-streaming pool sizes and budgets.
- **The user's RTX 3060 Laptop (6 GB)** sits in the most at-risk VRAM bucket with RT or FG. It is a good test bed for VRAM work.
- **Allocation is not need.** The VRAM figures above were measured on a 24 GB card. Measure actual stutter (1% lows, frametime spikes) on 6 and 8 GB cards rather than allocation.

### Gaps
- No 2.x test isolates Texture Quality (Low/Medium/High) VRAM use and stutter on 6 and 8 GB cards.
- No documentation found of CP2077's texture-streaming pool or budget behaviour (for example, whether it adapts to available VRAM).
- The TechSpot and Notebookcheck 5060 Ti figures could not be opened to confirm the scene and the Cyberpunk attribution.

## 4. Stutter and hitching: shader/PSO compilation, streaming while driving, traversal, what helps

### Takeaway
Cyberpunk 2.x is not known for shader-compilation stutter. ComputerBase observed no shader-compile step, and the claims to the contrary come from low-quality guides. The real hitch sources in evidence are:
- **world-sector streaming while driving**, which persists after removing script overhead
- **CPU saturation in dense areas** (Dogtown)
- **VRAM overflow on 8 GB and smaller cards with RT/FG**
- **mod-induced spikes**: CET Lua GC, per-frame polling, and some ArchiveXL/CoreThread work (see Q5)

CDPR made an SSD mandatory in 2.0, citing streaming.

### Cited Findings
- **ComputerBase** (2.0/PL, R9 7950X3D + FireCuda 530):
  - Load times: 6.7 s to the main menu and 8.5 s from menu to the test sequence.
  - "No shader compilation was recorded" (translated).
  - The frame-pacing section heading calls pacing "sehr gut" in the GPU limit.
  - Source: [ComputerBase](https://www.computerbase.de/2023-09/cyberpunk-2077-phantom-liberty-benchmark-test/)
- **CDPR dropped HDD support at 2.0:** "SSDs offer faster loading times, improved streaming, and better overall performance". — [CDPR](https://www.cyberpunk.net/en/news/48271/update-on-system-requirements). For Steam Deck, CDPR advised against running from an SD card because the lower bandwidth "will likely hinder how the new content is streamed". — [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-20-update-doesnt-faze-the-steam-deck)
- **CyberVision modlist author**, measured with RedProfiler: after removing script overhead, "the remaining stutters of about 4 per minute occur when city sectors stream in while driving". The author attributes these to the engine rather than scripts. — [CyberVision CHANGELOG](https://github.com/Neishinlol/CyberVision/blob/main/CHANGELOG.md)
- **Same changelog, mod-induced hitch sources:**
  - "Not So Good Draw Distance", specifically its Interior option
  - car distribution and custom hair colors, the main causes of CoreThread stuttering, with ArchiveXL/CoreThread workloads reduced in v3.6.0
  - CET Lua GC clearing about 20 MB every 10 s, causing a freeze of about 20 ms
  - Source: [CyberVision CHANGELOG](https://github.com/Neishinlol/CyberVision/blob/main/CHANGELOG.md)
- **Shader-compilation guidance is contradictory:** MakeUseOf names Cyberpunk as a background-compile example, while another guide says to "let the launch-time shader pre-compilation finish". Neither is authoritative.
  - MakeUseOf also found that raising the NVIDIA driver shader-cache size limit reduced Cyberpunk stutter spikes, because a small cache can evict and force recompiles. — [MakeUseOf](https://www.makeuseof.com/my-games-stuttered-until-i-changed-one-shader-cache-setting-nobody-talks-about/)
- **Hybrid-CPU stutter:** "Prioritize P-Cores" (2.11) caused stutter, per [HotHardware](https://hothardware.com/news/cyberpunk-2077-patch-211). It was reportedly fixed in 2.12, per [DSOGaming](https://www.dsogaming.com/?p=178476) (snippet).
- **Frame-generation pacing:**
  - TechPowerUp: FG without upscaling (38 fps base at 4K) has latency "too high to make it a good experience, you always need upscaling". — [TechPowerUp](https://www.techpowerup.com/review/cyberpunk-2077-phantom-liberty-benchmark-test-performance-analysis/7.html)
  - TechSpot (snippet): on 8 GB cards, FG still "felt noticeably worse". — [TechSpot](https://www.techspot.com/review/3004-nvidia-rtx-5060-ti-8gb-vs-16gb/)
- **User reports** (anecdotal): Dogtown bus-area stutter at 100% CPU. — [Steam discussion](https://steamcommunity.com/app/1091500/discussions/0/4344355442314187485)
- **Built-in benchmark frame-time characteristics:** the benchmark is a short (about one minute) camera fly-through that reports min, max and average fps. — [Notebookcheck](https://www.notebookcheck.com/Cyberpunk-2077-Phantom-Liberty-im-Test-Laptop-und-Desktop-Benchmarks.758157.0.html)

### Inferences
- **The biggest engine-side hitch, in evidence, is sector streaming while driving.** It is a plausible high-value target: streaming-distance/prefetch tuning, or I/O and job-priority options in the engine dump. It needs a driving route in the harness and frametime-spike metrics (for example, stutters over 25 ms per minute, as CyberVision used), not average fps.
- **Shader/PSO caching is probably low priority** for 2.x based on ComputerBase. The user's harness can confirm by looking for first-run versus second-run spikes on the same route.
- **On weak CPUs (Xeon tier), CPU saturation and stutter compound.** FG adds latency and VRAM. Smoothing CPU spikes (scripts, spawns) helps 1% lows more than averages.

### Gaps
- No Digital Foundry or other rigorous frametime analysis of 2.x traversal or driving stutter was found.
- No official CDPR documentation on PSO precompilation or the shader cache.
- No patch-note evidence of streaming-stutter fixes in 2.1–2.5. The patch notes could not be read.
- No measurement of the cost of streaming with NVMe versus SATA SSD in 2.x.

## 5. Mod overhead: measured costs of CET, redscript and RED4ext mods and large lists; profiling tools

### Takeaway
There is no rigorous outlet benchmark of mod overhead. The best quantitative evidence is a modlist author's RedProfiler-driven case study. Fixing a large list's script costs cut stutters over 25 ms by 88% (31.3 → 3.9 per minute), eliminated freezes over 50 ms, halved CET main-thread cost (about 1.6 → 0.9 ms per frame), and lifted average fps only 56.1 → 59.0. Mod overhead mostly shows up as spikes and 1% lows from per-frame polling, Lua GC and scene-load handlers, not as lower average fps. Per-mod script profilers now exist: RedProfiler, GRSP, and G-CET Runtime Profiler.

### Cited Findings
- **CyberVision case study** (CHANGELOG v3.5.0; same route, 12 runs, one change at a time, measured with RedProfiler). Source for all items below: [CyberVision CHANGELOG](https://github.com/Neishinlol/CyberVision/blob/main/CHANGELOG.md)
  - **Results, first to final capture:**
    - stutters over 25 ms: 31.3 → 3.9 per minute (−88%)
    - freezes over 50 ms: 2.3 per minute → 0
    - worst frame: 84 → 37 ms
    - share of frames at a locked 60: 43% → 66%
    - average fps: 56.1 → 59.0
    - CET main-thread cost: about 1.6 → about 0.9 ms per frame
    - CET Lua memory: a 49–75 MB sawtooth became a stable 35–38 MB
  - **Removed as expensive:**
    - Inventory Zoom: ran 18× per frame even while driving, and produced 13% of all Lua garbage
    - Preem Scoots: scooter scheduler spikes up to 119 ms while driving
    - Explicit Dialogue: about an 80 ms spike on every scene load
    - Go on a Date: polled every frame, even outside dates
    - Licks Club: jukebox polled every frame
    - 0-Engine: main-thread cost grew from 110 to 830 µs per frame over a session
  - **Optimized rather than removed:**
    - Auto Weather Scheduler: 57 → 5 µs per frame, by checking 4×/s instead of every frame
    - Time Dilation Overhaul: 94 → 34 µs, by moving its check to Redscript
    - Reinforcements System: 57 → 24 µs
    - Render Plane Fix: worst-case swap 5.2 → 1.4 ms
    - Rent a Motel: no longer scanned beyond 200 m
  - **CET Lua GC:** about 20 MB was freed every 10 s, causing a freeze of about 20 ms. The author's "GC Smoother" spreads this at about 0.3 ms per frame.
  - **Other stutter sources:** "Not So Good Draw Distance" Interior option, ArchiveXL/CoreThread work (car distribution, custom hair colors), plus TDO, Enemy Rarity Fixes Improved and Decals Flickering Fix (removed in v3.1.0 for freezes or stutters).
- **RedProfiler** (RED4ext plugin): measures "how many milliseconds each mod, each file and each function spend inside the RedScript VM per frame", and does the same for CET Lua. Its description says every modded install "has a mod that eats more frame than it should". The profiler's own overhead is not stated. — [Nexus: RedProfiler](https://www.nexusmods.com/cyberpunk2077/mods/34223) (description via search snippet; page not directly readable)
- **G-REDscript Profiler (GRSP):** a standalone RED4ext profiler that hooks BindFunction, InvokeStatic and InvokeVirtual (strategy credited to redscript-dap). It reports per-mod, per-function, per-frame, spike and timeline data in 50 ms buckets. It is "not a whole-CPU profiler, GPU profiler, or complete VM trace". The first stable release is v1.0.0. Its overhead is not stated. — [GitHub GRSP](https://github.com/giorgioherma/GRSP-G-REDscript-Profiler); [Nexus GRSP](https://www.nexusmods.com/cyberpunk2077/mods/34364)
- **G-CET Runtime Profiler** (Nexus 34314) exists for CET Lua runtime profiling; details were not retrieved. — [Nexus](https://www.nexusmods.com/cyberpunk2077/mods/34314)
- **The Glitch FPS HUD author moved from CET to native REDscript/ink UI**, explicitly for "lower overhead" than per-frame overlay rendering. — [Nexus: Glitch FPS HUD](https://www.nexusmods.com/cyberpunk2077/mods/28256)
- **Outdated mods and leftover CET hooks after a patch** reportedly cause "severe low FPS and micro-stuttering" (low-quality guide). — [xmodhub](https://www.xmodhub.com/info/guides/cyberpunk-2077-low-fps-after-update-2-5/)
- **Patch churn:** for 2.2 (Dec 2024), CDPR enabled a Steam beta branch "2_13_old" so modded players could stay on the previous version while mods updated. — [Gameranx](https://gameranx.com/updates/dn/id/520477/article/cd-projekt-red-has-created-a-cyberpunk-2077-update-workaround-just-for-the-steam-modders/)
- **2.5 (Oct 2026):** added official console mod support via mod.io for PS5, Switch 2 and Xbox Series, with a limited curated selection at first. — [PCGH 2.5 news](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/News/Patch-25-Konsolen-Mod-DLSS-45-1557532/)

### Inferences
- **For a performance-focused repo, the biggest win is spike hygiene for modded installs, not raw fps.** Candidate tools:
  - a CET Lua GC smoother (the CyberVision author already wrote one)
  - shared tick schedulers that rate-limit polling
  - guidance or linting against per-frame callbacks
  - a turnkey "profile my modlist" workflow built on RedProfiler or GRSP output
- **Benefit is not tied to GPU tier.** Script overhead is main-thread CPU time, so it hits CPU-limited users hardest (the Xeon/old-Ryzen tier). It does so regardless of GPU, so the benefit reaches every modded user.
- **CET's own main-thread cost (about 0.9–1.6 ms per frame in a large list) is about 5–10% of a 16.7 ms frame.** It is a meaningful target for CPU-bound players. The baseline cost of CET/RED4ext/redscript with no mods was not measured anywhere.

### Gaps
- No rigorous (outlet-grade) A/B of vanilla versus framework-only (CET + RED4ext + redscript + ArchiveXL/TweakXL, no content mods) versus a large list was found.
- The profilers' own overhead is undocumented.
- ArchiveXL/TweakXL load-time and memory overhead is not quantified.
- Nexus pages could not be read directly (403). The RedProfiler details come from a search snippet.

## 6. Hardware population: Steam Hardware Survey (Oct 2026) and Steam Deck/handheld relevance

### Takeaway
The October 2026 Steam survey shows the median player is at 1080p (50.2%), on a 6- or 8-core CPU (56% combined), with 16–32 GB RAM. **8 GB is still the single most common VRAM size (26.9%), just ahead of 16 GB (26.4%)**, and about 47% of users have 8 GB or less. The top GPUs are RTX 3060/5070/4060-class. Laptop GPUs (4060/5060/4050/3060 Laptop) are a large slice. Cyberpunk is Steam Deck Verified, but the Deck runs about 30 fps and is a small share of Steam (0.36% GPU share).

### Cited Findings
- **Steam survey, October 2026** (combined platforms) — [Steam Hardware Survey](https://store.steampowered.com/hwsurvey/):
  - **VRAM:** 512 MB 2.81%, 1 GB 1.46%, 2 GB 3.78%, 3 GB 1.30%, 4 GB 5.54%, **6 GB 5.20%**, **8 GB 26.92%**, 10 GB 1.84%, 11 GB 0.94%, **12 GB 12.91%**, **16 GB 26.35%**, 20 GB 1.28%, 22 GB 0.97%, 24 GB 5.40%, 32 GB 1.40%.
  - **Physical CPU cores:** 2 cores 2.84%, **4 cores 12.36%**, **6 cores 27.29%**, **8 cores 28.68%**, 10 cores 7.48%, 12 cores 4.97%, 14 cores 4.74%, 16 cores 5.86%, 20 cores 2.16%, 24 cores 2.91%.
  - **RAM:** 8 GB 7.52%, 12 GB 2.45%, **16 GB 41.42%**, **32 GB 37.06%**, 64 GB 3.94%.
  - **Primary resolution:** **1920×1080 50.23%**, 2560×1440 21.82%, 2560×1600 5.46%, 3840×2160 5.05%, 3440×1440 3.23%, 1920×1200 2.97%, 1366×768 2.25%.
  - **OS:** Windows 93.70% (Win11 72.51%, Win10 21.11%), Linux 3.95%, macOS 2.35%.
- **Top GPUs, October 2026** (Steam video-card page) — [Steam video card survey](https://store.steampowered.com/hwsurvey/videocard/):

  | Rank | GPU | Share |
  |---|---|---|
  | 1 | RTX 3060 | 3.78% |
  | 2 | RTX 5070 | 3.78% |
  | 3 | RTX 4060 Laptop | 3.60% |
  | 4 | RTX 4060 | 3.51% |
  | 5 | RTX 3050 | 3.25% |
  | 6 | RTX 5060 | 3.15% |
  | 7 | RTX 5060 Ti | 2.70% |
  | 8 | RTX 5060 Laptop | 2.68% |
  | 9 | GTX 1650 | 2.44% |
  | 10 | RTX 4060 Ti | 2.30% |
  | 11 | RTX 3060 Ti | 2.13% |
  | 12 | RTX 3070 | 1.98% |
  | 13 | RTX 5070 Ti | 1.91% |
  | 14 | RTX 5080 | 1.78% |
  | 15 | Intel Iris Xe | 1.78% |
  | 16 | RTX 4050 Laptop | 1.76% |
  | 17 | AMD Radeon Graphics (iGPU) | 1.75% |
  | 18 | **RTX 3060 Laptop** | **1.74%** |
  | 19 | RTX 4070 | 1.71% |
  | 20 | RTX 2060 | 1.61% |
  | 21 | RX 9070 XT | 1.59% |
  | 22 | GTX 1060 | 1.45% |
  | 23 | RTX 4070 SUPER | 1.43% |
  | 24 | GTX 1660 SUPER | 1.39% |
  | 25 | RTX 3080 | 1.36% |

  The combined page lists the RTX 3060 at 3.62%. The video-card page uses a different denominator.
- **CPU vendor on Windows** (latest column of the processor-manufacturer page): GenuineIntel 53.48%, AuthenticAMD 46.51%. On Linux, AMD leads at about 66%. — [Steam processor survey](https://store.steampowered.com/hwsurvey/processormfg/)
- **Trend:** in July 2026, 16 GB VRAM briefly overtook 8 GB (25.9% vs 25.32%). By October, 8 GB led again. — [SpecClear](https://specclear.com/steam-hardware-survey-july-2026/); [Steam](https://store.steampowered.com/hwsurvey/)
- **Steam Deck population:**
  - The Deck LCD GPU ("AMD Custom GPU 0405") is 0.36% of all Steam GPUs. — [Steam Hardware Survey](https://store.steampowered.com/hwsurvey/)
  - On the Linux-only survey it is 9.08%, and "SteamOS Holo" is 13.89% of Linux installs. — [Steam Linux survey](https://store.steampowered.com/hwsurvey/?platform=linux)
- **Steam Deck status:** Cyberpunk 2077 is listed as Deck Verified (ProtonDB Gold). — [Steam Deck HQ](https://steamdeckhq.com/game-reviews/steam-deck/cyberpunk-2077-ultimate-edition/)
- **Steam Deck performance on 2.0** (ComputerBase, 1280×800, average / 1% low):

  | Setting | Avg fps | 1% low |
  |---|---|---|
  | Low + FSR Balanced | 33.2 | 25.4 |
  | Low | 31.5 | 22.3 |
  | Steam Deck preset | 30.2 | 22.0 |
  | Medium + FSR Balanced | 30.0 | 21.9 |
  | High + FSR Balanced | 25.6 | 19.2 |

  ComputerBase's verdict: 60 fps is not reachable, but 30 fps is possible. — [ComputerBase](https://www.computerbase.de/2023-09/cyberpunk-2077-phantom-liberty-benchmark-test/); [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-20-update-doesnt-faze-the-steam-deck)
  - CDPR cautioned that Phantom Liberty "will push the processor to the max" on Deck. — [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-20-update-doesnt-faze-the-steam-deck)
  - Later player reports put it at about 25–30 fps, with dips into the high teens and low twenties in big cutscenes (ProtonDB, via search summary).
- **CDPR minimum spec** (Low 1080p30): GTX 1060 6 GB, RX 580 8 GB or Arc A380; i7-6700 or Ryzen 5 1600; 12 GB RAM; SSD. — [CDPR](https://www.cyberpunk.net/en/news/48271/update-on-system-requirements)

### Inferences
- **VRAM:** about 20% of Steam has 6 GB or less, and 26.9% has exactly 8 GB. So about 47% have 8 GB or less, and 6 GB plus 8 GB alone is about 32%.
- **CPU cores:** about 42.8% have 6 or fewer physical cores. Cores at or below CDPR's "90% on 8 cores" expectation cover about 71%.
- **The largest audience is a mainstream 8 GB-class GPU (3060/4060/5060 family, desktop and laptop) at 1080p with a 6–8-core CPU.** Mods that improve 1% lows and VRAM-overflow behaviour at 1080p with upscaling, and CPU-side crowd and script costs, reach the most players. RT-specific mods serve a smaller but real slice (RTX 4070+/5070+).
- **Laptop GPUs** (4060 L, 5060 L, 4050 L, 3060 L) total about 9.8% in the top 25 alone. These are power-limited and often 6–8 GB, which matches the user's test machine. GPU-side savings matter more there because power limits cap clocks.
- **Steam Deck** is a niche of about 0.4% of Steam, though possibly over-represented among Cyberpunk players. It is Verified and the CPU is pegged in Phantom Liberty. CPU-side mods (crowd and script) would help it too, but it is not a primary target by population.
- **Note on chip specs:** VRAM sizes for named GPUs (for example, RTX 3060 desktop 12 GB, 3060 Laptop 6 GB, 4060/5060 8 GB, 4050 Laptop 6 GB) come from general product knowledge, not from the survey.

### Gaps
- Steam does not publish hardware for Cyberpunk players specifically. The CP2077 player population may skew higher-end than all of Steam.
- No CDPR telemetry on settings and hardware use was found.
- The Steam Deck OLED GPU ID did not appear in the combined GPU list (it may be under "Other").
- Steam's processor-manufacturer page column headers were not parsed. That "last column = October" is inferred from the page layout.
