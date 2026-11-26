# External D3D12 intervention in Cyberpunk 2077 2.5: GPU memory and scheduling (RTX 3060 Laptop 6 GB)

Scope note: research done 2026-11-26. Items marked **[CP2077]** are evidence specific to Cyberpunk 2077 (mostly read directly from source code on GitHub). Items marked **[general]** are techniques from D3D12, the driver, or other games. Microsoft API reference links marked "(API ref, not re-fetched)" are standard documentation pages that were not re-read in this session. Treat their exact wording as unverified.

## 1. D3D12 API interception: what REDengine 4's D3D12 layer exposes, and who already hooks it

### Takeaway
RED4ext.SDK already maps the engine's D3D12 backend ("GpuApi"), with 2.5 offsets. That map includes the `ID3D12Device`, the direct and compute `ID3D12CommandQueue`s, the `IDXGISwapChain4`, and the engine's **D3D12MA::Allocator**, the AMD D3D12 Memory Allocator that CDPR uses for GPU memory. A RED4ext plugin therefore gets the real device, queues and allocator without any generic vtable-scanning hook. That makes per-allocation VRAM accounting, DXGI budget queries and `SetResidencyPriority` experiments feasible from a plugin. No existing CP2077 mod was found that does VRAM or residency work at the D3D12 level. The existing mods (Ultra+, CET) work at the GameOptions level or only hook Present for an overlay.

### Cited findings
- **[CP2077]** RED4ext.SDK `GpuApi::SDeviceData` (a 0x1AE3B40-byte struct) has:
  - `ComPtr<ID3D12Device> device` at 0x14104A8
  - `ComPtr<ID3D12CommandQueue> directCommandQueue` at 0x14104D0 and `computeCommandQueue` at 0x14104D8
  - `ComPtr<D3D12MA::Allocator> memoryAllocator` at 0x1410540
  - resource tables: `ResourceContainer<SBufferData, 32768> buffers`, `ResourceContainer<SSwapChainData, 32> swapChains`, and `ResourceContainer<UniquePtr<CommandListContext>,128> commandLists`
  - `GetDeviceData()` is resolved through the address-hash database (`g_DeviceData = 1239944840`)
  - Sources: [DeviceData.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/GpuApi/DeviceData.hpp), [DeviceData-inl.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/GpuApi/DeviceData-inl.hpp), [AddressHashes.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/Detail/AddressHashes.hpp)
