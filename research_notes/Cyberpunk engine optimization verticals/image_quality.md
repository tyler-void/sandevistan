# Cyberpunk 2077 Image Quality: Issues, Fixes, Cost, and the Upscaler/Frame-Generation Matrix (PC, game 2.x, current 2.5)

Research date: 2026-11-25. Scope: PC, game 2.0+ (older material is labelled with its patch era). Source-reliability note: several sites (Nexus Mods, TechSpot, Guru3D, GameGPU, GameLeap) refused automated fetching (HTTP 403). Claims from those sites come from search-result snippets, not full-page reads, and are marked "(snippet)". Treat them as lower confidence than pages that were fetched in full (CDPR 2.3 notes, Club386, TheFPSReview, Wccftech, OptiScaler GitHub/wiki, Ultra+ GitHub, gramern GitHub).

User context, from the brief and not externally sourced: RTX 3060 Laptop, 3440x1440, DLSS Quality with the Transformer model, no RT. At medium settings the user sees grainy foliage, pixelated shadows and blocky volumetric fog. Restoring Shadows and Volumetric Fog to High fixed part of this for about 8% fps. Engine option groups the user can reach include DLSS/*, DRS/*, FSR3/*, XESS/InternalMipBiasDelta, Editor/MipBias/*, Rendering/Shadows/Cascade*, Rendering/VolFog/*, Rendering/SpeedTree/* and Developer/FeatureToggles/*.

## Q1. What causes foliage/hair dithering and shimmering under DLSS/FSR/XeSS, and what fixes exist?

### Takeaway
Cyberpunk renders hair, fur and much foliage alpha with dithered (stochastic) transparency, and it relies on TAA or a temporal upscaler to blend the dither pattern into soft edges. At a lower internal resolution the dither is coarser and resolves less well, so it shows as grain, shimmer or pixelation. It is worst with weaker reconstruction (FSR 2/3, CNN DLSS) and at low render scales. The practical fixes are a better reconstruction model (DLSS Transformer K, or DLSS 4.5 M/L where affordable; FSR 4/4.1 on Radeon), a higher input resolution (DLAA, custom scale ratios, DLSS DRS that holds DLAA when headroom allows), and a correct negative texture mip bias. DLSS 4.5 presets cost RTX 20/30 owners roughly 14–24% more than DLSS 4 (K). That is the key trade-off for the user's RTX 3060 Laptop.

### Cited Findings
**Root cause (dithered transparency plus temporal AA)**
- Community explanation: Cyberpunk uses dithered transparency on hair and fur, and TAA blends it into smooth edges. Disabling TAA exposes the pattern. Disabling TAA also stops DLSS, FSR 2 and XeSS from working. These are Steam community posts, not CDPR documentation. — [Steam discussion (search summary)](https://steamcommunity.com/app/1091500/discussions/0/4635988522932728585); [PCGamingWiki forum: "let's find a way to disable TAA"](https://community.pcgamingwiki.com/topic/4776-cyberpunk-2077-lets-find-a-way-to-disable-taa)
- A Nexus mod (ID 10883) "alters a couple of hair material properties to help Anti-Aliasing blend the dithering in the hair better." It is meant for TAA-off plus ReShade FXAA setups, which shows that the dithering is baked into the material/shader. (snippet) — [Nexus Mods 10883](https://www.nexusmods.com/cyberpunk2077/mods/10883)
- Older (pre-transformer, 2021–2023) TechPowerUp comparisons found "excessive shimmering and flickering on vegetation, tree leaves and thin steel objects" with the then-current upscalers, and found that DLSS fixed shimmering on thin objects compared with native TAA. (snippet; older DLSS/FSR versions) — [TechPowerUp DLSS vs FSR](https://techpowerup.com/review/cyberpunk-2077-dlss-vs-fsr-comparison); [TechPowerUp XeSS 1.1 vs FSR 2.1 vs DLSS 3](https://techpowerup.com/review/cyberpunk-2077-xess-1-1-vs-fsr-2-1-vs-dlss-3-comparison)
- FSR 3 upscaling in patch 2.13 (Sept 2024) was criticised for "severe image quality degradation, shimmering and blurry textures" (Notebookcheck headline). — [Notebookcheck](https://www.notebookcheck.net/Cyberpunk-2077-AMD-FSR-3-disappoints-with-severe-image-quality-degradation-shimmering-and-blurry-textures.888344.0.html)
- PC Gamer advised Radeon owners to use XeSS instead of FSR in Cyberpunk (pre-FSR 4 era; headline only). — [PC Gamer](https://www.pcgamer.com/cyberpunk-2077-fsr-vs-xess/)

**DLSS Transformer (preset K) versus CNN**
- Patch 2.21 (Jan 2025) added a choice between the CNN and Transformer models for DLSS Super Resolution, Ray Reconstruction and DLAA on RTX GPUs, plus DLSS 4 Multi Frame Generation for RTX 50. — [Tom's Hardware](https://www.tomshardware.com/video-games/cyberpunk-2077-2-21-patch-adds-dlss-4-support-days-before-rtx-50-series-debut); [Destructoid](https://www.destructoid.com/cyberpunk-2077-introduces-support-for-dlss4-multi-frame-generation-and-transformer-based-upscaling/)
- Patch 2.21 also "fixed artifacts and smudging on in-game screens when using DLSS Ray Reconstruction." (snippet) — [RPG Site 2.21 notes](https://www.rpgsite.net/news/16783-cyberpunk-2077-patch-2-21-update-notes-dlss-4-rtx-50-series-photo-mode)
- Patch 2.3 (July 2025) "Fixed an issue where the DLSS Super Resolution Preset would invisibly revert from the CNN model to the Transformer model even though the UI still displayed the CNN model as active", and added a more detailed preset tooltip. (fetched official notes) — [CDPR Update 2.3 patch notes](https://www.cyberpunk.net/en/news/51674/update-2-3-patch-notes)
- Reviewers describe the transformer model as more stable in motion, with better hair (less aliasing). — [Wccftech DLSS 4 comparison (snippet)](https://wccftech.com/nvidia-dlss-4-comparison-red-dead-redemption-2/amp/)
- Counter-reports (anecdotal Steam threads): with the transformer model "foliage and grass and trees look awful", and ghosting "only happens on bushes and grass… tied to the FPS". — [Steam thread](https://steamcommunity.com/app/1091500/discussions/0/603020374162052136); [Steam thread](https://steamcommunity.com/app/1091500/discussions/7/603021342529310477)
- NVIDIA marketed DLSS 4 as eliminating ghosting in Cyberpunk. PCGH reported that the earlier RR 3.5.10 had not fully resolved ghosting (YouTuber Robbie Khan's demo). (snippet) — [PCGH DLSS 4 ghosting](https://www.pcgameshardware.de/Deep-Learning-Super-Sampling-Software-277618/News/DLSS-4-in-Cyberpunk-2077-1464568/); [PCGH RR 3.5.10](https://www.pcgameshardware.de/Deep-Learning-Super-Sampling-Software-277618/News/Ray-Reconstruction-eliminiert-Ghosting-in-Cyberpunk-2077-1434333/)

**DLSS 4.5 (second-generation transformer, presets M and L) and its cost on older RTX**
- Update 2.5 (live 22 Oct 2026) upgrades "the entire DLSS suite to DLSS 4.5". Multi Frame Generation, Ray Reconstruction and Super Resolution move to NVIDIA's second-generation AI models. The matching driver is GeForce 621.01. — [TheFPSReview](https://www.thefpsreview.com/?p=156171)
- After 2.5 the game runs the newest upscaling, frame-generation and RT-denoiser models by default. Before this, they were reachable through NVIDIA App overrides (since August 2025). Club386 says it "will conveniently just run with them out of the box regardless of your settings." — [Club386](https://www.club386.com/?p=160534)
- NVIDIA's default mapping: Preset M for Performance, Preset L for Ultra Performance, Preset K (DLSS 4.0) for the other modes. (snippet) — [Engadget](https://engadget.com/2307797/nvidia-dlss-4-5-presets-should-know)
- Cost on RTX 20/30: early community benchmarks put DLSS 4.5 at 14–24% slower than DLSS 4.0. One report puts the fps loss on an RTX 3080 Ti in Cyberpunk at up to 24%. (snippets) — [TechSpot news](https://www.techspot.com/news/110835-dlss-45-improved-visuals-come-20-performance-cost.html); [tbreak](https://tbreak.com/dlss-4-5-rtx-20-30-performance-loss/); [HotHardware RTX 50/40/30 benchmarks](https://hothardware.com/news/nvidia-dlss-45-benchmarked)
- Wccftech, RTX 3080, Cyberpunk Ultra with RT on: the hit from DLSS 3 (Preset E) to DLSS 4.5 (L for Ultra Performance, M otherwise) is "in the 8, 12 FPS range at all resolutions" (4K UP, 1440p Balanced, 1080p Quality), which it calls "lower than expected". No per-preset fps table. Dated 16 Jan 2026. (fetched) — [Wccftech](https://wccftech.com/not-bad-at-all-nvidia-dlss-4-5-performance-hit-on-the-rtx-3080-is-not-as-bad-as-expected-in-cyberpunk-2077/)
- On RTX 20, Preset M can deliver "even lower performance than native" (headline). — [Wccftech](https://wccftech.com/dlss-preset-m-shows-shaper-visuals-but-rtx-20-series-gpus-deliver-even-lower-performance-than-native/)
- L versus M on older GPUs (RTX 3090): L is typically 3–6% slower than M. Preset L usually gives the best foliage in Quality, Balanced and Performance modes, but "both preset L and preset M suffer from similar pattern artifacts, as seen in Cyberpunk 2077." (snippet; NoobFeed is a lower-tier source) — [NoobFeed L vs M](https://www.noobfeed.com/hardware/dlss-4-5-preset-l-vs-m-image-quality)
- For RTX 30 owners, Engadget suggests preset L, especially with RT. (snippet) — [Engadget](https://engadget.com/2307797/nvidia-dlss-4-5-presets-should-know)
- Notebookcheck: the second-generation transformer "brings improved visual fidelity with hidden performance penalty" (headline). — [Notebookcheck](https://www.notebookcheck.net/DLSS-4-5-image-quality-and-performance-analysis-2nd-gen-Transformer-brings-improved-visual-fidelity-with-hidden-performance-penalty.1194908.0.html)
- Hardware Unboxed/TechSpot published "DLSS 4.5 vs 4.0", but the page could not be fetched (403), so its conclusions are not captured here. — [TechSpot article 3080](https://www.techspot.com/article/3080-nvidia-dlss-45-vs-40/)

**Higher input resolution: DLAA, custom ratios, DRS**
- DLSSTweaks (Cyberpunk pack, Nexus 7415) can force DLAA, change DLSS scale ratios and switch presets. It installs as dxgi.dll plus dlsstweaks.ini beside Cyberpunk2077.exe. The page warns that the game may change mip bias depending on the DLSS level. OverrideDlssHud=1 shows NVIDIA's debug overlay for verification. (snippet; DLSS 3.1-era pack) — [Nexus Mods 7415](https://nexusmods.com/cyberpunk2077/mods/7415)
- OptiScaler offers "Ratio and DRS Overrides", "DLSS Presets", "Output Scaling" and RCAS/MAS sharpening. (fetched) — [OptiScaler README](https://github.com/optiscaler/OptiScaler)
- A native DLSS DRS (Dynamic Resolution Scaling) mode arrived around patch 2.11. A Reddit tester (skyj420) found that it lowers resolution only as much as needed to hold the target framerate, rather than stepping between presets. — [Wccftech](https://wccftech.com/cyberpunk-2077-nvidia-dlss-dynamic-resolution-scaling/)
- DRS is applied before Frame Generation, so the target applies to the upscaled base frame rate. It can stay at DLAA while the target is met. — [TweakTown](https://www.tweaktown.com/news/96020/cyberpunk-2077-introduces-brand-new-dlss-setting-called-drs-or-dynamic-resolution-scaling/index.html)
- DRS does not work with path tracing; enabling PT disables it. — [Wccftech](https://wccftech.com/cyberpunk-2077-nvidia-dlss-dynamic-resolution-scaling/); [GameStar](https://www.gamestar.de/artikel/patch-cyberpunk-2077,3393076.html)

**Texture blur and mip bias with upscalers**
- At launch (Dec 2020, 1.0x), NVIDIA's guidance was to bias texture mips to the output resolution, and coverage suggests CDPR had not done this. The community fix was NVIDIA Profile Inspector Texture LOD Bias = -3 (Reddit user kulind). — [Wccftech](https://wccftech.com/heres-how-to-improve-cyberpunk-2077-texture-sharpness-when-using-nvidia-dlss/); [TweakTown](https://www.tweaktown.com/news/76853/heres-the-fix-to-blurry-cyberpunk-2077-with-nvidia-dlss-enabled/index.html)
- Nexus 13027 states that it lowers mip-map levels to sharpen TAA and upscaler output. Nexus 10490's notes recommend enabling "Allow negative LODs" in the GPU control panel to improve DLSS/FSR textures. (snippets; values not captured) — [Nexus 13027](https://nexusmods.com/cyberpunk2077/mods/13027); [Nexus 10490](https://www.nexusmods.com/cyberpunk2077/mods/10490)

**FSR 4 / 4.1 on Radeon for foliage**
- Daniel Owen's testing (via Notebookcheck): FSR 4 on an RX 6800 XT (RDNA 2, INT8 mod) gives "cleaner visuals than FSR 3, particularly with foliage, holograms, and other fine details," with a smaller performance uplift. The headline cites 114 fps at 1440p Ultra. (snippet) — [Notebookcheck](https://www.notebookcheck.net/FSR-4-mod-brings-better-image-quality-over-FSR-3-on-RDNA-2-s-RX-6800-XT-with-114-FPS-at-1440p-Ultra-in-Cyberpunk-2077-but-there-s-a-catch.1121639.0.html)
- PurePC: INT8 FSR 4 on an RX 7900 XTX gives slightly lower fps than FSR 3.1, with clearly better image quality including less shimmering on grass. (snippet) — [PurePC](https://www.purepc.pl/amd-fsr-4-wykorzystujace-instrukcje-int8-mozna-uruchomic-na-kartach-radeon-rx-7000-i-rx-6000-a-takze-geforce-rtx-3000)

### Inferences
- For the user's foliage grain, the cheapest lever to test first is the DLSS model and preset. If 2.5 now forces the second-generation transformer (M/L) "regardless of settings" (Club386), an RTX 3060 Laptop may be paying a 14–24% tax. It may also be getting different foliage artifacts than K. DLSS/BackendPreset should be checked and forced to K, or to L/M, and each A/B'd with the cp2077-autobench skill.
- At 3440x1440, DLSS Quality renders at about 2293x960. Raising the ratio (for example 0.77–0.8 through DLSSTweaks/OptiScaler, or DRS with a target) is the direct fix for dither resolution. It probably costs less than DLAA. A mod that exposes a continuous render-scale slider plus a matching mip bias would serve 30-series laptops well.
- Mip bias is only partly solved by the game. The DLSSTweaks note says the game sets it per DLSS level, and Editor/MipBias/* and XESS/InternalMipBiasDelta exist. A custom scale ratio that leaves the mip bias at the preset's value would give blurrier textures than expected. The formula log2(render/output) - 1 (NVIDIA's guidance) should be applied to whatever custom ratio is used. This is an inference; CDPR's exact current formula was not found.

### Gaps
- No Digital Foundry or Hardware Unboxed Cyberpunk-specific comparison of K versus M versus L foliage/hair was retrieved (TechSpot 403; DF not found in searches). No per-preset fps table for an RTX 3060-class GPU at 3440x1440 was found.
- Whether 2.5's "newest models by default" overrides a user-selected K/CNN preset, or only changes the default, is not confirmed by official notes.
- CDPR's current mip-bias formula per upscaler, and whether Editor/MipBias/* changes it, was not documented in any source found.
- No source documents which CP2077 materials use dithered alpha (hair, fur, SpeedTree foliage, transparencies). The foliage part of the cause is inferred, not confirmed.

## Q2. Which engine/ini options improve quality cheaply (shadows, volumetric fog, LOD, mip bias), and what do modders/testers report?

### Takeaway
Public documentation of Cyberpunk's Rendering/Shadows/Cascade*, Rendering/VolFog/* and SpeedTree/LOD variables is very thin. No tester-published quality-per-ms table for them was found. The data that does exist is coarse menu-level data, mostly from 2020–2023. Screen-Space Reflections and Volumetric Fog are the two most expensive raster settings. Dropping fog to Medium visibly collapses it into "a single mass", and High versus Ultra ("Impressive") is near-indistinguishable. SSR at lower settings is grainy and undersampled. The user's finding (Shadows/Fog High fixes artifacts for about 8%) fits the general pattern: the Medium presets cut resolution and filtering, not just range. That points to a mod opportunity in finer-grained engine variables.

### Cited Findings
- Volumetric Fog: dropping to Low adds "another 10-15 percent" fps (launch-era, Tom's Hardware). A 2.0-era test (Exputer) reported about a 10% loss at higher settings. GameGPU: "no noticeable difference was observed between 'High' and 'Impressive'", while "Medium made the fog appear as a single mass". (snippets) — [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-performance-preview); [Exputer 2.0 settings](https://exputer.com/guides/settings/best-cyberpunk-2077-pc-settings-for-high-fps/); [GameGPU settings comparison](https://en.gamegpu.com/test-gpu/action-fps-tps/cyberpunk-2077-obzor-i-sravnenie-graficheskikh-nastroek)
- SSR: turning it off gave a 12% performance boost on its own (launch-era PC Gamer). Tom's Hardware recommends dropping SSR to Medium or Off first. — [PC Gamer best settings](https://www.pcgamer.com/the-best-settings-for-cyberpunk-2077); [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-performance-preview)
- Overclock3D (Phantom Liberty/2.0 era) recommends Volumetric Fog, Volumetric Clouds, SSR and Mirrors at Medium for significant gains. (snippet) — [Overclock3D PL optimisation guide](https://overclock3d.net/reviews/software/cyberpunk-2077-phantom-liberty-pc-performance-review-and-optimisation-guide/6/)
- SSR grain: since patch 1.3, SSR "have become less grainy. However, they're still very undersampled." Disabling SSR "makes the game look way cleaner". The "Grainy SSR Begone" ReShade-based mod targets SSR grain at lower settings. (community snippets) — [Steam guide/discussion (search summary)](https://steamcommunity.com/app/1091500/discussions/0/2988665684333140890); [Nexus 3404](https://www.nexusmods.com/cyberpunk2077/mods/3404)
- Earlier SSR quality mods for non-RTX users exist (1.x era). — [Notebookcheck SSR mod](https://www.notebookcheck.net/Cyberpunk-2077-mod-attempts-to-soup-up-screen-space-reflections-for-users-without-GeForce-RTX-graphics-cards.529155.0.html); [Wccftech SSR mod](https://wccftech.com/cyberpunk-2077-new-mod-improves-screen-space-reflections/)
- Volumetric fog can be disabled outright with `[Developer/FeatureToggles] VolumetricFog = False` in a Rendering ini under `engine/config/platform/pc`, a performance-only change. — [WhatIfGaming](https://whatifgaming.com/?p=2651)
- Nexus ini mods claim to "greatly improve Shadows, Lighting, Fog, Crowds, Traffic and Render Distance" via user.ini. Some note that a tweak file will override other ini tweaks in the same folder. (snippets; no variable list or cost data captured) — [Nexus 9646](https://www.nexusmods.com/cyberpunk2077/mods/9646); [Nexus 5927](https://www.nexusmods.com/cyberpunk2077/mods/5927/)
- A "grainy graphics" fix mod was covered by TechRadar (1.x era; headline only). — [TechRadar](https://techradar.com/news/cyberpunk-2077-mod-fixes-grainy-graphics-plaguing-some-pc-gamers)
- Ultra+ to-do items include sun-shadow sharpness by time of day, and note that auto-detecting NSGDD and vegetation LOD would need redscript. Its RT side exposes BVH distance scaling per tier (Low 1000, Med 2000, High 3000, Insane 5000) and SceneScale. (fetched) — [Ultra+ GitHub](https://github.com/sammilucia/cyberpunk-ultra-plus)

### Inferences
- The user's 8% cost for Shadows+Fog High is probably dominated by one or two sub-parameters: shadow-map resolution or cascade filter for the pixelated shadows, and froxel/grid resolution for the blocky fog. Either can probably be raised alone at a fraction of the full preset cost. The quality jump from Medium to High fog ("single mass" versus volumetric) and the near-zero gain from High to Ultra both support a targeted "High-resolution fog grid, Medium-everything-else" variant. Each candidate variable (Rendering/VolFog/*, Rendering/Shadows/Cascade*FilterSize/ranges) should be A/B'd with the autobench skill and screenshotted.
- SSR grain is another Medium-tier artifact that a variable-level tweak (sample count or resolution) might fix cheaply. No source documents the CP2077 SSR variables, so this needs in-engine discovery.

### Gaps
- No public, current (2.x) documentation or tester data was found for Rendering/Shadows/Cascade* (ranges, filter sizes, biases), Rendering/VolFog/* (grid resolution, slices, temporal reprojection) or Rendering/SpeedTree/* (LOD distances, dither crossfade). Searches returned only on/off toggles and generic ini packs.
- No source quantified LOD pop-in in 2.x, or what NSGDD/vegetation-LOD changes cost.
- No 2.x-era (post-2023) per-setting performance-cost table was retrieved. The figures above are launch or 2.0 era and do not use the user's hardware.

## Q3. Upscaler and frame-generation matrix for 2.x per GPU generation, and trade-offs

### Takeaway
As of 2.5 (22 Oct 2026), the native game offers the following:
- **DLSS 4.5 suite (RTX only):** second-generation transformer SR/RR on all RTX GPUs; DLSS FG on RTX 40/50; MFG up to 6x plus Dynamic MFG on RTX 50.
- **FSR:** FSR 4 upscaling on supported Radeon. FSR 3.1 FG works on any GPU and, since 2.3, with any upscaler, so DLSS SR plus FSR FG is officially allowed.
- **XeSS:** XeSS 2 upscaling on any GPU; XeSS FG on supported (Intel Arc) hardware.

FSR 4 reaches RX 7000 officially via FSR 4.1 INT8 in Adrenalin 26.6.2; RDNA 2 is expected in early 2027. RX 6000 and RTX 20/30 owners can run leaked INT8 FSR 4 through OptiScaler. OptiScaler adds FG options (XeFG and FSR4-FG through OptiFG, dlssg-to-fsr3) and HUD fixes, but its Cyberpunk page warns against FSR-FG inputs. Patch 2.5 reportedly dropped FSR 3 upscaling (keeping FSR 2.1, FSR 4 and FSR 3.1 FG); this rests on unverified snippets.

### Cited Findings
**Native timeline**
- 2.13 (Sept 2024): FSR 3 frame generation for non-RTX GPUs ("not FSR 3.1, but it works with basically any graphics card"). The game lacked Anti-Lag 2, which would have reduced FSR 3 FG's latency penalty. FG to 60 fps "can make the game feel like a 30 FPS experience". — [Tom's Hardware](https://www.tomshardware.com/pc-components/gpus/cyberpunk-2077-finally-gets-fsr3-frame-gen-for-non-rtx-gpus-its-not-fsr-31-but-it-works-with-basically-any-graphics-card); [ComputerBase](https://www.computerbase.de/2024-09/patch-2-13-amd-fsr-3-ist-jetzt-in-cyberpunk-2077-verfuegbar/)
- 2.21 (Jan 2025): DLSS 4 MFG for RTX 50; Transformer/CNN choice for SR, RR and DLAA on all RTX. — [Tom's Hardware](https://www.tomshardware.com/video-games/cyberpunk-2077-2-21-patch-adds-dlss-4-support-days-before-rtx-50-series-debut)
- 2.3 (17 July 2025), fetched official notes:
  - "Added support for AMD FidelityFX Super Resolution 4 for compatible AMD GPUs." The option is hidden "until the supporting AMD driver is installed."
  - "Added support for AMD FidelityFX Super Resolution Frame Generation 3.1 for compatible hardware. It can now be used in combination with any upscaler."
  - "Added support for Intel XeSS 2.0, with XeSS Frame Generation available on compatible hardware."
  - HDR10+ GAMING.
  — [CDPR Update 2.3 patch notes](https://www.cyberpunk.net/en/news/51674/update-2-3-patch-notes)
- Conflict: a TechPowerUp forum post (quoting CDPR forums) says 2.3 did not add FSR 3.1 upscaling, only FSR 3.1 FG, and that FSR 2.1/3.0 remained the listed upscalers. — [TechPowerUp forum](https://www.techpowerup.com/forums/posts/5555246)
- XeSS FG in Cyberpunk's menu is locked to Intel Arc on AMD GPUs; OptiScaler is the route to run it on AMD. In that (lower-tier) test, XeSS FG reached 158.2 fps against FSR 3.1 FG's 141.1 fps. FSR 3.1 FG had the most consistent 1%/0.1% lows (90.9/71.6 fps). GPU and resolution were not captured. (snippet) — [NoobFeed](https://www.noobfeed.com/hardware/anr-fsr-xess-frame-gen-amd-gpu)
- 2.5 (22 Oct 2026):
  - DLSS 4.5 across the suite, with MFG, RR and SR on second-generation models; GeForce 621.01 driver; "ray tracing performance improvements". — [TheFPSReview](https://www.thefpsreview.com/?p=156171)
  - Dynamic MFG varies the multiplier ("typically 2x to 6x") with distance from a target. Example: a 360 fps target moves from 6x at 60 fps to 4x at 90 fps. — [Club386](https://www.club386.com/?p=160534)
  - Up to 6X MFG, Dynamic MFG and the second-generation transformer model are in-game; HDR colour accuracy improved. (snippets) — [Wccftech 2.5](https://wccftech.com/cyberpunk-2077-update-2-5-edgerunners-2-crew-dual-wielding-console-mods/); [PCGH](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/News/Patch-25-Konsolen-Mod-DLSS-45-1557532/)
  - Reported AMD-side change: FSR 3 upscaling removed; FSR 2.1, FSR 4 and FSR 3.1 FG kept; RT performance optimised. (snippets only; both pages 403) — [GameGPU](https://en.gamegpu.com/news/igry/patch-2-5-dlya-cyberpunk-2077-razmerom-24-gb-prineslo-podderzhku-dlss-4-5-fsr-4-i-bezochkovogo-3d); [GameLeap](https://www.gameleap.com/articles/cyberpunk-2077-2-5-patch-notes-edgerunners-2-update)
  - Club386 (21 Oct 2026) did not confirm any FSR/XeSS changes and wished for FSR Redstone (ray regeneration, ML FG) and native XeSS 3. — [Club386](https://www.club386.com/?p=160534)
  - The AMD driver notes document "a known crash in Cyberpunk" with FSR + Anti-Lag + frame generation + a second display. — [TheFPSReview](https://www.thefpsreview.com/?p=156171)

**Per-GPU-generation status**
- **RTX 50:** full DLSS 4.5, including 6x MFG and Dynamic MFG. — [TheFPSReview](https://www.thefpsreview.com/?p=156171); [Club386](https://www.club386.com/?p=160534)
- **RTX 40:** DLSS FG (2x) plus DLSS 4.5 SR/RR. MFG is RTX 50-only per the 2.21 coverage. — [Tom's Hardware](https://www.tomshardware.com/video-games/cyberpunk-2077-2-21-patch-adds-dlss-4-support-days-before-rtx-50-series-debut)
- **RTX 20/30:**
  - DLSS SR/RR (Transformer K or 4.5 M/L at a 14–24% higher cost than K). — [TechSpot news](https://www.techspot.com/news/110835-dlss-45-improved-visuals-come-20-performance-cost.html)
  - No DLSS FG. FSR 3.1 FG can pair with DLSS SR natively since 2.3. — [CDPR 2.3 notes](https://www.cyberpunk.net/en/news/51674/update-2-3-patch-notes)
  - FSR 4 INT8 works via OptiScaler, including on RTX 30. — [HotHardware](https://hothardware.com/news/amd-source-code-leak-fsr-4-on-rx-7000-and-rtx-30-gpus); [Tom's Hardware](https://www.tomshardware.com/pc-components/gpus/latest-fsr-4-source-code-leak-lets-you-run-amds-ai-upscaling-tech-on-nearly-any-gpu-no-linux-required)
- **RX 9000 (RDNA 4):** native FSR 4 (FP8); 2.3 needed a later AMD driver. — [CDPR 2.3 notes](https://www.cyberpunk.net/en/news/51674/update-2-3-patch-notes); [PCGamesN](https://www.pcgamesn.com/amd/cyberpunk-2077-fsr-4-update)
- **RX 7000 (RDNA 3):** official FSR 4.1 via Adrenalin 26.6.2, using the INT8 model (RX 9000 uses FP8). It is expected to be slower than on RDNA 4. AMD said image quality would be identical across RDNA 3 and 4. — [Tom's Hardware](https://www.tomshardware.com/pc-components/gpu-drivers/amd-brings-official-fsr-4-1-support-to-rx-7000-series-gpus-int8-model-now-available-in-300-games-rdna-3-apus-also-getting-fsr-4-1-soon); [PC Gamer](https://www.pcgamer.com/hardware/graphics-cards/true-to-its-word-amd-brings-fsr-4-1-to-radeon-rx-7000-series-card-owners-with-its-latest-adrenalin-drivers/); [Notebookcheck](https://notebookcheck.net/amd-expands-fsr-4-1-beyond-rdna-4-after-community-backlash.1297216.0.html)
  - One Reddit tester's 7900 XTX went from 24 fps (4K, RT Ultra, native) to about 50 fps with FSR 4.1, and just under 61 fps in Performance mode. This is a single unverified result. — [Wccftech](https://wccftech.com/amds-fsr-4-1-doubles-rx-7900-xtx-frame-rates-in-cyberpunk-2077-jumping-from-24-to-50-fps-at-4k/); [Club386](https://www.club386.com/?p=148490)
  - Earlier leaked INT8 FSR 4 via OptiScaler ran 6–7 fps slower than FSR 3.1 at 1440p max with RT on a 7900 XTX. (snippet) — [Wccftech](https://wccftech.com/leaked-amd-fsr-4-int8-files-helps-users-turn-on-fsr-4-on-rx-7000-on-windows/)
- **RX 6000 (RDNA 2):**
  - Official FSR 4.1 is expected in early 2027. AMD announced in May 2026 that FSR 4.1 was coming to RDNA 3 and RDNA 2. — [GamingOnLinux](https://www.gamingonlinux.com/2026/05/amd-announce-fsr-upscaling-4-1-officially-coming-to-rdna-3-and-rdna-2/page=1/); [Notebookcheck](https://notebookcheck.net/amd-expands-fsr-4-1-beyond-rdna-4-after-community-backlash.1297216.0.html)
  - Until then, INT8 FSR 4 via OptiScaler: the OptiScaler team fixed INT8 FSR 4 ghosting on RX 6000. — [Tom's Hardware](https://www.tomshardware.com/pc-components/gpus/optiscaler-team-fixes-int8-fsr-4-ghosting-on-rx-6000-series-gpus-adds-support-for-the-latest-adrenalin-drivers)
- **Intel Arc:** XeSS 2 plus XeSS FG natively since 2.3, and HDR10+ on certified Intel GPUs. — [CDPR 2.3 notes](https://www.cyberpunk.net/en/news/51674/update-2-3-patch-notes)
- **Steam Deck:** no current (2.5) data retrieved; the SteamDeckHQ 2.5 article fetch failed. — [SteamDeckHQ](https://steamdeckhq.com/news/cyberpunk-2077-25-update/)

**OptiScaler specifics for Cyberpunk** (fetched wiki page, last tested on 0.9.3 with an RX 9070 XT, Win11 24H2)
- Filename `dxgi.dll` or `wininet.dll`. Supported inputs: DLSS, FSR3, FSR3.1/4, XeSS.
- "Avoid using DLSS inputs on AMD/Intel with PT as the game tries to force DLSS RR, leading to a noisy image." "Use either FSR or XeSS inputs (XeSS are considered better)."
- The only listed FG input is DLSSG via Streamline: "Avoid FSR-FG inputs!"
- AMD crashed on RT Reflections/PT (driver issue), "Fixed as of AMD driver 26.3.1."
— [OptiScaler wiki: Cyberpunk 2077](https://github.com/optiscaler/OptiScaler/wiki/Cyberpunk-2077)

**OptiScaler general** (fetched README)
- Outputs: XeSS, FSR 2.1.2/2.2.1, FSR 3.x, FSR 4.x (README: "officially, RDNA4 and RDNA3 dGPUs only"), DLSS.
- OptiFG (DX12-only, experimental) can output FSR3-FG, XeFG or FSR4-FG. Nukem's dlssg-to-fsr3 is bundled since 0.9 for games with native DLSS-FG.
- "FSR3-FG under OptiFG requires HUDfix to avoid HUD ghosting"; "FSR4-FG uses an ML model that handles the HUD".
- Fakenvapi injects Reflex hooks / Anti-Lag 2 (RDNA1+) / LatencyFlex / XeLL.
- Warning: not for online games (anti-cheat).
— [OptiScaler README](https://github.com/optiscaler/OptiScaler)

**Other notes**
- AMD Ray Regeneration in Cyberpunk via OptiScaler was described as "surprisingly good" (headline only). — [Wccftech](https://wccftech.com/i-tested-amds-ray-regeneration-in-cyberpunk-thanks-to-optiscaler-and-its-surprisingly-good/)
- Latency (2.3, RDNA 4): PCGamesN measured about 24 ms system latency with FSR upscaling against 35 ms at native, because of the higher frame rate. This is upscaling, not FG. (snippet) — [PCGamesN](https://www.pcgamesn.com/amd/cyberpunk-2077-fsr-4-update)
- FG HUD artifacts: TechSpot's DLSS 3 revisit (2023) found floating UI elements above drivers "garbled in motion" with FG, one of the most noticeable artifacts. (snippet; old) — [TechSpot DLSS 3 revisit](https://www.techspot.com/article/2639-dlss-3-revisit/)
- NVIDIA developer forum users report FG "works but with significant timing issues" in Cyberpunk. (title only) — [NVIDIA dev forums](https://forums.developer.nvidia.com/t/cyberpunk-2077-and-other-games-frame-gen-works-but-with-significant-timing-issues/344181)
- gramern "cp77-ghosting-fix" (MIT, GitHub; listed for 2.3) places near-invisible HUD masks, projected in real time from world-to-screen, vehicle and camera data since 4.0.0-alpha, to stop FG ghosting. It targets modded FSR3 FG and calls the native FSR 3.0 FG "bad". Its "Contextual Frame Generation" toggles FG by in-game event and needs DLSS Enabler plus a bridge DLL. Dependencies: redscript 0.5.28+, CET 1.36+, RED4ext 1.28+, ArchiveXL 1.24+, Codeware 1.17+. It is usable at 30+ fps base; Contextual FG recommends 55+ base fps. — [GitHub gramern/cp77-ghosting-fix](https://github.com/gramern/cp77-ghosting-fix); [Nexus 13029](https://www.nexusmods.com/cyberpunk2077/mods/13029)

### Inferences
- For an RTX 30 user, the official best combination since 2.3 is DLSS SR (K, or M/L if affordable) plus native FSR 3.1 FG, with Reflex still active on the NVIDIA path. FSR 3.1 FG's HUD and ghosting behaviour is the main artifact risk. The native implementation does not get ML HUD handling (FSR4-FG is only via OptiScaler OptiFG, and OptiScaler's Cyberpunk page warns against FSR-FG inputs).
- Whether XeSS FG can be paired with DLSS SR natively on non-Arc GPUs could not be confirmed. The NoobFeed snippet says it is Arc-locked in Cyberpunk's menu.
- Given the 2.5 crash note (FSR + Anti-Lag + FG + second display), Radeon users with multi-monitor setups are a known risk group as of 2.5.

### Gaps
- Official CDPR 2.5 patch-note text on FSR/XeSS (FSR 3 removal, FSR 4.1/Redstone, XeSS version) could not be fetched; only snippets.
- No measured latency numbers comparing DLSS FG, FSR 3.1 FG and XeSS FG in Cyberpunk 2.x were found.
- Lossless Scaling: no Cyberpunk-specific test was found in this pass.
- DLSS Enabler (FG on RTX 20/30 or AMD via DLSSG emulation): only indirect mention via the gramern dependency; no tests found.
- Steam Deck 2.5 upscaler/FG behaviour: not retrieved.
- Whether the native FSR 4 option in 2.5 runs FSR 4.1 (FidelityFX SDK upscaler 4.1.1 per the user's file inventory) and appears on RX 7000 via the in-game menu or only via the driver override: not confirmed by any source found.

## Q4. ReShade/LUT/"vanilla-plus" visual mods (cheap versus expensive), and RT/PT optimisation mods (Ultra+)

### Takeaway
Measured cost data for Cyberpunk ReShade or LUT presets was not found. What exists is mod-page claims. Generally, single-pass LUT/colour presets are near-free, while ReShade SSR/AO/denoise passes, such as Grainy SSR Begone, cost more. Ultra+ is the main RT/PT optimisation mod. Its public GitHub stopped being open source after v5.5.0 and development moved to a private Discord, which leaves an open-source gap in RT/PT tuning for mid-range GPUs.

### Cited Findings
- Ultra+ goals: "Speed up PT as much as possible ('Fast') so more people can play it", "Ray tracing + path tracing for AMD and lower-powered PCs", "Change modes in real-time so users can see differences for themselves", and fix PT/RT bugs addressable through engine changes. (fetched) — [Ultra+ GitHub](https://github.com/sammilucia/cyberpunk-ultra-plus)
- Ultra+ to-do and engine variables: RR/NRD denoiser handling; ReGIR (ReGIRDI/ReGIRGI); light batch size 512+; HitDistanceRoughnessScale, HitDistanceRoughnessExpScale, SceneScale; BVH distance scaling (Low 1000 / Med 2000 / High 3000 / Insane 5000); an NSGDD toggle for VRAM config; streaming options. The README gives no benchmark claims. — [Ultra+ GitHub](https://github.com/sammilucia/cyberpunk-ultra-plus)
- "Note: v5.5.0 of Cyberpunk Ultra+ is the last version that is open source." Development moved to the private Discord "The Ultra Place". — [Ultra+ GitHub](https://github.com/sammilucia/cyberpunk-ultra-plus)
- Grainy SSR Begone requires ReShade. Nexus 10883 is a material tweak for TAA-off plus ReShade FXAA hair. (snippets) — [Nexus 3404](https://www.nexusmods.com/cyberpunk2077/mods/3404); [Nexus 10883](https://www.nexusmods.com/cyberpunk2077/mods/10883)
- OptiScaler documents compatibility with ReShade and SpecialK on a dedicated wiki page (index only captured). — [OptiScaler wiki index](https://github.com/optiscaler/OptiScaler/wiki)

### Inferences
- An open-source equivalent of Ultra+'s raster-side ideas would fill the gap Ultra+ left by closing. Time-of-day sun-shadow sharpness, vegetation LOD and NSGDD control apply to no-RT players like the user, not just PT users.

### Gaps
- No measured ms cost for any popular Cyberpunk ReShade/LUT preset (e.g. Nova LUT, Preem, "vanilla-plus" weather/lighting packs) was found; Nexus pages blocked fetching.
- No benchmark data for Ultra+ on mid-range GPUs was found (the README makes no claims). The current closed-source feature set is unknown.

## Q5. What would be the most valuable quality-per-millisecond mod the community lacks?

### Takeaway
Based on the gaps above, the highest-value missing piece is an open-source, benchmark-validated quality-per-ms tuner. It would set the per-variable engine options that the menu presets bundle: VolFog grid resolution, shadow cascade resolution/filter, SSR samples, SpeedTree LOD. It would also pair a custom upscaler render scale with a correct mip bias, and pick a DLSS preset (K versus M/L) by GPU generation. No public mod documents these variables for 2.x. Ultra+ is closed after v5.5.0 and PT-focused, and DLSSTweaks/OptiScaler handle render scale but not engine-side mip bias or raster quality.

### Cited Findings
- Medium fog collapses into "a single mass", and High is near-identical to the top tier. — [GameGPU settings comparison](https://en.gamegpu.com/test-gpu/action-fps-tps/cyberpunk-2077-obzor-i-sravnenie-graficheskikh-nastroek)
- SSR is "still very undersampled" (post-1.3) and one of the most expensive raster settings. — [Steam discussion (search summary)](https://steamcommunity.com/app/1091500/discussions/0/2988665684333140890); [PC Gamer](https://www.pcgamer.com/the-best-settings-for-cyberpunk-2077)
- DLSS 4.5 costs RTX 20/30 14–24% over DLSS 4 K, and 2.5 runs the newest models by default. — [TechSpot news](https://www.techspot.com/news/110835-dlss-45-improved-visuals-come-20-performance-cost.html); [Club386](https://www.club386.com/?p=160534)
- The game sets mip bias per DLSS level, so custom ratios need matching bias. — [Nexus 7415 DLSSTweaks pack (snippet)](https://nexusmods.com/cyberpunk2077/mods/7415)
- Ultra+ is no longer open source after v5.5.0. — [Ultra+ GitHub](https://github.com/sammilucia/cyberpunk-ultra-plus)
- The FG HUD-mask mod lists 2.3 and targets modded FSR3 FG. It is not documented for native 2.5 FG paths (FSR 3.1 FG, DLSS 4.5 MFG/Dynamic MFG). — [GitHub gramern/cp77-ghosting-fix](https://github.com/gramern/cp77-ghosting-fix)

### Inferences
Ranked candidates for the sandevistan repo (inference, to be validated with the cp2077-autobench skill):
1. **"Medium+" raster profile.** Keep Medium costs, but raise only the sub-variables that cause visible artifacts: volumetric fog grid/resolution, shadow-cascade resolution/filter size, and SSR resolution/samples. Each would be benchmarked per variable for ms cost. This targets the user's exact symptoms (blocky fog, pixelated shadows) and could plausibly recover most of the High-preset look for well under the observed 8%. This is a hypothesis, not a measured result.
2. **Upscaler-aware mip-bias and render-scale manager.** Pick a render ratio (for example 0.75–0.85 for ultrawide on RTX 30), apply the matching negative mip bias through Editor/MipBias/* or XESS/InternalMipBiasDelta, and pin a DLSS preset (K on RTX 20/30, M/L on 40/50) through DLSS/BackendPreset. It would surface a warning if 2.5's "latest model by default" is silently overriding the choice.
3. **Foliage-dither stabiliser.** Investigate SpeedTree/foliage dither or crossfade parameters and the hair material properties (as Nexus 10883 does for hair) so dithered alpha resolves better at upscaled input resolutions.
4. **Native-FG HUD/ghosting masks for 2.5.** Port the gramern approach (MIT) to native FSR 3.1 FG and DLSS MFG paths and current dependency versions.
5. **Open-source RT-lite / PT-lite profile.** Fill the Ultra+ gap using its documented public variable set (BVH distance scale, SceneScale, ReGIR, hit-distance scales).

### Gaps
- None of the candidate mods' quality-per-ms has been measured. All rankings are inference from the artifact and cost evidence above, and need in-game A/B testing on the user's RTX 3060 Laptop at 3440x1440.
- No source confirms which Rendering/VolFog, Rendering/Shadows or SpeedTree variables actually control resolution versus range, so candidate 1 needs engine-variable discovery (e.g. CET or the RED modding community's variable dumps).
