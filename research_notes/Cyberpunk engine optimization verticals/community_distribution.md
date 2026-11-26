# Community Trust, Distribution, Crowd-Sourced Measurement and Policy for CP2077 Performance Mods (as of 2026-11-25)

Scope note: the research covers what makes performance and image-quality mods trusted and sustainably maintained, CP2077 distribution and compatibility practice around patch 2.5 ("Edgerunners II", released 2026-10-22), prior art for crowd-sourced benchmark data and per-mod overhead profiling, and legal, policy and anti-cheat constraints. Nexus Mods pages returned HTTP 403 to direct fetches, so Nexus mod-page details below come from search-engine extracts of those pages and are marked as such. GitHub stats were pulled from the GitHub REST API on 2026-11-25.

## Q1. Case studies: what separates community-standard performance mods from placebo or abandoned ones?

### Takeaway
The perf tools that became standards (CET, DXVK/vkd3d-proton, OptiScaler, Special K, SSE Engine Fixes, Ultra Plus) share five things: open or well-documented code, conservative and specific claims (often "fewer drops", not "more FPS"), per-game or per-hardware documentation, an in-game or config UI, and maintainers who ship fixes quickly after game patches. Trust was lost through untested config "fixes" that independent testing debunked (CP2077's memory_pool_budgets.csv), through paywalls and DRM (PureDark's Starfield DLSS mod), and through silent breakage after patches.