- **[CP2077]** The GpuApi headers were last updated in the commit "Add support for patch 2.5 (#227)", dated 2026-10-22. That suggests the offsets above apply to the user's 2.5 build. It is not verified at runtime. — [GpuApi commit history](https://github.com/wopss/RED4ext.SDK/commits/master/include/RED4ext/GpuApi)
- **[CP2077]** Only one D3D12MA method is bound to a game address in the SDK: `D3D12MA::Allocator::CreateResource` (hash `Allocator_CreateResource = 2508272872`), relocated with `UniversalRelocFunc`. The SDK also vendors a D3D12MA header, "Version 2.0.0-development (2021-07-26)". — [D3D12MemAlloc-inl.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/GpuApi/D3D12MemAlloc-inl.hpp), [vendored D3D12MemAlloc.h](https://github.com/wopss/RED4ext.SDK/blob/master/vendor/D3D12MemAlloc/D3D12MemAlloc.h)
- **[CP2077]** `SSwapChainData` (0xA8 bytes) exposes the following. Comments in the header say each `GpuApi::DoPresent` signals `presentFence` and compares against these values before reusing a back buffer. — [SwapChain.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/GpuApi/SwapChain.hpp)
  - `IDXGISwapChain4`
  - `MaxBackBuffers = 3`
  - `presentFence` (an `ID3D12Fence1`)
  - `presentFenceCompletionFrames[3]`
  - a present-fence event
  - fullscreen and HDR-mode fields
- **[CP2077]** `CommandListContext` has `debugName` (a CString), `hash`, `ID3D12CommandAllocator`, `ID3D12GraphicsCommandList`, a `CommandListType` enum and a `pendingBarriers` DynArray. The `CommandListType` values are Default, CopySync, CopyAsync and Compute. `AcquireFreeCommandList(type, debugName, hash)` is declared. So the engine has named command lists and separate async-copy and compute lists, and a plugin can tell them apart. — [CommandListContext.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/GpuApi/CommandListContext.hpp)
- **[CP2077]** `SBufferData` holds `bufferSize` (uint32) and `ComPtr<ID3D12Resource> bufferResource`. The `buffers` table therefore allows walking up to 32,768 engine buffers with their sizes. No equivalent texture table is decoded yet. — [Buffer.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/GpuApi/Buffer.hpp)
- **[CP2077]** Cyber Engine Tweaks does not use generic DXGI vtable hooks. It uses MinHook on engine-internal functions found by address hash: `CRenderNode_Present_DoInternal`, `CRenderGlobal_Resize` and `CRenderGlobal_Shutdown`. It takes the direct queue from `RenderContext::GetInstance()->pDirectQueue` and the swap chain from `pContext->devices[idx-1].pSwapChain`. — [CET D3D12_Hooks.cpp](https://github.com/maximegmd/CyberEngineTweaks/blob/master/src/d3d12/D3D12_Hooks.cpp)
- **[CP2077]** Ultra+, the most popular CP2077 "VRAM" mod, sets its VRAM tiers through CET `SetOption` calls on engine GameOptions. It makes no D3D12 calls. — [Ultra+ setvram.lua](https://github.com/sammilucia/cyberpunk-ultra-plus/blob/main/bin/x64/plugins/cyber_engine_tweaks/mods/UltraPlus/helpers/setvram.lua)
  - The keys it sets: `Streaming/MaxNodesPerFrame` (300 vanilla; 700 in every Ultra+ tier), `World/StreamingTeleportMagSq` (4096 → 8192), `RayTracing/AccelerationStructureBuildNumMax` (64 for 4 GB, up to 128 for 20 GB), `RayTracing/DynamicInstance/UpdateProxyNumMax`, and `ResourceLoaderThrottler/{FloodMinNonLoadingThreads, StreamMaxLoadingThreads, TrickleMaxLoadingThreads}`.
  - The code lists tiers OFF, GB4, GB10, GB12, GB16, GB20 and GB32. No 6 GB or 8 GB tier appears.
- **[CP2077]** Ultra+'s Nexus page says it aims to reduce streaming pop-in and fix out-of-VRAM problems on cards with 12 GB or less. Its 6.2.2 changelog says it removed some streaming and distance settings because they may have been overriding draw distance. — [Ultra+ Nexus page](https://www.nexusmods.com/cyberpunk2077/mods/10490), [changelog](https://nexusmods.com/cyberpunk2077/mods/10490?tab=logs)
- **[general, used on CP2077]** OptiScaler hooks a broad set of D3D12 device and command-list calls. These include `CreateDevice`, `CreateCommittedResource`, `CreatePlacedResource`, `GetResourceAllocationInfo`, `CreateShaderResourceView`, `CreateUnorderedAccessView`, `CreateRenderTargetView`, `CreateSampler`, `CreateRootSignature`, `CreateComputePipelineState`, `CheckFeatureSupport`, `SetComputeRoot*` and `Close`/`Reset`. It also has separate Dxgi, DxgiFactory, Streamline, Reflex, NvApi and FG hook modules. This shows that resource-creation interception in a shipped D3D12 game is an established, working approach. — [OptiScaler D3D12_Hooks.cpp](https://github.com/optiscaler/OptiScaler/blob/master/OptiScaler/hooks/D3D12_Hooks.cpp), [repo tree](https://github.com/optiscaler/OptiScaler)
- **[general]** DXGI 1.4 added the video-memory budget model: `IDXGIAdapter3::QueryVideoMemoryInfo` (budget and current usage for the local and non-local segment groups) and budget-change notification events. — [DXGI 1.4 Improvements](https://msdn.microsoft.com/en-us/windows/desktop/mt427784)
- **[general]** API references for residency (API ref, not re-fetched):
  - [IDXGIAdapter3::QueryVideoMemoryInfo](https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/nf-dxgi1_4-idxgiadapter3-queryvideomemoryinfo)
  - [RegisterVideoMemoryBudgetChangeNotificationEvent](https://learn.microsoft.com/en-us/windows/win32/api/dxgi1_4/nf-dxgi1_4-idxgiadapter3-registervideomemorybudgetchangenotificationevent)
  - [ID3D12Device1::SetResidencyPriority](https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12device1-setresidencypriority)
  - [D3D12 Residency overview (MakeResident/Evict)](https://learn.microsoft.com/en-us/windows/win32/direct3d12/residency)
  - [D3D12MA documentation (GetBudget, CalculateStatistics, BuildStatsString)](https://gpuopen-librariesandsdks.github.io/D3D12MemoryAllocator/html/)

### Inferences
- **The best first step is a read-only VRAM telemetry RED4ext plugin.** The steps:
  - Call `GetDeviceData()` to get the device.
  - Call `device->GetAdapterLuid()`, then `CreateDXGIFactory2` and `EnumAdapterByLuid` to get an `IDXGIAdapter3`.
  - Each frame, call `QueryVideoMemoryInfo(LOCAL)` and `(NON_LOCAL)` and register for budget-change notifications.
  - Log `Budget`, `CurrentUsage` and `CurrentReservation` alongside frame time.

  This uses only public DXGI calls on handles the SDK already resolves, so it is the lowest-risk way to prove whether the 6 GB card is oversubscribed (`CurrentUsage > Budget`) at 3440x1440 with high crowd density.
- **Per-category accounting comes next.** Hook `Allocator_CreateResource`, which has an address hash and is the path most engine GPU resources likely take. Tally `D3D12_RESOURCE_DESC` dimension, format, size and flags (RT/DS/UAV) and the D3D12MA heap type. Release must be paired by hooking `Allocation::Release`, which has no SDK address hash yet; finding it would need Ghidra and the address DB.
- **Do not call unbound D3D12MA methods.** Methods such as `GetBudget` or `BuildStatsString` are compiled from the SDK's vendored 2.0.0-dev header. Run against the game's allocator object, they are only safe if the game ships the same D3D12MA version with the same internal layout, and that is unverified. Treat it as unsafe until the game's version is confirmed, for example by finding D3D12MA strings or functions in Ghidra.
- **Residency priority is the only plausible "fix" lever at the D3D12 level without rewriting the streamer.** On allocation, call `SetResidencyPriority(HIGH or MAXIMUM)` on render targets and frame-critical heaps, and NORMAL/LOW on streamed texture heaps. When VidMm has to page under oversubscription, it would then demote streamed textures first rather than G-buffer or RT targets.
- **Calling Evict or MakeResident behind the engine's back is high risk.** The engine assumes its resources are resident, and GPU access to an evicted object is invalid. Microsoft's residency documentation says so; that page was not re-fetched here.
- **What DLSSG-to-FSR3, DLSS Enabler and Special K reveal about REDengine is untested here.** They mostly sit at the DXGI/Streamline/NGX boundary, while the RED4ext GpuApi headers are a richer, engine-specific view than any of them.

### Gaps
- No public CP2077 mod or plugin was found that measures per-heap VRAM or calls residency APIs. Absence of evidence, not proof.
- Not established:
  - whether all of CP2077's textures go through `D3D12MA::Allocator::CreateResource`, or partly through placed resources on custom pools or tiled/reserved resources
  - which D3D12MA version the game embeds
  - whether `SDeviceData` offsets are runtime-correct on exe 3.0.88.46235 (needs a plugin test)
- Not read in this session: DLSSG-to-FSR3, DLSS Enabler or Special K sources, so no detail on what they found about REDengine's D3D12 layer.
- The game's own GPU memory-budget logic is not yet located. The 1.x-era `memory_pool_budgets.csv` is not present in the user's 2.5 install (searched `engine\config` for `*budget*`, nothing found). Candidates for finding the 2.x budget: the GameOptions dump in `data/gameoptions-2.5.txt`, and redscript/RTTI.

## 2. Measuring VRAM and GPU timing on this machine (admin, feasibility, CP2077 reports)

### Takeaway
- **PresentMon is the realistic everyday tool.** It gives GPUBusy, GPUWait and displayed-frame timing, and runs without elevation once the user is in the "Performance Log Users" group, which takes a one-time admin step.
- **Nsight Graphics GPU Trace has been used on retail CP2077.** It is feasible but fiddly.
- **PIX GPU capture works on retail D3D12 titles** if launched through PIX or if its capturer DLL loads early. No debug layer is needed.
- **For VRAM, the in-process DXGI query from section 1 is the most direct source.** No NVIDIA equivalent of AMD's RMV was identified.

### Cited findings
- **[general]** PresentMon must run as administrator or as a member of the "Performance Log Users" group. Otherwise it fails with "failed to start trace session (access denied)". The user is added through compmgmt.msc → Local Users and Groups → Groups, and must sign out and back in. — [PresentMon README (fork mirror)](https://github.com/Hengle/PresentMon), [official README](https://raw.githubusercontent.com/GameTechDev/PresentMon/main/README.md)
- **[general]** KitGuru reports that PresentMon 2.3.1's multi-process redesign lets it run without administrator privileges. This refers to the app/service build; how it applies to the standalone console capture is unclear. — [KitGuru](https://www.kitguru.net/?p=703459)
- **[general]** The GPUBusy metric measures how long the GPU actually spent working on each frame, as opposed to frame time. — [TweakTown on the GPU Busy metric](https://www.tweaktown.com/news/92908/intel-is-changing-how-gpu-performance-measured-with-the-new-busy-metric-in-presentmon/)
- **[CP2077]** Wccftech has a step-by-step guide to capturing and analysing Nsight Graphics GPU Trace on Cyberpunk 2077 at 1440p High, with RT off and on. — [Wccftech: How to Profile Modern PC Games with Nsight Graphics](https://wccftech.com/how-to/how-to-profile-modern-pc-games-with-nvidia-nsight-graphics/)
- **[CP2077]** Chips and Cheese profiled CP2077's path tracing with Nsight. They note that Nsight gives no instruction-level data like AMD's RGP, and that setting up a Cyberpunk trace was difficult enough that they skipped profiling DLSS. — [Chips and Cheese: Cyberpunk 2077's Path Tracing Update](https://chipsandcheese.com/p/cyberpunk-2077s-path-tracing-update)
- **[CP2077]** A public GitHub project reports "Nsight GPU trace analysis" of Cyberpunk 2077 on an RTX 4070. It is a single unvetted repo. — [game-frame-lab](https://github.com/MoneyMont1738/game-frame-lab)
- **[general]** NVIDIA says GPU Trace has been the recommended frame-level profiler since Nsight Graphics 2023.1 (replacing Range Profiler). GPU Trace shows unit throughputs, cache hit rates and memory throughput. — [NVIDIA blog: Migrating from Range Profiler to GPU Trace](https://developer.nvidia.com/blog/migrating-from-range-profiler-to-gpu-trace-in-nsight-graphics), [Nsight Graphics](https://developer.nvidia.com/nsight-graphics)
- **[general]** Nsight Systems documentation (system-wide CPU/GPU timeline, including D3D12 and WDDM queue tracing) is in the [Nsight Systems User Guide](https://docs.nvidia.com/nsight-systems/UserGuide/index.html).
- **[general]** PIX GPU captures:
  - The D3D12 debug layer and GPU-based validation are troubleshooting aids for failed captures, not prerequisites.
  - A game can be launched through PIX with GPU capture enabled.
  - Since the April 2021 release, PIX can attach to a running process, but only if that process loaded the matching `WinPixGpuCapturer.dll` before its first D3D12 calls.
  - GPU-capture analysis does not overlap GPU work across queues. Microsoft recommends Timing captures to see async-compute overlap.
  - Sources: [PIX GPU captures (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/win32/direct3dtools/pix/pix-gpu-captures), [PIX blog: Taking a Capture](https://devblogs.microsoft.com/pix/taking-a-capture/), [PIX requirements](https://devblogs.microsoft.com/pix/requirements/)

### Inferences
- PresentMon 2.6.0 is already installed. Adding the user's account to Performance Log Users once removes the per-capture admin requirement CLAUDE.md currently notes. Its GPUBusy-vs-frametime split is the cheapest way to tell whether stutter is GPU-bound, CPU/streaming-bound or a VRAM paging stall (GPUBusy spikes or GPUWait gaps).
- **Getting PIX in early.** A RED4ext plugin could `LoadLibrary` `WinPixGpuCapturer.dll` before the renderer creates its device, which would make PIX attach work. Whether RED4ext plugin load happens before GpuApi device creation is unverified. A test is needed; RED4ext's load order (very early, through the version.dll/winmm proxy) makes it plausible.
- Nsight GPU Trace and PIX Timing captures would show per-pass GPU timing for the RT/raster passes on this card. That is the "how the engine actually renders a frame" understanding the project wants, without decompiling shaders.
- None of these profilers should run while Vanguard is active if they load kernel components. Nsight and PIX are user-mode plus driver counters, but this is unverified against Vanguard.

### Gaps
- Not verified in this session:
  - Nsight's GPU performance-counter permission requirement on consumer GeForce drivers: likely admin or the NVIDIA Control Panel "Developer → Manage GPU Performance Counters → allow all users" toggle.
  - Whether Nsight's frame debugger, as opposed to GPU Trace, works on CP2077 2.5.
- No source found on PIX Timing captures attached to retail CP2077 specifically.
- Windows Performance Recorder/GPUView on CP2077: no sources gathered. WPR needs admin.
- No NVIDIA equivalent of AMD's Radeon Memory Visualizer was identified. Nsight Systems shows some WDDM memory events, unverified.

## 3. NVIDIA driver-level knobs for VRAM, streaming and frame pacing

### Takeaway
Driver knobs offer little for VRAM oversubscription in a D3D12 game:
- **Resizable BAR:** CP2077 was in NVIDIA's original whitelist. Measured gains were about 6–7% at 1080p and roughly 0% at 1440p/4K, and the user plays at 3440x1440. Support on this laptop's BIOS is unknown.
- **"CUDA - Sysmem Fallback Policy":** applies to CUDA allocations, not D3D12 games.
- **Frame pacing:** Reflex (in-game) and the driver frame limiter, Special K or in-engine pacing are the useful levers.

### Cited findings
- **[CP2077]** NVIDIA's launch Resizable BAR list had 17 games. Cyberpunk 2077 showed the smallest gain of them: +5.9%. — [PC Gamer](https://www.pcgamer.com/nvidias-latest-graphics-cards-get-a-free-speed-boost-today-in-exactly-17-games)
- **[CP2077]** TechSpot measured about +7% in CP2077 at 1080p and no change at 1440p or 4K. They also found some whitelisted titles (Death Stranding) lost performance. — [TechSpot Resizable BAR review](https://www.techspot.com/review/2234-nvidia-resizable-bar/)
- **[general]** TechPowerUp measured 2–4% on average across whitelisted titles, on RTX 3090/3080/3070/3060 Ti. — [TechPowerUp ReBAR test](https://techpowerup.com/review/nvidia-pci-express-resizable-bar-performance-test/27.html)
- **[general]** Driver 536.40 introduced the Sysmem Fallback Policy so that CUDA can spill into system RAM when VRAM runs out. Later drivers (546.01+) let it be set per application. — [Medium explainer](https://medium.com/@usamakenway/increase-cuda-memory-with-sysmem-fallback-policy-bb0011b3d7ec), [Cognex docs](https://docs.cognex.com/deep-learning_400/web/EN/deep-learning/Content/Topics/optimization/gpu-disable-shared.htm), [DAZ forum](https://www.daz3d.com/forums/discussion/comment/8423646)
- **[general]** A STALKER 2 community guide recommends "Prefer No Sysmem Fallback" for frame drops, and another user in the same thread disputes that it has any effect. — [Steam STALKER 2 thread](https://steamcommunity.com/app/1643320/discussions/0/592882772895452413)

### Inferences
- **Sysmem Fallback Policy probably does nothing for CP2077.** The setting is named and documented as CUDA-only. CP2077 is D3D12, so D3D12 memory is managed by WDDM VidMm budgets, not this policy. CP2077 might use CUDA somewhere, for example in an NVIDIA SDK, but that is unknown and unlikely to matter.
- **ReBAR at 3440x1440 would most likely be neutral.** If tested at all, it is a single A/B of the profile flag in NVIDIA Profile Inspector, and only after checking that the laptop BIOS exposes ReBAR (GPU-Z shows this).
- **No driver setting raises the D3D12 VRAM budget.** The OS-reported budget is what it is, so a 6 GB card stays a 6 GB card. Real gains come from the engine using less VRAM (streaming and pool settings, RT acceleration-structure counts, texture quality) or from prioritising residency (section 1).

### Gaps
- Not verified this session:
  - whether CP2077 is still on NVIDIA's current ReBAR whitelist
  - whether the Acer Predator laptop BIOS supports ReBAR
- No sourced data gathered on NVIDIA Profile Inspector DLSS preset override (Preset J/K/transformer) for CP2077, or its effect on VRAM. DLSS transformer models are believed to use more VRAM and compute, unverified here.
- No sourced data on the driver shader cache size setting's effect on CP2077 stutter.

## 4. Case studies: what external VRAM, streaming and pacing fixes have achieved in other games

### Takeaway
Realistic external wins fall into a few categories:
- engine-config pool and streaming tuning (UE `r.Streaming.PoolSize`, Ultra+ GameOptions in CP2077)
- swap-chain and pacing control (Special K)
- upscaler and frame-gen substitution (OptiScaler)

Results are mostly anecdotal, and pool-size tuning frequently backfires. In CP2077 specifically, the 2020 RAM pool-budget mod produced little measurable gain.

### Cited findings
- **[CP2077]** A December 2020 mod, "RAM Pool Optimizer", replaced `memory_pool_budgets.csv` in the engine config. Contemporary reports say many people tried it with little performance gain. — [ComputerBase](https://www.computerbase.de/2020-12/cyberpunk-2077-ram-pool-optimizer/), [Guru3D](https://www.guru3d.com/news-story/new-mod-for-cyberpunk-2077-optimizes-ram-buffer-pools.html)
- **[CP2077]** In a Wccftech test of every frame limiter in CP2077:
  - Reflex with V-Sync and G-Sync gave the lowest latency (17.6 ms) but weaker frame-time consistency.
  - Special K Latent Sync gave an adaptive STDDEV of 2.4 FPS at 20.8 ms latency.
  - Special K has four limiter modes that trade latency against pacing.
  - Source: [Wccftech: Every FPS Limiter Tested in Cyberpunk 2077](https://wccftech.com/how-fps-limiters-impact-gameplay-a-guide/)
- **[general]** Special K's wiki on D3D12 swap chains:
  - Flip model is required for all D3D12 software.
  - D3D12 engines often hard-code frame queuing, so changing buffer counts can crash games.
  - Such changes need `AllowD3D12FootGuns=true`, and the wiki warns that most games will then crash at startup.
  - Source: [Special K wiki: SwapChain](https://wiki.special-k.info/SwapChain)
- **[general]** Special K's developer (Kaldaien) said the best he could do to improve D3D12 latency and pacing was a `WaitFor...Objects` call that delays game logic until a back buffer is free. — [Blur Busters forum](https://forums.blurbusters.com/viewtopic.php?p=58185)
- **[general]** Recent Special K releases added a "DLSS-G Pacing" limiter mode and an AutoVRR mode that controls Reflex. — [Special K releases](https://www.github.com/SpecialKO/SpecialK/releases)
- **[general, UE4] Hogwarts Legacy `r.Streaming.PoolSize`:** community advice conflicts.
  - One guide suggests 2048 for 6 GB and 3072 for 8 GB. Another suggests 1024 for 4 GB, 2048 for 6 GB and 3072 for 8 GB.
  - Users warn that `PoolSize=0` (unlimited) is risky, and several report higher values did not help stutter.
  - It is commonly paired with `r.Streaming.LimitPoolSizeToVRAM=1`, which is itself disputed.
  - Sources: [Steam thread](https://steamcommunity.com/app/990080/discussions/0/3829788562456136169), [Steam thread 2](https://steamcommunity.com/app/990080/discussions/0/3771239049945571879), [Nexus mod 1804](https://www.nexusmods.com/hogwartslegacy/mods/1804)
- **[CP2077]** The Ultra+ community says low FPS or slowdown over time on cards with 12 GB or less usually means running out of VRAM. They advise Medium textures and removing 4K texture mods. — [Ultra+ posts](https://nexusmods.com/cyberpunk2077/mods/10490?tab=posts)

### Inferences
- The pattern across games: a pool-size override helps only when the engine's default budget is mis-sized relative to the OS budget. On a 6 GB card the more common win is lowering demand, through textures, RT acceleration-structure and proxy counts, and crowd and shadow batch sizes. Ultra+ does this, and it is a GameOptions change rather than a D3D12 one.
- **"Slowdown over time" is the signature of VidMm paging under oversubscription.** It is exactly what a DXGI budget/usage logger (section 1) would confirm or rule out on this card.
- Special K's own author found D3D12 pacing intervention limited. For CP2077, the engine's own Reflex and limiter, plus CDPR's present path (CET already hooks `CRenderNode_Present_DoInternal`), are likely better levers than swap-chain buffer overrides.

### Gaps
- No sourced CP2077 measurement on Special K VRAM or residency features. Special K's D3D12 memory budget display exists, but is unverified on CP2077 2.5.
- No sourced data found for FF7 Remake, Elden Ring or RE Engine fixes in the searches done. They are omitted rather than described from memory.
- No objective (frametime-logged) Ultra+ before/after VRAM measurements found; the evidence is community anecdote.

## 5. Legal, anti-cheat and stability risks (single-player CP2077 with Riot Vanguard on the same PC)

### Takeaway
The main risk is Vanguard, not CP2077. Vanguard is a boot-time kernel driver that blocks drivers it classifies as vulnerable or abusable. Debuggers and anything that loads kernel drivers can conflict with it. User-mode injection into CP2077 (RED4ext, CET, PresentMon ETW) is the established modding route. Stability risk comes from hard-coded struct offsets and hooks breaking on game patches.

### Cited findings
- **[general]** Riot says Vanguard tells the user, through a Windows notification, which vulnerable vectors it blocked. The driver can be uninstalled, but VALORANT will not run without it. — [Riot Support: What is Vanguard](https://support.riotgames.com/en-us/riot/performance/what-is-vanguard)
- **[general]** Riot's security team says Vanguard was designed to stop known signed-but-vulnerable drivers from loading. — [Riot: A message about Vanguard](https://www.riotgames.com/en/news/a-message-about-vanguard-from-our-security-privacy-teams)
- **[general]** Third-party and user reports:
  - A third-party guide says kernel anti-cheats commonly block hardware-monitoring, fan-control, overclocking, virtualization and debugging drivers.
  - A FanControl issue reports Vanguard blocking `inpoutx64.sys`.
  - Vanguard's kernel driver runs from boot, unlike BattlEye or EAC, which run only with their game.
  - Sources: [levvvel](https://levvvel.com/tech/what-is-kernel-level-anti-cheat-software/), [FanControl issue #1694](https://github.com/Rem0o/FanControl.Releases/issues/1694), [TechSpot](https://www.techspot.com/news/84841-valorant-anti-cheat-software-loads-kernel-based-driver.html)
- **[general]** Bring-your-own-vulnerable-driver (BYOVD) is the attack class Vanguard's blocking targets. — [Check Point Research](https://research.checkpoint.com/2024/breaking-boundaries-investigating-vulnerable-drivers-and-mitigating-risks/), [ESET](https://www.welivesecurity.com/2022/01/11/signed-kernel-drivers-unguarded-gateway-windows-core/)
- **[CP2077]** Stability evidence from the sources read:
  - RED4ext.SDK hard-codes `SDeviceData` offsets with `RED4EXT_ASSERT_OFFSET`, and the GpuApi layout needed an explicit "patch 2.5" update.
  - CET and the SDK resolve functions through address hashes.
  - Any plugin built on these breaks, or crashes the game, if the SDK and RED4ext don't match the game build.
  - Sources: [DeviceData.hpp](https://github.com/wopss/RED4ext.SDK/blob/master/include/RED4ext/GpuApi/DeviceData.hpp), [GpuApi commits](https://github.com/wopss/RED4ext.SDK/commits/master/include/RED4ext/GpuApi), [CET D3D12_Hooks.cpp](https://github.com/maximegmd/CyberEngineTweaks/blob/master/src/d3d12/D3D12_Hooks.cpp)
- **[general]** Special K warns that overriding D3D12 swap-chain queuing crashes most games. — [Special K wiki: SwapChain](https://wiki.special-k.info/SwapChain)

### Inferences
- **Safe categories:** user-mode RED4ext/CET plugins, PresentMon (ETW, no kernel driver of its own), and DXGI queries inside the game process. None of them load kernel drivers.
- **Riskier categories:** x64dbg or Ghidra debugging, which the user already forbids while Vanguard is active; tools that install their own kernel drivers; and NVIDIA performance-counter profilers, unverified.
- **Risky D3D12 operations:** calling `Evict`, changing swap-chain buffer counts, or calling unbound D3D12MA methods against the game's allocator are the most likely to cause `DEVICE_REMOVED` or crashes. Prefer read-only telemetry first, then `SetResidencyPriority`, which is a hint and does not change residency state.
- **Legal:** a single-player game with no anti-cheat of its own, modded with community frameworks, carries little legal risk. This is an inference; CDPR's mod policy was not fetched.

### Gaps
- Not sourced this session: CDPR's official modding/EULA stance and confirmation that CP2077 ships no anti-cheat or anti-tamper (GOG/Steam builds).
- No source found listing which profiling tools (Nsight, PIX, WPR) Vanguard blocks or flags. Treat them as unknown and run them only with Vanguard disabled or not loaded, which needs a reboot without vgk.
