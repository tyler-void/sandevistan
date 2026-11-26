# REDengine 4 (Cyberpunk 2077 2.x) texture/mesh streaming and VRAM budgeting

Context: RTX 3060 Laptop 6 GB at 3440x1440 with DLSS Quality. Observed 5.75 / 6 GB used in a city street, with hitches up to ~311 ms. Researched 2026-11-26.

Sources marked **[local]** were checked directly on this machine's 2.5 install (exe 3.0.88.46235): `data/gameoptions-2.5.txt` (the CET GameOptions dump in this repo) and `<game>\r6\config\settings\platform\pc\options.json`.

Note on excluded sources: GitHub code search for these option names also hits repos holding what look like engine source files. They look like leaked CDPR engine source. I did not open them, cite them, or use them, and recommend the project does the same (legal and licensing risk). The search snippets showed only the declaration lines of two config vars.

## Q1. How are texture/mesh streaming budgets sized, and what do the named engine options do?

### Takeaway
Nothing public shows a tunable texture-streaming pool or budget variable in 2.x. The best evidence is a static scan of all 1,519 config-var registrations in the 2.3.1 macOS binary. It found no texture-streaming, pool, budget, residency or anisotropy variables, and found that `Rendering/FakeGPUVRAM` / `FakeOverrideGPUVRAM` have no readers. The `Streaming/*` and `ResourceLoaderThrottler/*` options govern world-node (sector/entity) streaming and loader threads, not texture memory. Whether the engine sizes anything from the DXGI budget is not documented publicly.

### Cited findings
- **[local]** 2.5 defaults from the GameOptions dump:
  - `Rendering/FakeGPUVRAM = 9.0`, `Rendering/FakeOverrideGPUVRAM = false`
  - `ResourceBank/GameResourceCacheExpirySeconds = 20`, `GameResourceCacheFastEvictExpirySeconds = 1`, `GameResourceCacheMaxChecksPerFrame = 9999`
  - `ResourceLoaderThrottler/DedicatedDecompressionMemoryBytes = 1048576` (1 MiB), `StreamMaxLoadingThreads = 2`, `FloodMinNonLoadingThreads = 2`, `TrickleMaxLoadingThreads = 1`, `StreamingOcclusionMaxLoadingThreads = 2`, `UnlimitedMaxLoadingThreads = 0`
  - `Streaming/TimeLimitStreamedPerFrame = 6.0`, `TimeLimitStreamedPerFrameWhileLoading = 8.0`, `TimeLimitAttachingPerFrame = 0.5`, `TimeLimitSectorLoadPerFrame = 2.0`, `TimeLimitSectorUnloadPerFrame = 1.0`
  - `Streaming/MaxNodesPerFrame = 300`, `MaxNodesPerFrameWHileLoading = 999999` (sic)
  - `RayTracing/BlasCache/Budget = 1468006400` (1.367 GiB, i.e. 1400 MiB)
  - `World/Streaming/PersistencyCache/PoolBudgetKB = 4096`
  - `Editor/MipBias/EnableCustomMipBias = false`, `ForceCustomMipBias = 1.0`
  - Source: `data/gameoptions-2.5.txt` lines 482–483, 936, 1139–1140, 1273–1281, 1388–1422, 1526.