### Cited Findings
**Maintenance and openness: GitHub snapshot on 2026-11-25 (GitHub API)**
- Cyber Engine Tweaks: 4,857 stars, GPL-3.0, last push 2026-11-24, 54 open issues. [GitHub: maximegmd/CyberEngineTweaks](https://github.com/maximegmd/CyberEngineTweaks)
- RED4ext: 517 stars, MIT, last push 2026-11-23. [GitHub: wopss/RED4ext](https://github.com/wopss/RED4ext)
- redscript: 550 stars, MIT, last push 2026-11-23. [GitHub: jac3km4/redscript](https://github.com/jac3km4/redscript)
- TweakXL, ArchiveXL and Codeware: about 141–146 stars each, all MIT, all pushed in November 2026. [TweakXL](https://github.com/psiberx/cp2077-tweak-xl); [ArchiveXL](https://github.com/psiberx/cp2077-archive-xl); [Codeware](https://github.com/psiberx/cp2077-codeware)
- OptiScaler: 12,954 stars, GPL-3.0, last push 2026-11-24. This is the most-starred project in the set apart from DXVK. [GitHub: optiscaler/OptiScaler](https://github.com/optiscaler/OptiScaler)
- Special K: 2,174 stars, GPL-3.0. [GitHub: SpecialKO/SpecialK](https://github.com/SpecialKO/SpecialK)
- DXVK: 18,560 stars, Zlib. vkd3d-proton: 3,054 stars, LGPL-2.1. Both pushed 2026-11-25. [DXVK](https://github.com/doitsujin/dxvk); [vkd3d-proton](https://github.com/HansKristian-Work/vkd3d-proton)
- SSE Engine Fixes (Skyrim): 205 stars, MIT, last push 2026-08-29. [GitHub: aers/EngineFixesSkyrim64](https://github.com/aers/EngineFixesSkyrim64)

**Honest, scoped claims as a trust signal**
- CET's performance messaging said average FPS would not rise when GPU-bound, only that drops would be less frequent ("there will be no increase in performance on your average FPS but fewer FPS drops"). The early "performance overhaul" fixes it listed were AMD SMT, Spectre mitigation, the AVX crash and PoolCPU/PoolGPU allocation. Source: a mirror listing, so secondary. [modland.net CET listing](https://www.modland.net/cyberpunk-2077-mods/tools/performance-overhaul.html); [cyberpunk2077mod.com CET listing](https://www.cyberpunk2077mod.com/cyber-engine-tweaks/)
- SSE Engine Fixes separates bugfixes from optional, configurable "VMTweaks". A Nexus page states it does not increase or decrease FPS at default settings. Source: search extract of the Nexus and STEP pages. [STEP wiki: SSE Engine Fixes](https://stepmodifications.org/wiki/SkyrimSE:SSE_Engine_Fixes); [Nexus SSE mod 17230](https://nexusmods.com/skyrimspecialedition/mods/17230?tab=logs)

**Per-hardware presets and in-game UI (CP2077 Ultra Plus)**
- Ultra Plus (Nexus mod 10490, by sammilucia with Xerme co-credited) has a changelog reaching v6.0.0 and states the mods stay free with optional Patreon support. Install involves copying a GPU-specific VRAM INI plus one Ultra+ INI. A separate "Ultra+ Control" engine panel and an Ultra+ Mod Manager exist, and support runs through the "Ultra Place" Discord. Source: search extract; the Nexus page itself returned 403. [Nexus: Ultra Plus](https://www.nexusmods.com/cyberpunk2077/mods/10490); [Nexus posts tab](https://nexusmods.com/cyberpunk2077/mods/10490?tab=posts)
- Press coverage repeated Ultra Plus's claim of up to 40% faster path tracing with little visual loss. Its "Insane" preset was reserved for RTX 40-series GPUs. These are the author's claims as reported, not independent measurements. [Wccftech](https://wccftech.com/cyberpunk-2077-mod-path-tracing-improves-performance/); [The FPS Review](https://www.thefpsreview.com/?p=108290); [DSOGaming](https://www.dsogaming.com/pc-performance-analyses/this-cyberpunk-2077-mod-can-improve-path-tracing-performance-by-up-to-40/)

**Special K: per-game configuration and knowledge base**
- Special K stores configuration per game, with "master" presets that apply to every game and "default_<DLL>.ini" presets that apply on first launch or reset. The wiki is the project's main knowledge base, and the help menu links to PCGamingWiki for each game. [Special K wiki](https://wiki.special-k.info/); [Steam group](https://steamcommunity.com/groups/SpecialK_Mods)

**"Optimized Settings" guides: tiered presets measured against a baseline**
- r/OptimizedGaming's CP2077 guide, by "Verified Optimizer" TheHybred, defines tiers that build on each other: Optimized Quality, Balanced and Low. Each tier's uplift is measured against Ultra and Medium-to-Lowest with no upscaling and no RT/PT. It was last updated for 2.0 (2023-09-26). Its GPU-to-60fps list was the weakest evidence: commenters said it was based on tests in difficult areas. Source: reddit mirror. [r/OptimizedGaming thread mirror](https://reddit.rtrace.io/r/OptimizedGaming/comments/qw0d9d/cyberpunk_2077_optimized_settings/hx4j3ik/?context=3)
- TechSpot's 2.0/Phantom Liberty guide benchmarks each setting individually on a fixed rig (RTX 4070 + 7800X3D). NVIDIA publishes per-GPU and per-resolution settings charts. [TechSpot](https://www.techspot.com/guides/2745-cyberpunk-20-phantom-optimization/); [NVIDIA](https://www.nvidia.com/en-us/geforce/news/cyberpunk-2077-optimize-rtx-settings)

**Governance model for long-lived community patches**
- The Starfield Community Patch is MIT-licensed and has no fixed leader: "caretakers" coordinate, and the role is fluid. Each submission is reviewed by the core team and discussed with the community before acceptance, and contributors are credited on the project site. The founders included Halgari (Wabbajack, Nexus app lead) and Noggog (Mutagen/Synthesis). [Nexus news: Starfield Community Patch](https://www.nexusmods.com/rust/news/14877)

**Trust failure 1: placebo config edits (CP2077, December 2020)**
- A viral claim said editing memory_pool_budgets.csv improved performance. ComputerBase tested it after many community reports and found no gains. CDPR removed the file in a hotfix and described it as a development leftover with no effect on the shipped game. Some outlets, such as Trusted Reviews, had reported significant gains, which shows how anecdotes spread before testing. [PCGamesN](https://www.pcgamesn.com/cyberpunk-2077/config-file-fix); [GOG forum, hotfix 1.05 notes](https://gog.com/forum/cyberpunk_2077/hotfix_105); [ComputerBase](https://www.computerbase.de/2020-12/cyberpunk-2077-ram-pool-optimizer/); [Trusted Reviews (pro-claim)](https://www.trustedreviews.com/news/gaming/cyberpunk-2077-pc-performance-can-be-vastly-improved-by-one-simple-file-change-4114386)
- A Reddit test thread, "memory budget file mod real memory usage tests", argued the game manages memory regardless of the file. [r/cyberpunkgame mirror](https://lr.in.psf.lt/r/cyberpunkgame/comments/kfe6dz/memory_budget_file_mod_real_memory_usage_tests)

**Trust failure 2: paywalls and DRM (Starfield DLSS3, 2023)**
- PureDark put the Starfield DLSS3 frame-generation mod behind Patreon with DRM authentication. It was cracked within about a day, and he threatened "hidden mines" before backing down. LukeFZ released a free alternative on Nexus. [PC Gamer: cracked](https://pcgamer.com/a-dollar5-starfield-mod-to-enable-dlss-frame-generation-has-been-cracked-to-remove-modders-drm); [PC Gamer: mines](https://www.pcgamer.com/starfield-dlss3-mod-creator-threatens-patreon-pirates-with-hidden-mines-in-monologue-they-will-never-know-if-they-have-found-all-of-them); [Wccftech: backs down](https://wccftech.com/dlss-modder-puredark-says-he-wont-waste-time-putting-mines-against-pirates-in-his-mods-after-all/)

**Trust failure 3: breakage after patches (CP2077 2.5, October 2026)**
- Every RED4ext plugin crashed on 2.5 until rebuilt. Details are under Q2. [RED4ext issue #153](https://github.com/wopss/RED4ext/issues/153)

**Misinformation in post-patch "fix" guides**
- An XModHub 2.5 guide blames "outdated dinput8.dll hooks from CET" and recommends deleting RED4ext and CET. However, CET's manual install uses version.dll in bin/x64, per a CrossOver forum post describing the install layout. This is a low-quality source and should not be relied on. [XModHub low-FPS guide](https://www.xmodhub.com/info/guides/cyberpunk-2077-low-fps-after-update-2-5/); [CodeWeavers forum](https://www.codeweavers.com/compatibility/crossover/forum/cyberpunk-2077?msg=350895)

### Inferences
- The strongest trust pattern in this ecosystem is that the tool makes narrow claims and ships numbers that anyone can reproduce. CET's "fewer drops, not higher average" and Engine Fixes' "no FPS change at default" read as more credible than Ultra Plus's "+40%" headline, even though Ultra Plus is very popular. sandevistan's harness can publish both the mean and 1% lows with run-to-run variance. That directly answers the placebo failure mode that memory_pool_budgets.csv illustrates.
- Hardware-tier presets work when they are anchored to a stated baseline: r/OptimizedGaming measures against Ultra with no upscaling, and Ultra Plus ships VRAM INIs per GPU. Tier lists that rest on a few rigs (the GPU-to-60fps list) attract skepticism. Per-tier claims should cite the specific GPU/CPU used and the number of runs.
- Sustainable maintenance in comparable projects comes from multiple maintainers and open review: the Starfield Community Patch caretaker model, psiberx's suite and the CET team. A single-author repo should document how others can verify and update a toggle after a patch.
- Free plus optional donation is the only monetization model that avoids backlash and policy violations (see Q5).

### Gaps
- No independent benchmark of Ultra Plus's "+40% path tracing" claim was found. The figure comes from the author, as reported by the press.
- VRAM RipperDoc - Performance Optimizer (Nexus 36878), a 2.5-era perf mod, could not be fetched (403). Its claims and reception are unknown.
- No primary, citable post-mortem of an abandoned CP2077 perf mod was found. The abandonment pattern is inferred from the general patch-breakage evidence.
- DXVK's trust drivers (Valve/Proton integration, per-app profiles in source) were not fetched in detail. Only repo stats were collected.

## Q2. CP2077 ecosystem practices: distribution, managers, version pinning, dependency breakage, consoles, layout

### Takeaway
CP2077 users install mainly through Nexus with Vortex (the officially recommended manager; MO2 works but the wiki does not support it). Mods are expected to use the standard game-root folder layout and to declare required frameworks. After every patch, the framework stack (CET, RED4ext, redscript, TweakXL, ArchiveXL, Codeware) must update first. For 2.5 this took about 3 days for the core stack, and dependent plugins took longer. Patch 2.5 also introduced official mod.io mods on PS5/Xbox, but PC-only frameworks such as CET and RED4ext do not run there.

### Cited Findings
**Mod managers and packaging**
- The REDmodding wiki recommends Vortex for most users and MO2 only for users who already know it. Manual install is recommended only for advanced users. [REDmodding wiki: Users modding CP2077](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-users/users-modding-cyberpunk-2077)
- The wiki's Vortex guide says MO2 can be used "without our support, sorry, choom". It also advises:
  - use the "Mod manager download" button;
  - read the Requirements tab;
  - keep the six core mods up to date;
  - do not mix manual and managed installs;
  - treat collections as a reference list because they can pin old framework versions.

  Mods without a predefined folder structure trigger an "unexpected file layout" warning. [REDmodding wiki: Vortex](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-users/users-modding-cyberpunk-2077/getting-started/vortex-mod-manager)
- MO2 has a basic-games plugin wiki page for CP2077 covering REDmod deployment and load order. [MO2 basic_games wiki](https://github.com/ModOrganizer2/modorganizer-basic_games/wiki/Game:-Cyberpunk-2077)
- Nexus announced a Nexus Mods App preview for CP2077 (page not fetchable, 403). [Nexus news 15279](https://www.nexusmods.com/bugsnax/news/15279)

**Standard folder layout (REDmodding wiki)**
- `archive/pc/mod`: .archive and .xl files
- `mods/<name>/info.json`: REDmod
- `r6/scripts`: redscript .reds
- `r6/tweaks`: TweakXL .tweak/.yaml
- `bin/x64/plugins/cyber_engine_tweaks/...`: CET Lua mods
- `archive/pc/patch` is the pre-1.3 legacy location.
- Source: [REDmodding wiki](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-users/users-modding-cyberpunk-2077)

**REDmod**
- The wiki says users are generally told to avoid REDmod where possible. REDmods load after everything else, require REDmod to be installed and enabled, and are precompiled, which avoids a startup delay. Vortex extension 0.12.0 silently enabled auto-convert to REDmod and broke mods; 0.12.1 fixed it. When unsure, install the legacy format. [REDmodding wiki](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-users/users-modding-cyberpunk-2077)

**Patch-day behavior**
- The wiki says core mods break with each CDPR update. Users can disable auto-update, should check the RED Modding Discord for framework status, and support assumes the latest game plus the latest core mods. [REDmodding wiki](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-users/users-modding-cyberpunk-2077)

**The 2.5 breakage in detail (primary source: RED4ext issue #153)**
- Issue opened 2026-10-22, closed 2026-10-24. Any RED4ext plugin caused a crash (0xC0000005) right after the loader; the game started without plugins.
- Game exe for 2.5: 3.0.88.46235. The address count went from 921,876 to 1,032,136.
- A commenter traced the crash to an SDK ABI change: the callback buffer in `FixedSizeFunction` grew from 32 to 64 bytes, and `IRTTISystem` virtuals and struct offsets also changed.
- Plugins have no ABI marker and the SDK version was not bumped, so the loader cannot detect stale plugins. A commenter proposed that RED4ext refuse outdated plugins with a clear log message.
- RED4ext 1.31.0 (2026-10-24) fixed the loader side. Each plugin then had to rebuild, and updates cascade through dependencies: Audioware needed RED4ext.SDK, redscript, red4ext-rs, Codeware and TweakXL first.
- Source: [GitHub issue #153](https://github.com/wopss/RED4ext/issues/153)

**2.5 framework timeline (secondary aggregator; partly corroborated by #153)**

| Date | Release |
|---|---|
| 2026-10-22 | Game patch 2.5; CET 1.38.0 and redscript 0.5.32 |
| 2026-10-24 | RED4ext 1.31.0; unofficial fix builds retired |
| 2026-10-25 | ArchiveXL 1.28.0, TweakXL 1.12.0, Codeware 1.21.0 |

Source: [Vaagame 2.5 compatibility guide](https://vaagame.com/en-US/guides/cyberpunk-2077-update-2-5-mod-compatibility)

- The same guide's compatibility checklist for users: compare the newest file date on the Files tab against the patch date, check the game-version field (a "2.31" listing does not count as 2.5), check the changelog and Posts tab for confirmation, compare required framework versions, and add one mod at a time on a backup save. [Vaagame](https://vaagame.com/en-US/guides/cyberpunk-2077-update-2-5-mod-compatibility)
- A redscript compile failure from one incompatible script mod disables all script mods. The fix is to remove the mods named in the error from r6/scripts. [Vaagame](https://vaagame.com/en-US/guides/cyberpunk-2077-update-2-5-mod-compatibility)

**Consoles and mod.io (new in 2.5)**
- Update 2.5 (2026-10-22) added in-game mod browsing through mod.io on PC, Mac, PS5/PS5 Pro and Xbox Series X|S. CDPR calls it a "first step toward cross-platform modding". Switch 2 is coming later. [Gamereactor](https://www.gamereactor.eu/cyberpunk-2077-update-2-5-console-mods-dual-wielding/); [heise](https://www.heise.de/en/news/Cyberpunk-2077-Update-2-5-brings-mods-to-PlayStation-5-and-Xbox-11496543.html)
- Console players get a curated mod.io library, not the Nexus catalog, and no file access is needed. [Gaming Route](https://gamingroute.com/cyberpunk-2077-console-mods-ps5-xbox/); [G2A News](https://www.g2a.com/news/features/guide/cyberpunk-2077-console-mods-guide/)
- Per a search extract (the page itself returned 403): mods that depend on CET or RED4ext do not run on console, and modded saves cannot earn trophies or achievements. [VGTimes](https://vgtimes.com/guides/172309-how-to-install-cyberpunk-2077-mods-on-ps5-xbox-and-pc-with-modio.html)

### Inferences
- Primary distribution should be GitHub Releases (source, CI, issue tracker) mirrored to Nexus, where users and Vortex's one-click "Mod manager download" live.
- Release zips should be rooted at the game folder (`bin/`, `r6/`, `archive/`, `red4ext/`) so Vortex and MO2 install them without layout warnings.
- Avoid REDmod packaging unless needed.
- Declare the exact framework minimum versions on Nexus's Requirements tab.
- Show "tested on game exe 3.0.88.46235 / CET 1.38.0 / RED4ext 1.31.0" in the README, the Nexus description and the CET panel itself. The harness can capture these automatically, since the exe version is readable.
- A runtime self-check is a direct, community-valued response to the #153 failure mode. At startup, the CET panel would compare the game build and framework versions against a supported matrix and disable risky engine toggles with a clear message instead of crashing.
- A "patch-day" process is a differentiator: re-run the benchmark suite on the new build, then publish which toggles still work and still help.
- Console reach through mod.io is likely limited to non-CET content (archives/tweaks), if mod.io permits those at all. The CET panel and engine toggles are PC-only by construction.

### Gaps
- mod.io's accepted mod types for CP2077 consoles (archive-only? REDmod? TweakXL?) and its curation and approval process were not found in a primary source.
- Nexus Mods App CP2077 features (dependency diagnostics, health checks) could not be verified (403).
- No primary CDPR statement on Steam/GOG version rollback for 2.5 was found. GOG Galaxy allows rollback in general, but this was not re-verified here.

## Q3. Crowd-sourced performance data and benchmark databases: how others collect reproducible results and present them

### Takeaway
The best CP2077-specific prior art is ComputerBase's community benchmarks, run for patches 1.2 and 1.5. They used the built-in benchmark, fixed preset matrices, a structured form, required hardware fields, plausibility review, summary.json as proof of settings, and patch-version segregation. ProtonDB adds dated per-user snapshots, a "latest report counts" rule, required system info and ODbL-licensed public exports. CapFrameX and OpenBenchmarking show upload-by-ID and automated summary.json ingestion. 3DMark shows automated validity flags.

### Cited Findings
**ComputerBase community benchmark (CP2077 patch 1.5, Feb 2022)**
- Setup: the built-in benchmark, three fixed configs (Low/no RT; High/no RT; RT Medium with DLSS Quality or FSR UQ) at four resolutions, with VSync and dynamic resolution off.
- Submission: a form took only the average FPS, to reduce input errors, and auto-generated a parseable forum post.
- Required fields: GPU, CPU and RAM, with "OC" flagged and the power limit given for laptop GPUs.
- Validation: screenshots were recommended, the timestamped Summary.JSON was suggested as definitive evidence of settings, and editors checked plausibility before publishing.
- Patch handling: results from an unannounced mid-test patch were marked separately.
- Volume: nearly 100 systems by 2022-02-17.
- Caveat they reported: the built-in benchmark ran 20–30% higher FPS than their own savegame scene, with similar AMD:NVIDIA ratios.
- Source: [ComputerBase 2022](https://www.computerbase.de/2022-02/cyberpunk-2077-community-benchmarks-2022/); [ComputerBase 2020 (1.2)](https://www.computerbase.de/2020-12/cyberpunk-2077-community-benchmarks/)

**OpenBenchmarking / Phoronix Test Suite**
- The pts/cyberpunk2077 test profile reads the game's summary.json from the benchmarkResults folder under Documents. Public result uploads are opt-in, so the data is self-selected. A 4K Ultra chart spans about 7–138 FPS. Source: search extract; the page returned 403. [OpenBenchmarking pts/cyberpunk2077](https://openbenchmarking.org/test/pts/cyberpunk2077&eval=853235c2717f588580f27cdc70e12ec4d8bfc90b)

**CapFrameX**
- From v1.5.0, a "Cloud" page uploads records and returns a shareable ID link, downloads shared records by ID, and lets users log in to list all uploaded sessions. Sharing new game-name and ignore-list entries is opt-in. [newreleases.io mirror of CapFrameX v1.5.0 notes](https://newreleases.io/project/github/CXWorld/CapFrameX/release/v1.5.0)
- capframex.com hosts public session collections, including PCGH and ComputerBase CP2077 community benchmarks. [CapFrameX session collection](https://www.capframex.com/sessioncollections/8ab6490a-fb3d-488c-a836-acc03bd69551); [another collection](https://capframex.com/api/SessionCollections/15ba780e-233d-433d-9d8f-45b848955256)
- Repo snapshot: 1,405 stars; license shown as NOASSERTION (custom); last push 2026-11-22. [GitHub: CXWorld/CapFrameX](https://github.com/CXWorld/CapFrameX)

**PresentMon**
- Intel's frame-timing capture tool is open source: MIT, 2,705 stars, last push 2026-11-23. [GitHub: GameTechDev/PresentMon](https://github.com/GameTechDev/PresentMon)

**ProtonDB**
- Reports are dated snapshots, and multiple reports per game are encouraged. Only a user's most recent report counts toward the rating, and only if their system info meets Proton's minimum. Contributors must log in with Steam and have valid system info. Reports are public and included in data exports under the Open Database License. [ProtonDB contribute](https://protondb.com/contribute)
- Report filters by CPU, GPU and distro exist, and older reports from the same contributor are faded. [ProtonDB news: report filters](https://www.protondb.com/news/report-filters)
- Steam's own feedback is private to Valve. ProtonDB positions public reports as complementary. [ProtonDB news](https://protondb.com/news/community-reports-and-steam-feedback)

**OptiScaler wiki: community compatibility records**
- Per-game wiki pages record the last-tested OptiScaler version, the GPUs tested, upscaler inputs and known issues. Example: Palworld, last tested on 0.9.4 with an RX 7900 XTX and RX 9070 XT. A separate community-sourced FSR4 compatibility list exists. [OptiScaler wiki: Palworld](https://github.com/optiscaler/OptiScaler/wiki/Palworld); [Known Issues](https://github.com/optiscaler/OptiScaler/wiki/Known-Issues); [PC Gamer on the FSR4 list](https://www.pcgamer.com/hardware/graphics-cards/new-modder-tool-makes-it-easier-than-ever-to-swap-amds-fsr-4-scaling-for-nvidias-dlss-or-intels-xess-and-vice-versa)

**3DMark validation**
- Results are auto-flagged invalid for:
  - driver application profiles (some AMD Adrenalin versions);
  - frame-rate caps or driver-forced AA/LOD;
  - "anomalous graphics performance";
  - incomplete SystemInfo data.

  Hidden results are excluded from leaderboards. Hall of Fame eligibility requires current 3DMark and SystemInfo versions. Sources: UL support article plus forum reports. [UL support: tessellation-modified result invalid](https://support.benchmarks.ul.com/support/solutions/articles/44001877288-benchmark-tessellation-load-modified-result-invalid); [Steam 3DMark discussions](https://steamcommunity.com/app/223850/discussions/0/4628107854300138317); [UL SystemInfo](https://benchmarks.ul.com/en/systeminfo)

**Informal threads**
- TechPowerUp's "Post your Cyberpunk benchmark" thread collects unstructured screenshots, the low-quality end of the spectrum. [TechPowerUp forum](https://techpowerup.com/forums/goto/post?id=5168354)

### Inferences
- sandevistan's harness already produces ComputerBase's "definitive evidence" (summary.json) plus richer data (frames.csv, GPU power, clocks, VRAM). A "submit results" flow could do the following:
  - auto-package summary.json plus frames.csv plus a manifest (game exe version, driver version, sandevistan commit, framework versions, toggles on and off, GPU/CPU/RAM model strings);
  - compute a hash;
  - have the user attach the bundle to a GitHub issue or PR using a template, so humans or CI can check plausibility.

  This mirrors ComputerBase's form-to-post pipeline and ProtonDB's dated snapshots.
- Rules adapted from others:
  - Segregate results by game patch (ComputerBase) and by mod version.
  - Count only each contributor's latest run per configuration (ProtonDB).
  - Auto-flag runs with frame caps or VSync on, dynamic resolution on, or missing metadata (3DMark-style validity).
  - Publish the dataset under ODbL or CC-BY so others can reuse it (ProtonDB).
- The built-in benchmark is reproducible but runs about 20–30% faster than gameplay (ComputerBase). It is a good A/B instrument for relative deltas, but results should be presented as "Δ% vs baseline on the same rig" rather than absolute FPS. A gameplay-scene suite, such as driving or a crowded market, may be needed for CPU-bound and streaming toggles.
- Presentation per hardware tier: chart relative uplift (median Δ%, with spread) grouped by GPU class, VRAM bucket and CPU class, and show N per cell. Absolute FPS leaderboards invite the plausibility problems that 3DMark has to police.
- Privacy (inference, no CP2077-specific source): strip Windows usernames from file paths, machine names, serial numbers and GPU UUIDs from the manifest. Keep submission opt-in and public-by-design, as ProtonDB does, rather than silent telemetry.

### Gaps
- No existing community database built specifically around CP2077's built-in benchmark output (summary.json/frames.csv) was found beyond the ComputerBase one-off drives and OpenBenchmarking.
- ProtonDB's own privacy policy and the exact fields its system-info paste collects were not retrieved; the contribute page fetch returned empty.
- Whether CP2077's summary.json contains any personally identifying fields was not verified.
- CapFrameX's current (2026) cloud terms and privacy practices were not verified; the notes are from the v1.5.0 era.

## Q4. Mod-overhead profiling: tools and practices that attribute frame or tick cost to individual mods

### Takeaway
Mature per-mod cost attribution exists in other moddable games: Factorio's show-time-usage per-mod "Script update" rows, Minecraft's spark sampling profiler, Skyrim's Papyrus profiler (call counts, not time), a STALKER Anomaly Lua JIT profiler and a Farming Simulator 25 perf profiler. Searches found no per-mod frame-time profiler for CP2077 (CET Lua callbacks, redscript or RED4ext plugins), and no published measurements of CET or redscript overhead. That is a clear open niche for sandevistan.

### Cited Findings
**Factorio**
- The built-in show-time-usage lists "Script update" with one sub-line per mod ("mod-XXX"), so each mod's per-tick cost is visible.
- The wiki's conversion: 60 UPS is a 16.667 ms tick budget, so 1 ms is about 3.5 UPS. Above 1 ms is worth investigating; above 5 ms is very significant.
- For per-entity detail, the wiki points to show-entity-time-usage.
- Source: [Factorio wiki: Diagnosing performance issues](https://wiki.factorio.com/Tutorial:Diagnosing_performance_issues)
- Caveats from the forums: the figures are per-tick averages and minimums and do not simply add up across threads, and there is no standard way to export or log them on headless servers. [Factorio forum](https://forums.factorio.com/viewtopic.php?p=366126); [Factorio forum: which mod causes problems](https://forums.factorio.com/viewtopic.php?p=461308)

**Minecraft spark**
- A sampling CPU profiler that builds a call graph and is "lightweight – can be ran in production with minimal impact". It uses an async-profiler engine on Linux/macOS or a Java ThreadMXBean engine. It also reports tick-duration stats with threshold-triggered single-tick reports, heap summaries and dumps, and GC monitoring. [spark README](https://raw.githubusercontent.com/lucko/spark/master/README.md)
- License GPL-3.0, 1,349 stars. [GitHub: lucko/spark](https://github.com/lucko/spark)
- spark's documentation contrasts itself with Paper "Timings", which can show that a listener in plugin X is expensive but not which part of it is slow. [Modrinth: spark](https://modrinth.com/mod/spark)

**Skyrim Papyrus profiler**
- Enabled with `bEnableProfiling=1` under [Papyrus] in Skyrim.ini, and its output can be converted to flame graphs. It records call frequency, not CPU time. A user notes it cannot definitively identify a freeze's cause, and it worked on 1.5.97 but not later versions. Source: search extract of Nexus pages. [Nexus SSE mod 77779](https://www.nexusmods.com/skyrimspecialedition/mods/77779?); [Nexus forum: SSE and Papyrus](https://forums.nexusmods.com/topic/5007685-sse-and-papyrus)

**Other Lua-modded games**
- A STALKER Anomaly add-on samples the Lua stack and attributes cost to mods. [ModDB: JIT profiler](https://moddb.com/mods/stalker-anomaly/addons/jitprofiler)
- A Farming Simulator 25 "Perf Profiler" times the main Lua thread and writes a ranking to log.txt every 20 s. Its author notes measurement costs about 0.5 ms per frame. Source: search extract. [KingMods: FS25 Perf Profiler](https://www.kingmods.net/en/fs25/mods/83383/perf-profiler)

**Tooling**
- GPU frame profilers such as NVIDIA Nsight Graphics can profile shipped PC games at the frame and pass level, but they do not attribute cost to mods. [Wccftech how-to](https://wccftech.com/how-to/how-to-profile-modern-pc-games-with-nvidia-nsight-graphics/amp/)

**CP2077 specifically**
- Searches surfaced only an old CET FPS-monitor mod (current and average FPS, listed for game 1.5 and CET 1.19). No per-mod frame-time attribution and no Tracy integration were found. Listing details are unverified (403). [Nexus CP2077 mod 3702](https://www.nexusmods.com/cyberpunk2077/mods/3702)
- No source measured CET's or redscript's per-frame cost, or compared FPS with and without them. [Search-result summary: no frametime profiling found; see CET listing](https://www.cyberpunk2077mod.com/cyber-engine-tweaks/)

### Inferences
- sandevistan could ship a CP2077 counterpart to Factorio's "Script update per mod" in two complementary forms:
  - **Black-box A/B.** The existing harness benchmarks with each mod (or toggle) disabled in turn, then reports the Δ frame-time p50 and p99 and the Δ 1% low per mod, with N runs and confidence intervals. This needs no engine hooks and works for any mod type.
  - **White-box in-process timing.** A CET-side wrapper times each registered `onUpdate` and `onDraw` callback per mod using high-resolution clocks. A RED4ext-side variant could time hooked functions or redscript callbacks. Results would show in the HUD as a per-mod ms table.
- In both forms the tool should measure and disclose its own observer overhead. The FS25 profiler reports about 0.5 ms per frame, a meaningful share of a 6.9 ms (144 Hz) budget.
- Following spark, prefer sampling plus thresholded "slow frame" reports (spikes over N ms), with stack or mod attribution, over always-on instrumentation. Allow export or sharing of a report file, which Factorio users explicitly asked for.
- Frame-time spikes matter more than average cost for script mods. The Factorio forum anecdote of a mod spiking every 60 s mirrors CP2077 stutter complaints, so reports should include p99 and p99.9 frame time and spike counts, not only means.

### Gaps
- Searches found no existing CP2077 profiler or published overhead numbers for CET, redscript, TweakXL, ArchiveXL or Codeware. The negative finding is strong but not exhaustive: private Discord tools may exist.
- How spark shares results (viewer links and upload service) and its privacy handling were not confirmed from the README.
- Whether CET exposes a stable API for enumerating or wrapping other mods' callbacks was not researched.

## Q5. Policy, legal and anti-cheat constraints

### Takeaway
CDPR allows free mods with "reasonable donations". It bans paywalls, requires an "unofficial fan work" disclaimer and takes a broad license to fan content. It enforced the no-paywall rule against a paid CP2077 VR mod in January 2026. Nexus additionally bans early or beta access for donations, "lite" versions and links to paid mods. NVIDIA's RTX/DLSS SDK license forbids standalone redistribution and forbids subjecting the SDK to open-source licenses, so an MIT or GPL repo should not commit DLSS DLLs. The CP2077 framework ecosystem is mostly MIT (CET is GPL-3.0). CET and RED4ext load per game, as proxy DLLs in the game folder, which makes them structurally different from globally injecting tools such as Special K or driver-level injection that anti-cheat has flagged. No evidence was found of Vanguard or other anti-cheat issues caused by having CET or RED4ext installed.

### Cited Findings
**CDPR Fan Content Guideline**
- Mods are welcome but must not breach the EULA ("no cheating"). Standalone mods or use in other games need prior approval via legal@cdprojektred.com.
- Required disclaimer: "This is an unofficial fan work and is not approved/endorsed by CD PROJEKT RED" (or similar), in an obvious location, and nothing may imply endorsement.
- Monetization: "reasonable donations" are OK, but "you're not allowed to make people pay for it" and content cannot be "behind any sort of paywall".
- Ownership: creators own their original content but grant CDPR a "non-exclusive, permanent, irrevocable, worldwide, sub-licensable, royalty-free licence". The EULAs and User Agreement prevail on conflict.
- Source: [CDPR Fan Content Guideline](https://cdprojektred.com/fan-content/)
- The REDmod EULA states mods cannot be sold. Source: search summary of the PDF. [REDmod EULA (EN)](https://cdn-l-cyberpunk.cdprojektred.com/redmod_eula_en.pdf)
- January 2026: CDPR issued a DMCA takedown against a paid CP2077 VR mod, citing the guideline's ban on monetization without permission. Reporting says CDPR would accept a free release with optional donations, and the mod's creator disputed that his work counted as "fan content". Source: news reports; Hitmarker returned 403, so details come from search summaries. [GamingBible](https://www.gamingbible.com/news/platform/pc/cd-projekt-dmca-cyberpunk-2077-vr-mod-257553-20260120); [Hitmarker](https://hitmarker.net/news/cd-projekt-red-issues-dmca-takedown-against-paid-cyberpunk-2077-vr-mod-1624038); [Windows Central](https://www.windowscentral.com/gaming/pc-gaming/cyberpunk-vr-mod-disappeared-cd-projekt-red-issues-a-takedown); [Plagiarism Today analysis](https://www.plagiarismtoday.com/2026/01/21/the-fight-over-paid-video-game-mods/)

**Nexus Mods rules (Donation Options & Guidelines, last updated 2024-10-31)**
- "Do not offer early/beta access to files/services in exchange for donations."
- "Do not offer donations in exchange for files, updates, or assistance."
- Links to mods requiring payment outside a Publisher-Endorsed Paid Mod program are "strictly prohibited".
- Free mods that are "an inferior version of the mod" are not allowed.
- Links to Patreon, Ko-Fi or Boosty as donation options are allowed.
- Source: [Nexus help: Donation Options & Guidelines](https://help.nexusmods.com/article/77-donation-options-guidelines)
- Nexus paid-mods policy: mods that require a paid mod are not permitted on the site, and patches for paid mods must live on the paid platform. Nexus framed the policy as conditional on not harming the free ecosystem. [PC Gamer](https://www.pcgamer.com/gaming-industry/worlds-biggest-modding-site-announces-new-paid-mods-policies-with-caveats-as-long-as-it-isnt-to-the-detriment-of-the-free-modding-ecosystem); [Nexus forum thread](https://forums.nexusmods.com/topic/13501488-publisher-approved-paid-modding-policy/page/27)
- Donation Points are opt-in and discretionary. Nexus funds a monthly pool, distributed by unique downloads per month. DP are not currency, Nexus can change or end the program, and PayPal cash-out is available. [Nexus: DP rules](https://help.nexusmods.com/article/68-donation-points-system-terms-of-service)

**DLSS, FSR and XeSS binaries**
- NVIDIA RTX SDKs license (DLSS/NGX/NRD, v. 2024-03-14):
  - Distribution is allowed only "as incorporated in object code format into a software application" with "material additional functionality".
  - 4(b): "you may not distribute or sublicense the SDK as a stand-alone product".
  - 4(e): you may not use the SDK "in any manner that would cause it to become subject to an open source software license".
  - 4(c): no implied NVIDIA endorsement.
  - The supplement requires NVIDIA marks or attribution in credits for DLSS integrations.
  - Source: [GitHub: NVIDIA/DLSS LICENSE.txt](https://github.com/NVIDIA/DLSS/blob/main/LICENSE.txt)
- Nexus designates a single site-wide page as the only distribution point for NVIDIA DLSS files, stated as a measure against Donation Points abuse; the files are NVIDIA-signed. Source: search extract. [Nexus site mod 866](https://nexusmods.com/site/mods/866)
- A Nexus forum thread alleges upscaler mods were removed over Streamline license terms. The poster says NVIDIA later told them sharing DLLs in mods was fine. This is an unverified user account. [Nexus forum](https://forums.nexusmods.com/topic/13456319-serious-violation-of-nvidia-streamline-licenses-in-upscalers-mods)
- OptiScaler remains listed on Nexus (site mod 986) and on GitHub under GPL-3.0. [Nexus OptiScaler](https://www.nexusmods.com/site/mods/986); [GitHub](https://github.com/optiscaler/OptiScaler)

**Licensing landscape for a CP2077 perf repo (GitHub API, 2026-11-25)**
- MIT: RED4ext, redscript, TweakXL, ArchiveXL, Codeware. [RED4ext](https://github.com/wopss/RED4ext); [redscript](https://github.com/jac3km4/redscript); [TweakXL](https://github.com/psiberx/cp2077-tweak-xl)
- GPL-3.0: CET, OptiScaler, Special K, spark. [CET](https://github.com/maximegmd/CyberEngineTweaks); [OptiScaler](https://github.com/optiscaler/OptiScaler); [Special K](https://github.com/SpecialKO/SpecialK); [spark](https://github.com/lucko/spark)
- Zlib: DXVK. LGPL-2.1: vkd3d-proton. MIT: the Starfield Community Patch and PresentMon. [DXVK](https://github.com/doitsujin/dxvk); [vkd3d-proton](https://github.com/HansKristian-Work/vkd3d-proton); [SFCP](https://www.nexusmods.com/rust/news/14877); [PresentMon](https://github.com/GameTechDev/PresentMon)

**Anti-cheat and security**
- Special K's wiki advises closing it before multiplayer games with anti-cheat, and warns that even idle global injection may be flagged. A developer explained that global injection loads the DLL into every windowed process before the blacklist is consulted, which is why BattlEye blocked it in Tarkov. [Special K wiki: Global](https://wiki.special-k.info/SpecialK/Global); [Special K discourse](https://discourse.special-k.info/t/question-about-how-to-use-the-whitelist-blacklist/169)
- A Warframe user claims a ban from Special K's injector (anecdotal, unverified). [Steam discussion](https://steamcommunity.com/app/230410/discussions/0/2727382174630723556)
- Enabling AMD Anti-Lag+ (driver-level DLL hooking) led to Counter-Strike 2 VAC bans. Source: TechPowerUp thread title and discussion. [TechPowerUp](https://techpowerup.com/forums/threads/enabling-amd-anti-lag-in-counter-strike-2-will-get-you-banned.314684/page-3)
- Valve's guidance says bans should target players gaining an unfair competitive advantage. [Steamworks anti-cheat docs](https://partner.steamgames.com/doc/features/anticheat)
- CET installs as `version.dll` in the game's `bin/x64`, with RED4ext alongside, so these load only into the CP2077 process. [CodeWeavers forum](https://www.codeweavers.com/compatibility/crossover/forum/cyberpunk-2077?msg=350895)
- Elden Ring illustrates how a single-player game with anti-cheat handles mods: community tools toggle EAC off and enable DLL mods offline. Guides say offline modding is generally not banned, but online play with modified files is risky. [Nexus Elden Ring mod 90](https://nexusmods.com/eldenring/mods/90); [Windows Central](https://windowscentral.com/how-disable-anti-cheat-elden-ring)
- Security precedent: a 2021 CP2077 vulnerability let crafted mod or save files execute code. Source: headline-level, not re-fetched. [Tom's Hardware](https://tomshardware.com/news/cyberpunk-vulnerability-gives-modders-remote-access-to-pc)

### Inferences
- **Licensing.** MIT matches the CP2077 framework norm (RED4ext, redscript and psiberx's suite) and maximizes reuse. GPL-3.0 is required only if sandevistan incorporates CET source, and simply writing CET Lua mods is not obviously a derivative work; that is a legal judgment, not settled here. Releasing collected benchmark data under ODbL or CC-BY separates data licensing from code licensing.
- **No DLSS DLLs in the repo.** Committing nvngx_dlss or Streamline DLLs to an MIT or GPL repo appears to conflict with NVIDIA's 4(b) and 4(e). CP2077 already ships its own DLSS DLLs. Users who want newer versions can be pointed to Nexus's designated DLSS page or to NVIDIA's channels. FSR and XeSS terms were not checked here.
- **Monetization.** Free on GitHub and Nexus, with an optional Patreon or Ko-fi for "thanks" only. No early-access builds, including no Patreon-only beta channel. Put the CDPR disclaimer in the README, the Nexus description and the CET panel's about box.
- **Anti-cheat messaging.** Users can be told, accurately, that CET and RED4ext are per-game proxy DLLs that do not inject into other processes. If the HUD or harness uses PresentMon/ETW-style capture rather than injected overlays, state that explicitly.
- **Security.** Publishing source, reproducible builds or checksums, and signed GitHub releases addresses the code-execution risk that the 2021 vulnerability highlighted.

### Gaps
- No source was found confirming or denying that Riot Vanguard (or other kernel anti-cheat) flags or blocks systems because CET or RED4ext files are present in CP2077's folder. This is unknown, not "safe".
- The current text of the Nexus Mods Terms of Service on redistributing third-party DLLs was not retrieved. The DLSS-page and forum evidence is indirect.
- AMD FidelityFX (FSR) and Intel XeSS redistribution licenses were not checked.
- The exact REDmod EULA clauses were not read directly; the "cannot be sold" claim comes from a search summary of the PDF.
- The Tom's Hardware 2021 vulnerability details (affected files, fix version) were not re-verified beyond the headline.