- A static reverse-engineering write-up of the **2.3.1 macOS arm64** binary, dated 2026-10-10, says:
  - "No texture-streaming, pool, budget, residency or anisotropy config variables exist (all 1519 registrations scanned)."
  - Other budgets it found: `RayTracing/BlasCache/Budget` 900 MiB on that Mac build, and `World/Streaming/PersistencyCache/PoolBudgetKB` 4096 (world state).
  - "`Rendering/FakeGPUVRAM` and friends (no readers)."
  - "No streaming code reads the render resolution."
  - Source: [jackmaxwil/cp2077-metalfx-denoiser docs/DRS_RECON.md §6.2](https://github.com/jackmaxwil/cp2077-metalfx-denoiser/blob/main/docs/DRS_RECON.md). This is static analysis of a different platform build. The author marks runtime-unverified items "(verify)".
- A second third-party note lists `FakeGPUVRAM` and `FakeOverrideGPUVRAM` among "Debug/test knobs present in the binary", next to `ForceGpuHang`. It does not say they have no effect. — [JuniorD-Isael/CP2077-Driver_Bypass docs/findings-2026-10-22.md](https://github.com/JuniorD-Isael/CP2077-Driver_Bypass/blob/main/docs/findings-2026-10-22.md)
- A web search for `FakeGPUVRAM` / `FakeOverrideGPUVRAM` found no forum, Nexus or Reddit use of these options. — [WebSearch results, 2026-11-26; none relevant]
- **Ultra+** (sammilucia, the most widely used CET tweak mod) has a "VRAM" selector with tiers '4/6/8', '8', '10', '12', '16', '20/24', '32+'.
  - Its own UI text says: "This is not exact, there are a number of assumptions we make about your PC based on your VRAM… If you run out of VRAM (due to texture mods etc.) this setting won't help. If you have less than 12GB VRAM try lowering Texture Quality to 'Medium'." — [Ultra+ render.lua](https://github.com/sammilucia/cyberpunk-ultra-plus/blob/main/bin/x64/plugins/cyber_engine_tweaks/mods/UltraPlus/render.lua)
  - The tier script sets no memory budget. It only sets:
    - `Streaming/MaxNodesPerFrame` (300 → 700)
    - `World/StreamingTeleportMagSq` (4096 → 8192)
    - `RayTracing/AccelerationStructureBuildNumMax` (64–128)
    - `RayTracing/DynamicInstance/UpdateProxyNumMax` (192–320)
    - `ResourceLoaderThrottler` thread counts (2/2/1 → 3/3/2 at the top tiers)
  - Source: [Ultra+ helpers/setvram.lua](https://github.com/sammilucia/cyberpunk-ultra-plus/blob/main/bin/x64/plugins/cyber_engine_tweaks/mods/UltraPlus/helpers/setvram.lua)
- Ultra+ `common.ini` settings:
  - Sets `Streaming/TimeLimitStreamedPerFrame = 3.0`, i.e. halves the vanilla 6.0.
  - Sets `TimeLimitSectorLoadPerFrame`/`UnloadPerFrame = 2.5`, `MaxNodesPerFrameWhileLoading = 100000`, `ObserverVelocityOffsetEnabled = true`.
  - Leaves `DedicatedDecompressionMemoryBytes=2097152` commented out with the note "(1048576) CTD". Raising it to 2 MiB crashed the game in their testing.
  - Source: [Ultra+ config/common.ini](https://github.com/sammilucia/cyberpunk-ultra-plus/blob/main/bin/x64/plugins/cyber_engine_tweaks/mods/UltraPlus/config/common.ini)
- Other community ini packs push the opposite way without measurements:
  - One sets `TimeLimitStreamedPerFrame = 8.0` and later `20.0`, and `DedicatedDecompressionMemoryBytes = 16777216`. Its comments claim "reduced pop-in" with no data. — [GreenManNK/Cyberpunk-2077-mod `- 000_OAI_Tweaks.ini`](https://github.com/GreenManNK/Cyberpunk-2077-mod)
  - A 1.x-era Nexus pack (mod 3627, "TweaksINI", 2021) set `GameResourceCacheExpirySeconds = 2000` and `TimeLimitStreamedPerFrame = 2100000000`. — [rfuzzo/cyberpunk-nexus-script-dump mods/3627](https://github.com/rfuzzo/cyberpunk-nexus-script-dump) **(1.x only)**
- The CP77 Advanced Settings CET mod (1.x era, Nexus 1502) exposes `GameResourceCacheExpirySeconds` (default 20) and `DedicatedDecompressionMemoryBytes` (default 1048576) as raw sliders, with no documented effect. — [Nats-ji/CP77-Advanced-Settings data/game_options.lua](https://github.com/Nats-ji/CP77-Advanced-Settings)

### Inferences
- `Streaming/TimeLimitStreamedPerFrame` is probably a per-frame main-thread time budget for attaching streamed world nodes. That reading rests on the name and its siblings `TimeLimitAttaching/SectorLoad/SectorUnloadPerFrame`, which the Editor/runtime pairs make plausible.
  - It is also plausibly in milliseconds: the default is 6.0, the WhileLoading value is 8.0, and Ultra+ lowers it to 3.0 to cut hitching.
  - If so, raising it trades frame-time spikes for faster pop-in, and lowering it does the reverse.
  - None of this is verified. A RED4ext reader trace or decompile is needed.
- `Streaming/MaxNodesPerFrame` caps the number of world nodes processed per frame. It is not a memory budget.
- `ResourceBank/GameResourceCacheExpirySeconds` probably controls how long unreferenced loaded resources stay in the CPU-side resource cache before eviction. A longer value means less reloading but more RAM, and possibly VRAM if GPU resources are held by cached objects. This is unproven.
- `DedicatedDecompressionMemoryBytes` looks like a fixed scratch buffer for the decompressor (Oodle/Kraken in REDengine 4, per general modding knowledge, unverified here). The Ultra+ CTD note suggests changing it is unsafe.
- `FakeGPUVRAM = 9.0` plus `FakeOverrideGPUVRAM` looks like a debug override of the detected VRAM size. On the Mac build it has no readers. On the Windows D3D12 build it is unverified. A Windows-binary xref check (Ghidra, or a RED4ext hook on the config-var getter) would settle it.
- For a 6 GB card, the likely VRAM levers are:
  - Texture Quality (mip drop, see Q3)
  - RT/PT (BLAS cache budget up to ~1.4 GB, plus RT targets)
  - Render-target memory (DLSS output at 3440x1440)
  - Frame Generation
  - There is no hidden "streaming pool" knob to shrink.

### Gaps
- No public source shows how the Windows D3D12 build sizes residency (for example from `IDXGIAdapter3::QueryVideoMemoryInfo` Budget vs DedicatedVideoMemory), or whether it reacts to budget-change notifications.
- No public measurement shows whether any `Streaming/*` or `ResourceBank/*` change alters VRAM use or hitch frequency in 2.x.
- I found no Windows-build reader analysis for `FakeGPUVRAM`.

## Q2. History of `engine/config/memory_pool_budgets.csv` and any 2.x successor

### Takeaway
The file was a development leftover holding `PoolCPU ; 1536MB ; 1536MB ; 1536MB` and `PoolGPU ; 3GB ; 3GB ; 3GB`. Editing it was a viral "VRAM/RAM fix" in December 2020. CDPR removed it in Hotfix 1.05, stating it had no effect on allocation. Independent testers saw no gain. It is absent from the 2.5 install, and no file-based successor is known. **(1.x only)**

### Cited findings
- Contents as found by players: `PoolCPU ; 1536MB ; 1536MB ; 1536MB` and `PoolGPU ; 3GB ; 3GB ; 3GB`. — [GOG forum "potential performance improvement" (Dec 15 2020)](https://gog.com/forum/cyberpunk_2077/potential_performance_improvement); [ComputerBase](https://www.computerbase.de/2020-12/cyberpunk-2077-ram-pool-optimizer/)
- Hotfix 1.05 note, verbatim as quoted on GOG: "Removed the memory_pool_budgets.csv file. which was not connected with the final version of the game and had no influence on it (it was a leftover file used during the development to estimate memory usage. It had no effect on how much memory was actually allocated). Perceived performance increase after editing the file may have been related to restarting the game." The thread is dated December 19, 2020. — [GOG forum, Hotfix 1.05 thread](https://gog.com/forum/cyberpunk_2077/hotfix_105)
- ComputerBase's editors "could not detect any performance gains" from editing it. The "RAM Pool Optimizer" mod by Darktear was built on this file. — [ComputerBase](https://www.computerbase.de/2020-12/cyberpunk-2077-ram-pool-optimizer/); [Guru3D](https://www.guru3d.com/news-story/new-mod-for-cyberpunk-2077-optimizes-ram-buffer-pools.html)
- PCGamesN, updated January 6, 2021, first reported that the edit helped some staff, then relayed CDPR's dismissal. — [PCGamesN](https://www.pcgamesn.com/cyberpunk-2077/config-file-fix); [eTeknix](https://eteknix.com/cdpr-cyberpunk-2077-pc-config-edit-did-nothing)
- **[local]** The 2.5 install's `engine\config\` contains only `base`, `galaxy`, `giweights.json` and `platform`. No `memory_pool_budgets*` file exists anywhere under `engine\config`.

### Inferences
- The "successor" in 2.x is simply the engine's internal allocator. Its only exposed budget-like config vars are the BLAS cache budget and the persistency-cache pool (Q1).
- Any 2.x mod claiming a "VRAM pool fix" via ini should be presumed placebo unless it shows before/after VRAM and frame-time data.

### Gaps
- There is no official CDPR statement on how 2.x budgets GPU memory.

## Q3. What does in-game Texture Quality (Low/Medium/High) change? Live or reload? Measured VRAM deltas

### Takeaway
Texture Quality is a static top-mip drop applied at texture load: Low drops 2 mips, Medium 1, High 0. It is not a pool size or a mip bias. It can only be changed from the main menu (pre-game), not in a loaded save. Dropping one mip cuts a texture's memory by about 75%. Published per-setting VRAM numbers for 2.x on 6 GB cards are scarce and come from low-quality sources.

### Cited findings
- "`TextureQuality` is a static top-mip drop: … drop 2/1/0 for Low/Medium/High…, applied at texture load." "At High, textures are full resolution regardless of DRS; only the sampler bias decides which mip a pixel reads." "Keep High; Medium/Low drop whole mips at load." (2.3.1 macOS static analysis) — [DRS_RECON.md §6.2 and P7](https://github.com/jackmaxwil/cp2077-metalfx-denoiser/blob/main/docs/DRS_RECON.md)
- Mip bias with upscaling, from the same analysis:
  - Formula: `log2(render/output) − 1`, clamped to [−3, 0] in 1/16 steps.
  - Results: DLSS/MetalFX Quality gives −1.5625 and Performance −2.0.
  - Every bias change rebuilds all samplers. `Editor/MipBias/EnableCustomMipBias` + `ForceCustomMipBias` override it.
  - The bias changes sampling only, not residency.
  - Source: [DRS_RECON.md §6.1](https://github.com/jackmaxwil/cp2077-metalfx-denoiser/blob/main/docs/DRS_RECON.md)
- **[local]** `options.json` entry `TextureQuality`: `"in_pre_game": true`, `"in_game": false`, `"update_policy": "require_confirmation"`, values start `"Low", …`, `default_index: 2` (High). It cannot be changed once a save is loaded.
- Ultra+ agrees: "lowering Texture Quality to 'Medium' in the main menu (accessible only before you load a game)". — [Ultra+ render.lua](https://github.com/sammilucia/cyberpunk-ultra-plus/blob/main/bin/x64/plugins/cyber_engine_tweaks/mods/UltraPlus/render.lua)
- VRAM per texture setting, low-reliability source:
  - 6 GB card: Low 4.1 GB, Medium 4.8 GB, High and Ultra "Out of VRAM".
  - 8 GB card: Low 4.2, Medium 4.9, High 5.3, Ultra 5.9 GB.
  - The patch, resolution and test method are not stated, and "Ultra" is not a 2.x texture option, so the table is likely 1.x-era or not first-hand.
  - Source: [ExpertBeacon](https://expertbeacon.com/how-much-vram-does-cyberpunk-2077-use/). **Treat as unreliable.**
- TechSpot's 2.0/Phantom Liberty optimization guide says even Medium shows "quite a large reduction in texture clarity relative to the high setting". It recommends High unless you run out of VRAM, such as on a 6 GB GPU. — [TechSpot 2.0/PL optimization guide](https://www.techspot.com/guides/2745-cyberpunk-20-phantom-optimization/) (body only partly retrieved via search snippets)
- Anecdotal 2.x reports:
  - 8 GB at 1440p "cannot use RT without decreasing texture quality to medium… or else the vram will reach 7.8gb". — [Steam discussion](https://steamcommunity.com/app/1091500/discussions/0/3875967769029474642)
  - 6 GB cards "might see occasional stutter or asset pop-in if you go too high, especially at 1440p+". — [finalboss.io](https://finalboss.io/cyberpunk-2077-phantom-liberty-ran-terribly-on-my)
- TechPowerUp's Phantom Liberty review has a VRAM page, but it returned HTTP 403 to fetch. — [TechPowerUp PL review](https://techpowerup.com/review/cyberpunk-2077-phantom-liberty-benchmark-test-performance-analysis)

### Inferences
- Medium means one mip down on every texture that honours the drop. That is roughly 1/4 the top-level memory for those textures, or about 25% of their full chain, because a full mip chain is 4/3 the top level.
- The real VRAM saving depends on what fraction of the 5.75 GB is textures versus render targets, BLAS, and geometry. It is likely several hundred MB to over 1 GB, but this is **not measured**. The user's own A/B (High vs Medium, same street) is the honest test.
- The user notices texture blur. Medium is a visible-quality trade and must be flagged as such.
- Mip bias under DLSS Quality (−1.5625) raises the mip level actually sampled. It does not raise residency, because residency at High is already the top mip.

### Gaps
- There is no trustworthy 2.x-era measured VRAM delta (Low/Medium/High) on 6 GB or 8 GB cards at a stated resolution.
- It is unknown whether the mip drop applies to all texture groups (UI, LUTs, and non-streamable textures are probably exempt). Not verified.

## Q4. Behaviour on oversubscription; VRAM creep/"leak" reports in 2.x and Phantom Liberty

### Takeaway
User reports since 2.0 describe VRAM use creeping upward with play time and with menu/map/inventory open-close cycles. Once it is near full, the reported symptoms are stutter and degraded frame rate, worst on 8 GB cards. There is no official CDPR acknowledgment or fix. Restarting the game is the standard workaround. How the engine itself responds to oversubscription (fallback mips vs WDDM demotion to shared memory) is not documented publicly.

### Cited findings
- Steam reports:
  - "after 2.0 (but got worse in 2.1)" the game seems to retain memory when opening and closing menus, the map and the inventory.
  - Another user says the leak began with 2.0 and the game starts lagging once VRAM is nearly full.
  - 8 GB cards are most affected.
  - Sources: [Steam discussion 1](https://steamcommunity.com/app/1091500/discussions/7/4036977429236912389) (summary via search; full thread body was not retrievable); [Steam discussion 2](https://steamcommunity.com/app/1091500/discussions/7/3878218962827264418)
- A gamepressure "Phantom Liberty – Memory Leak Fix" piece says the common workaround is to restart the game until CDPR patches it. — [gamepressure](https://www.gamepressure.com/newsroom/cyberpunk-2077-phantom-liberty-memory-leak-fix/z96030)
- A 2026-dated guide advises:
  - Setting the NVIDIA "CUDA – Sysmem Fallback Policy" to "Prefer No Sysmem Fallback" for VRAM creep and stutter after about an hour. This is a single-author anecdote.
  - That Frame Generation reserves additional VRAM.
  - Source: [pixelnitro guide](https://pixelnitro.com/?p=9422) (low reliability)
- An 8 GB-card Nexus commenter reported performance degrading over time with HD Reworked on 2.1. — [HD Reworked Project, Nexus 7652](https://nexusmods.com/cyberpunk2077/mods/7652) (via search summary)
- **(1.x only)** Patch 1.1 notes reduced memory usage, and December 2020 GOG threads reported a memory leak with FPS dropping over time. — [TweakTown](https://www.tweaktown.com/news/77495/cyberpunk-2077s-big-1-patch-fixes-save-glitch-reduces-memory-usage/index.html); [GOG](https://gog.com/forum/cyberpunk_2077/memory_leak_fps_drops_over_time/page1)

### Inferences
- The engine has no texture-pool budget variable (Q1), and Texture Quality is a load-time mip drop rather than a dynamic budget (Q3). So the engine may not degrade texture resolution adaptively when VRAM fills.
  - Instead, oversubscription would fall to the D3D12/WDDM residency manager, which demotes allocations to shared system memory over PCIe.
  - That matches "stutter, not blur" reports and could explain 100–300 ms spikes on a laptop GPU with a narrower PCIe link.
  - This is a hypothesis to test with PresentMon plus a GPU-memory ETW trace (dedicated vs shared usage), not a fact.
- The NVIDIA "Sysmem Fallback Policy" setting is documented by NVIDIA for CUDA. Whether it affects D3D12 games is doubtful, so treat it as likely placebo for this game.
- At 5.75 / 6 GB, with Windows, the browser and Discord also holding dedicated VRAM, the per-process DXGI budget (about 90-something % of dedicated memory, OS-dependent) is likely exceeded. Checking `QueryVideoMemoryInfo` Budget vs CurrentUsage from a RED4ext plugin, or via PresentMon/ETW, would confirm demotion.

### Gaps
- No public trace shows the CP2077 2.x response to residency-budget pressure (for example `SetResidencyPriority`, `MakeResident`/`Evict` patterns).
- The "leak" has no root cause, and no community fix mod with evidence was found.

## Q5. Community mods/tools for VRAM/streaming in 2.x; evidence vs placebo

### Takeaway
No 2.x mod with evidence changes a VRAM budget. What exists:
- Ultra+, which tunes world-node streaming, RT BLAS build counts and loader threads per "VRAM tier". It is heuristic, and its author says it won't help if you are out of VRAM.
- Assorted ini packs with uncontrolled claims.
- Texture packs, which raise VRAM use.
- The CET GameOptions API and RED4ext, which make all config vars readable and writable live. That is the real modder lever for testing.

### Cited findings
- Ultra+ VRAM tiers and the knobs they set, plus the CTD note on `DedicatedDecompressionMemoryBytes`: see Q1. — [Ultra+ repo](https://github.com/sammilucia/cyberpunk-ultra-plus)
- ini packs claiming "reduced pop-in", "smoother streaming" without measurements: see Q1. — [GreenManNK/Cyberpunk-2077-mod](https://github.com/GreenManNK/Cyberpunk-2077-mod)
- **(1.x only)** RAM Pool Optimizer (Darktear), built on `memory_pool_budgets.csv`, was confirmed placebo by CDPR and ComputerBase. — [ComputerBase](https://www.computerbase.de/2020-12/cyberpunk-2077-ram-pool-optimizer/); [GOG Hotfix 1.05](https://gog.com/forum/cyberpunk_2077/hotfix_105)
- Mod source archive for auditing ini/Lua mods across Nexus: [rfuzzo/cyberpunk-nexus-script-dump](https://github.com/rfuzzo/cyberpunk-nexus-script-dump)
- The 2.3.1 Mac RE write-up flags several config vars with **no reader**, i.e. definite placebo on that build: `Rendering/FakeGPUVRAM`, `XESS/InternalMipBiasDelta`, `DRS/ForceMaxRes`, `DRS/ForceMinRes`, `MFX/Sharpness`. — [DRS_RECON.md](https://github.com/jackmaxwil/cp2077-metalfx-denoiser/blob/main/docs/DRS_RECON.md)

### Inferences
- For this project, the useful move is to confirm which of the Q1 options have readers on the Windows 2.5 exe before testing any of them. Options: Ghidra xrefs to the config-var registration, or a RED4ext hook that logs reads. A benchmark is the wrong first step.
- Ultra+'s choice of `TimeLimitStreamedPerFrame = 3.0` (vs vanilla 6.0) is the only community value with an apparent anti-hitch rationale. It is worth one A/B against the 311 ms hitch scenario, with PresentMon frame times.

### Gaps
- I found no Nexus 2.x mod page with before/after VRAM or frame-time data for a streaming ini.
- Nexus pages returned 403 to direct fetch, so comment threads were not read.

## Q6. Texture formats/sizes in shipped archives; low-VRAM texture packs

### Takeaway
Cooked textures are `.xbm` (a CR2W wrapper around DDS-like data with a header and a "setup" block: compression, raw format, gamma, streamable flag, mip chain). The compression enums map to standard BCn formats: DXTNoAlpha→BC1, DXTAlpha→BC3, Normalmap→BC5, QualityR→BC4, QualityRG→BC5, QualityColor→BC7, HalfHDR→BC6H. I found no dedicated "downscaled for low VRAM" texture pack. The popular texture packs increase VRAM.

### Cited findings
- `.xbm` files are "CR2W (REDengine) representations of .dds files", "nearly compatible". The header carries size, mip info and format, and the engine resizes when header and data dimensions differ. The setup section holds bit depth, texture type, format, gamma, streamability and mip chains. — [RED Modding wiki: Textures .xbm files](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators-theory/files-and-what-they-do/file-formats/materials/textures-.xbm-files)
- WolvenKit's `ETextureCompression` → DXGI mapping:
  - `TCM_DXTNoAlpha` → BC1 (sRGB if gamma)
  - `TCM_DXTAlpha` and `TCM_DXTAlphaLinear` → BC3
  - `TCM_Normalmap` → BC5
  - `TCM_QualityR` → BC4
  - `TCM_QualityRG` → BC5
  - `TCM_QualityColor` → BC7 (sRGB if gamma)
  - `TCM_HalfHDR_Unsigned` → BC6H_UF16
  - `TCM_None` → uncompressed per `ETextureRawFormat` (RGBA8, R8, R8G8, RGBA16F, etc.)
  - Source: [WolvenKit `WolvenKit.Common/DDS/DDSUtils.cs` lines 243–265](https://github.com/WolvenKit/WolvenKit/blob/main/WolvenKit.Common/DDS/DDSUtils.cs)
- HD Reworked Project (Nexus 7652) ships a "Balanced" version that keeps quality while using less VRAM than its Ultra version. One user reported the Ultra version pushing VRAM to about 11–11.5 GB. — [Nexus 7652](https://nexusmods.com/cyberpunk2077/mods/7652) (via search summary)
- Environment Textures Overhaul (Nexus 13372): the author's test measured 7.4 GB vanilla vs 7.9 GB with the 2K version at DLAA High. It claims no fps cost unless VRAM-limited. — [Nexus 13372](https://nexusmods.com/cyberpunk2077/mods/13372) (via search summary; page 403 on fetch)
- The 2021 4K/UHD texture mod used 12.4 GB. — [PCGH](https://www.pcgameshardware.de/Cyberpunk-2077-Spiel-20697/News/4K-UHD-Texturen-12-Gigabyte-1443839/) **(1.x only)**
- The High Res Unnamed NPC Faces author says vanilla textures are "already upscaled", so there is little VRAM difference vs High. — [Nexus 7089](https://www.nexusmods.com/cyberpunk2077/mods/7089)

### Inferences
- A per-texture-group targeted downscale is technically feasible with WolvenKit: re-cook the largest `.xbm` files with fewer top mips and ship via ArchiveXL/archive override. It would be a finer tool than the global Medium setting, for example dropping a mip only on large environment/decal sets while keeping characters and UI at High.
  - It would also keep image quality where the user looks, which the global Medium setting does not.
  - This is unbuilt and unmeasured. The repo's WolvenKit CLI can list archives to find the largest `.xbm` and their `TCM_*`/dimensions first.
- Max shipped resolutions were not established here. A WolvenKit CLI archive scan of `basegame_*` texture archives would produce the actual distribution.

### Gaps
- I found no low-VRAM/downscaled texture pack for 2.x with reported results.
- The actual max/typical `.xbm` resolutions and the BCn mix in 2.5 archives are not measured. A local WolvenKit scan is recommended.
- The `streamable` flag semantics in 2.x (which textures are mip-streamed vs fully resident) are undocumented publicly.
