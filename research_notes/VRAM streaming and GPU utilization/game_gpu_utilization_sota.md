# State of the art: GPU utilization and VRAM efficiency in modern D3D12 renderers (6 GB / ~80 W Ampere laptop focus)

Scope note: research done 2026-11-26 with about 15 search/fetch calls. Primary sources are Microsoft Learn, NVIDIA developer blog, Intel GameTechDev, Microsoft DirectX blog, VKD3D-Proton README, MJP's blog, and Special K wiki. Each technique is tagged **[EXTERNAL]** (config, driver profile, API hook or data change can apply it to a shipped game), **[EXTERNAL-PARTIAL]** (an outside tool can influence it but not implement it), or **[ENGINE-ONLY]** (needs engine source or a rewrite of the engine's own systems). Tags are my classification. Where no case study backs a tag, the tag says so.

## Q1. Texture streaming, virtual texturing, residency management and WDDM over-budget behaviour

### Takeaway
On D3D12 the OS gives each process a VRAM budget (`QueryVideoMemoryInfo`), and **the application alone** must stay inside it. WDDM demotes heaps to system memory only as a last resort, and then frame rate can collapse and the GPU queue fills with gaps. Sampler-feedback virtual texturing can cut texture residency by orders of magnitude, but only from inside the engine. From outside, the realistic levers are what budget the engine is *told* (spoofing `QueryVideoMemoryInfo`), what the OS demotes first (`SetResidencyPriority` on the engine's heaps), and the engine's own streaming config or data.

### Cited Findings
**D3D12 residency model and budgets (Microsoft)**
- In D3D12, "the budget is handled completely by the application. The size of the budget is meant as a cue to let the application know what to size itself to … how many resources to keep resident, what resolution and quality of resources to keep." Before D3D12, the user-mode driver handled budgets through Trim notifications and failed `MakeResident` calls. WDDM imposes budgets "generally only … when the system is under memory pressure." — [Process Residency Budgets (MS Learn)](https://learn.microsoft.com/en-us/windows-hardware/drivers/display/process-residency-budgets)
- "If an application doesn't stay within its budget, the process will be intermittently frozen to allow other applications to run and/or the creation APIs will return failure." The budget "can fluctuate noticeably as background processes wake-up and sleep." `IDXGIAdapter3::QueryVideoMemoryInfo` and `RegisterVideoMemoryBudgetChangeNotificationEvent` expose it. — [Residency (MS Learn)](https://learn.microsoft.com/en-us/windows/win32/direct3d12/residency)
- "While it is true that kernel can shift some heaps on discrete adapters from video memory to system memory, it does so only as an extreme last resort. Applications should not rely on the over-budget behavior of the kernel." Also: "Overflowing textures into system memory … the wrong resource in system-memory can severely impact frame rate." — [Residency (MS Learn)](https://learn.microsoft.com/en-us/windows/win32/direct3d12/residency)
- Heaps cannot be made partially resident. Reserved (tiled) resources are the workaround and allow "partial mip level residency, and sparse texture scenarios." Heap creation is slow and should run on background threads. — [Residency (MS Learn)](https://learn.microsoft.com/en-us/windows/win32/direct3d12/residency)
- Default residency priority algorithm: heaps flagged as RT, DSV or UAV go in a HIGH bucket, sub-ordered by size/10 MB so larger heaps win. All other heaps, which includes ordinary sampled textures, get `D3D12_RESIDENCY_PRIORITY_NORMAL` with "no further prioritization." Apps are expected either to raise a few exceptional heaps or to override nearly all priorities with their own scheme, for example with "the residency library." — [Residency (MS Learn)](https://learn.microsoft.com/en-us/windows/win32/direct3d12/residency)
- Microsoft's recommended D3D12 memory strategy is "classify, budget and stream." — [Memory management strategies (MS Learn)](https://learn.microsoft.com/en-ca/Windows/Win32/direct3d12/memory-management-strategies) (seen in search results only, not fetched in full)

**NVIDIA "Advanced API Performance: Memory and Resources"**
- Use `QueryVideoMemoryInfo` because "the foreground app may not own most of" VRAM. Register for budget-change events. Use `SetResidencyPriority` so the OS knows which heaps to demote first, and give the highest priority to GPU-written resources (RT, depth, UAV). Use `MakeResident`/`Evict` and "drop mip levels of tiled resources" to stay under budget. Batch `MakeResident` calls because page-table updates cost CPU and GPU time. — [NVIDIA blog](https://developer.nvidia.com/blog/advanced-api-performance-memory-and-resources/)
- Don't expect an immediate cost from `Evict`: the cost may land on a later `MakeResident`. Don't repeatedly create and destroy resources. Move `UpdateTileMappings` calls to an async copy queue. Align placed/tiled updates at 2 MB. Avoid NULL unmaps, because they force the driver to iterate over all mappings. — [NVIDIA blog](https://developer.nvidia.com/blog/advanced-api-performance-memory-and-resources/)
- Bandwidth-saving format guidance: prefer 32-bit `R11G11B10_FLOAT` over 64-bit `R16G16B16A16_FLOAT`, D24/D16 depth, and 16-bit indices. Group compressible resources (RT, DSV, textures over 512×512) separately from uncompressible ones. — [NVIDIA blog](https://developer.nvidia.com/blog/advanced-api-performance-memory-and-resources/)

**What overcommit costs, with numbers**
- MJP measured an RTX 2080 on PCIe 3.0: VRAM peak about 448 GB/s versus PCIe 3.0 about 16 GB/s. Coalesced GPU reads of a 64 MB buffer from system RAM were **about 32x slower** than from VRAM, at about 12.5 GB/s measured. Below about 4 MB (the L2 size) the gap almost vanished. Above it, SysRAM was about 10x slower. Background uploads sharing one COPY queue pushed a frame's worst case to 19.39 ms. A second COPY queue for critical uploads brought it to about 12 ms. — [MJP, GPU Memory Pools in D3D12](https://therealmjp.github.io/posts/gpu-memory-pool/)
- NVIDIA's GPUView method for detecting overcommit has three signs. The GPU graphics queue shows large, variable gaps over 1 ms. The CPU context queue never empties, which rules out a CPU-bound cause. `DxgKrnl EvictAllocation` events line up with the gaps. Their example ran a GTX 680 2 GB with DX11 on Windows 8. At 1920x1200 the queue was 100% occupied with no stutter. At 3072x1920 occupancy fell to 54.1%, one frame was only 22.9% occupied, the largest gap was 66 ms, and the interval held 244 EvictAllocation events. "Looking at the used video memory alone is not enough." The article warns this may not carry over unchanged to WDDM 2. — [NVIDIA, Detecting VRAM overcommitment with GPUView](https://developer.nvidia.com/content/are-you-running-out-video-memory-detecting-video-memory-overcommitment-using-gpuview)
- Without Resizable BAR only about 256 MB of VRAM is CPU-visible. D3D12's built-in heap types did not expose CPU-visible VRAM until GPU Upload Heaps arrived in the Agility SDK, which need ReBAR. On NVIDIA it otherwise needs NVAPI. — [MJP](https://therealmjp.github.io/posts/gpu-memory-pool/)

**Sampler Feedback Streaming (SFS)**
- Intel's SFS sample, now archived, combines D3D12 Sampler Feedback, reserved resources and DirectStorage. It draws a scene with **over 350 GB of textures using about 200 MB of a 1 GB heap**. A fully resident 16k×16k BC7 texture would take about 350 MB, while its residency map is about 4 KB. Tiles are 64 KB (256×256 texels for BC7, 512×256 for BC1). — [GameTechDev/SamplerFeedbackStreaming](https://github.com/GameTechDev/SamplerFeedbackStreaming)
- Caveat from the same sample: on "some non-Intel devices and drivers," heap fragmentation makes `UpdateTileMappings` CPU time grow over a few minutes and causes streaming stalls. The workaround splits the heap into 127 heaps of 512 tiles (32 MB each). The sample publishes no NVIDIA Turing/Ampere numbers. — [GameTechDev/SamplerFeedbackStreaming](https://github.com/GameTechDev/SamplerFeedbackStreaming)

**External levers seen in other projects**
- DXVK (D3D9/10/11 to Vulkan) has `dxgi.maxDeviceMemory` and `dxgi.maxSharedMemory`, added in v0.71 (2018). They cap the VRAM reported to the game and "may fix texture streaming issues in games that do not support cards with large amounts of VRAM." User reports are mixed: one says it "doesnt always work," and a Star Citizen user found it only postponed the frame-rate collapse. A DXVK issue reports the limit is not enforced on DXVK's own allocator. This is the closest existing precedent for **budget spoofing**. — [search summary incl. DXVK issue #3867](https://github.com/doitsujin/dxvk/issues/3867); [NVIDIA forum thread](https://forums.developer.nvidia.com/t/vram-allocation-issues/239678)
- VKD3D-Proton (D3D12 to Vulkan) has `VKD3D_CONFIG=no_upload_hvv`, which "blocks any attempt to use host-visible VRAM (large/resizable BAR) for the UPLOAD heap." It may free VRAM in critical situations, at a GPU-performance cost. The README notes a fraction of VRAM is reserved for ReBAR allocations regardless. — [vkd3d-proton README](https://github.com/HansKristian-Work/vkd3d-proton)
- Special K's texture cache and streaming-cost reduction is a **D3D11-only** feature ("Texture cache for DirectX 11 games to minimize the impact to rendering by the act of streaming textures"). I found no Special K D3D12 residency or texture feature. — [Special K FAQ](https://wiki.special-k.info/FAQ) (via search snippet)

### Inferences
- **[ENGINE-ONLY] Sampler-feedback or virtual-texture streaming.** It needs shader changes (`WriteSamplerFeedback`), reserved-resource textures and a new streaming system. It cannot be bolted onto a shipped engine's texture system from outside.
- **[EXTERNAL] Budget spoofing.** A hook on `IDXGIAdapter3::QueryVideoMemoryInfo`, via a proxy dxgi.dll, a RED4ext plugin or a ReShade addon, can report a smaller `Budget`. If the engine sizes its texture pool or mip bias from the budget, it then streams less and stays out of demotion. Whether that works depends entirely on whether the engine reads the budget at all, or reads it only once at startup. For Cyberpunk/REDengine 4 this is **unverified**. It should be checked first in engine data and config: look for texture-pool or streaming budget keys in the gameoptions dump.
- **[EXTERNAL-PARTIAL] Residency priority override.** `ID3D12Device1::SetResidencyPriority` takes any `ID3D12Pageable`, so a hook on `CreateCommittedResource`/`CreateHeap` could raise priority on RT, DSV and large buffers, or lower it on streaming texture heaps. That would steer *which* allocations WDDM demotes when over budget. It does not reduce usage. I found **no published mod or injector that does this**, so treat it as untested.
- **[EXTERNAL] Measuring.** `QueryVideoMemoryInfo` polling from a hook gives exact Budget and CurrentUsage. PresentMon, GPUView or WPA with DxgKrnl events gives evidence of demotion (EvictAllocation, paging packets). On 6 GB at 3440×1440 with RT, being near budget is plausible. The decisive test is whether eviction events line up with frame spikes, not what the VRAM counter reads.
- Scale of the demotion penalty on this laptop: 336 GB/s VRAM versus a PCIe link of about 12–25 GB/s effective (MJP measured 12.5 GB/s on Gen3). Any per-frame resource over about 4 MB that lands in system memory costs roughly 10–30x bandwidth. That is why one wrongly demoted RT or G-buffer is catastrophic, and why the default priority algorithm protects RT, DSV and UAV.

### Gaps
- I did not fetch the D3D12 Residency Starter Library repo itself (DirectX-Graphics-Samples `Libraries/D3DX12Residency`). Its design was not verified beyond the MS Learn mention of "the residency library."
- No primary data found on WDDM 2.x demotion latency on Windows 11, or on how NVIDIA's driver picks what to demote. The GPUView article predates WDDM 2.
- No primary numbers found for id Tech megatexture, UE5 Virtual Texturing or Microsoft's own SFS demo memory savings, beyond the Intel sample. These were not searched in depth.
- Whether REDengine 4 (Cyberpunk 2.x) reads `QueryVideoMemoryInfo`, and whether it uses reserved resources, is unknown. It needs RenderDoc, PIX or API-hook inspection on this machine.

## Q2. Async compute, barriers, pipeline bubbles, and how utilization is measured

### Takeaway
On NVIDIA, the gains come from removing wait-for-idle (WFI) bubbles caused by barriers, state changes and descriptor-heap switches. Async compute fills such gaps only when the paired workloads use different hardware units. Both are scheduling decisions inside the engine's frame graph. An outside tool can *measure* bubbles (Nsight GPU Trace, PIX timing captures, GPUView) but practically cannot restructure them.

### Cited Findings
- NVIDIA async compute guidance:
  - Choose overlap pairs by **unit throughput (SOL)**, not SM occupancy. Pair different datapaths (FP/ALU, memory, RT core, tensor, graphics pipe).
  - Compute-over-compute overlap is "especially efficient on Ampere."
  - WFI sources include resource barriers, UAV barriers, raster-state changes, back-to-back draw/dispatch/copy mixing and descriptor-heap changes. Async work can fill those gaps.
  - Pitfalls: stacking unit throughput past 100%, overlapping high L1/L2/VRAM-throughput workloads (cache thrash), long async work that stalls the sync queue on its fence, more than two queues with HAGS off (may serialize), DX12 queue priorities (they "don't meaningfully change warp priority"), and overlapping RT-core workloads.
  - Few hard numbers. One example shows workload A's top unit at 12.7% (PCI) and workload B's at 37.6% (SM).
  - Method: capture an Nsight Graphics GPU Trace, find low-SOL pairs with free warp slots, implement, re-trace, and measure whole frames.
  — [NVIDIA, Advanced API Performance: Async Compute and Overlap](https://developer.nvidia.com/blog/advanced-api-performance-async-compute-and-overlap/)
- NVIDIA barrier guidance:
  - "Any barrier or fence can limit parallelism." Redundant barriers and WFIs were "a major problem in DX11-to-DX12 ports."
  - Use minimal state flags, and avoid `GENERIC_READ` and `COMMON` as non-initial states, because the driver may pick the most expensive sync.
  - Batch barriers into one `ResourceBarrier` call, use split barriers (BEGIN_ONLY/END_ONLY), and use one NULL-to-NULL aliasing barrier instead of 200+ individual ones.
  - No performance measurements are given.
  — [NVIDIA, Advanced API Performance: Barriers](https://developer.nvidia.com/blog/advanced-api-performance-barriers/)
- GPUView queue-occupancy method: in the overcommit example, graphics-queue occupancy fell from 100% to 54.1% (frame minimum 22.9%), which shows "utilization" can be read as queue occupancy over time. — [NVIDIA GPUView article](https://developer.nvidia.com/content/are-you-running-out-video-memory-detecting-video-memory-overcommitment-using-gpuview)

### Inferences
- **[ENGINE-ONLY] Async-compute scheduling and barrier placement.** A D3D12 hook *can* see every `ResourceBarrier` and `ExecuteCommandLists`, so it could count redundant barriers or merge adjacent calls. Rewriting them safely without frame-graph knowledge risks corruption and hangs. Use it as a **diagnostic** (count barriers, WFIs and heap switches per frame), not as an optimization.
- **[EXTERNAL] Measurement.** Nsight Graphics GPU Trace works on GA106 and gives per-unit SOL and SM occupancy across the frame, which is the right tool to find where the 3060 Laptop is bound in Cyberpunk. Nsight and PIX attach to shipped games, but anti-cheat and DRM may interfere. Cyberpunk has no anti-cheat. Per CLAUDE.md, debuggers must not run while Vanguard is active.
- A "99% utilization" counter in Task Manager or NVML does not mean SM throughput is high. The NVIDIA article's distinction between occupancy and SOL means a frame can be "fully busy" while bound by memory or fixed function.

### Gaps
- No published breakdown of typical DX12 frame bubbles, as a percentage of frame time, from an AAA title was found in this pass.
- Radeon GPU Profiler and PIX timing-capture documentation were not fetched. They are AMD/Microsoft equivalents and less relevant to GA106.
- Enhanced Barriers (the Agility SDK replacement for `ResourceBarrier`) were not covered by the NVIDIA barriers article.

## Q3. Bindless, mesh shaders, VRS, GPU-driven culling, DirectStorage/GDeflate, PSO caching, frame pacing

### Takeaway
Most of these are architecture-level ([ENGINE-ONLY]): bindless, mesh shaders, two-phase Hi-Z culling and DirectStorage. Five are partly reachable from outside:
- frame pacing and latency (Reflex, frame caps, present-mode overrides)
- the DLSS model and preset (NVIDIA app or driver override)
- the driver's shader cache size
- VRS, which in theory could be injected but has no proven D3D12 case found
- shader warm-up, through the game's own cache behaviour

### Cited Findings
- **VRS Tier 2 (image-based):** The Coalition reports Tier 2 gave "up to a 14% boost in GPU perf with no perceptible impact to visual quality" in Gears 5/Tactics, on a 6900 XT at 4K Insane with Quality VRS. The earlier Tier 1 version claimed up to 18.9% but had visual compromises and did not work well with dynamic resolution. — [Microsoft DirectX blog: Moving Gears to Tier 2 VRS](https://devblogs.microsoft.com/directx/gears-vrs-tier2/); [Gears Tactics VRS (Tier 1)](https://devblogs.microsoft.com/directx/gears-tactics-vrs/) (figures via search snippets)
- **DirectStorage 1.1 GPU decompression (GDeflate):**
  - Microsoft loaded 5.65 GB of assets in 0.8 s with GPU decompression, versus 2.36 s with CPU decompression, which maxed the CPU. — [DirectStorage 1.1 coming soon (MS DirectX blog)](https://devblogs.microsoft.com/directx/directstorage-1-1-coming-soon/)
  - NVIDIA says uncompressed streaming is limited at about 3 GB/s, "the limit of a Gen3 PCIe interconnect." — [NVIDIA GDeflate blog](https://developer.nvidia.com/blog/accelerating-load-times-for-directx-games-and-apps-with-gdeflate-for-directstorage)
  - Third-party test (PCGH, via Tom's Hardware): RTX 4080 15.3 GB/s, Arc A770 16.8 GB/s, RX 7900 XT 14.6 GB/s, i9-12900K CPU path 5.2 GB/s. — [Tom's Hardware](https://www.tomshardware.com/news/directstorage-performance-amd-intel-nvidia)
  - These are load-time and bandwidth figures, not in-game fps.
- **GPU-driven two-phase occlusion culling:** this pass found no primary SIGGRAPH Advances numbers. A CGF 2021 paper reports its two-phase hierarchical approach beats prior methods on culling efficiency and occlusion-query performance, without headline fps. A Vulkanised 2026 talk notes that on tiler (mobile) GPUs the depth round trip for two-pass culling costs over 0.5 ms. — [CGF v40i2 pp489-495](https://diglib7.eg.org/bitstream/handle/10.1111/cgf142649/v40i2pp489-495.pdf); [Vulkanised 2026 slides](https://vulkan.org/user/pages/09.events/vulkanised-2026/1415-Lucas-Silva-DevshGraphicsProgramming.pptx.pdf)
- **PSO caching and shader stutter:**
  - D3D12 `ID3D12PipelineLibrary` stores compiled PSOs to skip recompilation. — [MS D3D12 Pipeline State Cache sample](https://learn.microsoft.com/en-us/samples/microsoft/directx-graphics-samples/d3d12-pipeline-state-cache-sample-uwp)
  - Cached blobs are tied to hardware and driver version and must be rebuilt after driver updates. — [Xbox devdocs D3D12_CACHED_PIPELINE_STATE](https://devdocs.xbox.com/reference/graphics/d3d12/structs/d3d12_cached_pipeline_state_public)
  - Epic's position: runtime PSO creation causes hitches, and UE's answer is PSO precaching or bundled caches. — [Unreal: Game engines and shader stuttering](https://www.unrealengine.com/en-US/tech-blog/game-engines-and-shader-stuttering-unreal-engines-solution-to-the-problem)
  - Driver side: the NVIDIA cache limit was historically 128 MB and was raised to 1024 MB default in driver 460. NVIDIA Control Panel added a "Shader cache size" option in 496.13. No official NVIDIA doc for the Windows D3D12 cache-size behaviour was found. — [NVIDIA forum](https://forums.developer.nvidia.com/t/driver-bug-new-setting-shader-cache-size-is-not-respected-in-496-13/192302)
  - One anecdotal GameDev.net test found loading from `ID3D12PipelineLibrary` about 3x *slower* than no cache. This is old and unverified. — [GameDev.net](https://gamedev.net/blogs/entry/2277163-d3d12-pipeline-state-object-caching)
- **Frame pacing and latency:**
  - NVIDIA Reflex paces the CPU so it submits "just in time," "effectively eliminating the render queue." It is "most effective when a PC is GPU bottlenecked." NVIDIA claims about 50% average latency reduction, and for example 56 ms to 27 ms in THE FINALS on an RTX 5070 (vendor marketing, not independent). — [NVIDIA Reflex 2 article](https://www.nvidia.com/en-us/geforce/news/reflex-2-even-lower-latency-gameplay-with-frame-warp/); [NVIDIA Reflex dev page](https://developer.nvidia.com/nvidia-reflex)
  - Special K can inject Reflex into "any compatible game (DirectX 11 and 12)." Its Latent Sync is a tear-free no-sync limiter. For D3D12 it warns that "many graphics engines have hard-coded their frame queuing behavior and will crash if the number of buffers is changed." — [Special K wiki SwapChain](https://wiki.special-k.info/SwapChain); [Special K FAQ](https://wiki.special-k.info/FAQ) (via search snippets)
  - VKD3D-Proton exposes `VKD3D_SWAPCHAIN_PRESENT_MODE` (IMMEDIATE/MAILBOX/FIFO/FIFO_RELAXED/FIFO_LATEST_READY) and `VKD3D_FRAME_RATE`, which shows present mode and frame cap are overridable at the API-translation layer. — [vkd3d-proton README](https://github.com/HansKristian-Work/vkd3d-proton)
- **Bindless and descriptors:** VKD3D-Proton needs at least 1,000,000 UpdateAfterBind descriptors, which shows what fully bindless D3D12 titles demand. It recommends NVIDIA 595-series drivers or newer for descriptor-heap support. — [vkd3d-proton README](https://github.com/HansKristian-Work/vkd3d-proton). NVIDIA lists descriptor-heap changes as a WFI source. — [NVIDIA async compute blog](https://developer.nvidia.com/blog/advanced-api-performance-async-compute-and-overlap/)

### Inferences
- **[ENGINE-ONLY]** Bindless conversion, mesh-shader geometry pipelines, GPU-driven or two-phase Hi-Z culling, DirectStorage/GDeflate, and sampler-feedback streaming. Each changes the engine's data layout, shaders or asset pipeline.
- **[EXTERNAL-PARTIAL] VRS.** Tier 1 per-draw `RSSetShadingRate` could in principle be injected by a hook. Tier 2 needs a generated shading-rate image (luminance/velocity-adaptive), bound with `RSSetShadingRateImage`, on the correct passes only. An injector would have to identify the passes. I found **no proven D3D12 external VRS injector case study**, so this is a gap, not a recommendation. Quality risk is high for a user who notices image quality.
- **[EXTERNAL] Frame pacing.** A frame cap set just below the sustained GPU rate, plus Reflex (Cyberpunk ships native Reflex), is the main "feel" lever available without source. Changing the swapchain buffer count in D3D12 is risky, per Special K's warning.
- **[EXTERNAL] Shader stutter.** The driver shader-cache size, kept at a large value and not cleared, plus warming the game's cache, are the external levers. PSO-creation hitches inside the engine are [ENGINE-ONLY].

### Gaps
- No primary SIGGRAPH/GDC numbers were gathered for GPU-driven pipelines (e.g. Ubisoft/Wihlidal 2015–16, Nanite 2021, Alan Wake 2 mesh shaders 2023) within the call budget.
- Waitable swapchains (`DXGI_SWAP_CHAIN_FLAG_FRAME_LATENCY_WAITABLE_OBJECT`) and present-mode documentation were not fetched.
- Whether NVCP "Low Latency Mode" applies to D3D12 was not verified with a primary source in this pass.

## Q4. Ampere / RTX 3060 Laptop specifics and how DLSS changes the bottleneck mix

### Takeaway
The RTX 3060 Laptop (GA106) has 3840 CUDA cores, 6 GB GDDR6 on a 192-bit bus, and up to 336 GB/s (14 Gbps variant). TGP ranges from about 75–80 W to 115 W, so at about 80 W it sits near the bottom of its power envelope. NVIDIA's Ampere guidance stresses compute-over-compute overlap and bandwidth-saving formats. DLSS lowers internal resolution, which cuts per-pixel shading and bandwidth. It can also be changed externally: the DLSS model and preset are overridable from the NVIDIA app.

### Cited Findings
- GA106 mobile: 3840 CUDA cores (more than desktop RTX 3060), 6 GB GDDR6, 192-bit, 14 or 12 Gbps "depending on the power class." 336 GB/s corresponds to 14 Gbps. — [TechSpot RTX 3060 Laptop review](https://www.techspot.com/review/2193-geforce-rtx-3060-laptop/); [LaptopMedia](https://laptopmedia.com/video-card/nvidia-geforce-rtx-3060-laptop-115w/)
- TGP: TechSpot tested 80 W and 115 W base models. LaptopMedia lists 75 W and 105 W entries. TechPowerUp's 115 W variant boosts to 1702 MHz. — [TechSpot](https://www.techspot.com/review/2193-geforce-rtx-3060-laptop/); [TechPowerUp](https://techpowerup.com/gpu-specs/asus-rtx-3060-mobile-115w.b8653)
- Ampere: "compute-over-compute overlap is very efficient on NVIDIA Ampere GPUs." Lower resolutions leave more idle SM time for async work. — [NVIDIA async compute blog](https://developer.nvidia.com/blog/advanced-api-performance-async-compute-and-overlap/)
- DLSS override: the NVIDIA app "DLSS Override – Model Presets" sets the SR model per game or globally. "Recommended" maps Preset M to Performance, L to Ultra Performance and K to the rest. The transformer "Preset K" (DLSS 4) became "Latest" on 2025-01-30. Custom scaling between 33% and 100% is available. You can verify the active model in the overlay (Alt+Z > Statistics > DLSS). — [NVIDIA app DLSS overrides](https://www.nvidia.com/en-us/geforce/news/nvidia-app-update-dlss-overrides-and-more/); [NVIDIA app G-Assist / custom scaling](https://www.nvidia.com/en-us//geforce/news/nvidia-app-update-g-assist-new-dlss-override-and-more); [DLSS 4.5 SR](https://www.nvidia.com/en-gb/geforce/news/dlss-4-5-super-resolution-available-now/)

### Inferences
- At about 80 W, the GA106 is likely **power/clock-limited** before it is bandwidth-limited in shading-heavy passes, while bandwidth-heavy passes (RT, post, G-buffer at 3440×1440) contend for 336 GB/s (my inference). Formats and tricks that save bandwidth also save energy, which matters doubly under a power cap. This is not quantified here: Nsight GPU Trace SOL per pass on this machine would settle it.
- DLSS upscaling lowers internal resolution and therefore per-pixel cost. The DLSS pass itself, the tensor-core cost of transformer models (heavier than CNN), and resolution-independent work (RT BVH traversal setup, CPU-side, fixed-function) become a larger share. A heavier DLSS model on a power-capped 3060 costs a measurable slice of frame time. That makes **model/preset choice an [EXTERNAL] quality-versus-fps lever** worth a small A/B.
- Under DLSS, render targets at internal resolution shrink VRAM use, but output-resolution buffers and textures do not shrink. Texture streaming, not render targets, is the likely VRAM pressure at 6 GB (inference; verify with a `QueryVideoMemoryInfo` hook or PIX memory view).

### Gaps
- I found no NVIDIA primary source on GA106-specific limiters (L2 size, power-versus-clock curve at 80 W). TechPowerUp lists L2 (3 MB for GA106 to my knowledge, *not verified in this pass*).
- No primary measurement of the transformer-versus-CNN DLSS cost in ms on a 3060 Laptop was found.
- Whether the i7-11800H platform links the GPU at PCIe 4.0 x16 and whether ReBAR is enabled on this laptop is unverified. It matters for demotion cost and upload heaps.

## Q5. External mods and injectors that changed rendering or memory behaviour in shipped games (case studies)

### Takeaway
Proven external wins cluster in five areas: latency and frame pacing (Special K Reflex injection, Latent Sync), DLSS model and DLL swaps (NVIDIA app override), present-mode and frame caps in translation layers (VKD3D-Proton), reported-VRAM caps for broken streamers (DXVK `maxDeviceMemory`, with mixed results), and D3D11-only texture caching (Special K). I found **no case study of an external tool improving D3D12 residency or streaming in a shipped game**. That would be novel work, and it is unproven.

### Cited Findings
- Special K: D3D11 texture cache to cut streaming cost (D3D11 only). Reflex injection for "DirectX 11 and 12." Latent Sync limiter. D3D12 caveat: changing buffer counts can crash engines. Early injection is required for advanced features, and "many D3D11/12 features do not work when a delayed injection is used." — [Special K FAQ](https://wiki.special-k.info/FAQ); [Special K SwapChain](https://wiki.special-k.info/SwapChain); [Special K Global](https://wiki.special-k.info/en/SpecialK/Global)
- DXVK `dxgi.maxDeviceMemory`/`maxSharedMemory` cap reported VRAM to fix games whose streamers misbehave with large VRAM. Results are mixed, and it reportedly is not enforced on DXVK's own allocator. — [DXVK issue #3867](https://github.com/doitsujin/dxvk/issues/3867); [NVIDIA forum](https://forums.developer.nvidia.com/t/vram-allocation-issues/239678)
- VKD3D-Proton: `no_upload_hvv` trades GPU perf for VRAM headroom. It forces present mode and frame rate. `pipeline_library_app_cache` stores SPIR-V plus the driver PSO blob for `ID3D12PipelineLibrary`. — [vkd3d-proton README](https://github.com/HansKristian-Work/vkd3d-proton)
- NVIDIA app DLSS override works per game or globally, without game patches. — [NVIDIA app DLSS overrides](https://www.nvidia.com/en-us/geforce/news/nvidia-app-update-dlss-overrides-and-more/)

### Inferences
Candidate external levers for this project, ranked by evidence (my synthesis):
1. **Measure first [EXTERNAL]**: hook `QueryVideoMemoryInfo` to log Budget and CurrentUsage, and watch for EvictAllocation and paging. It costs little and decides whether VRAM is actually the problem.
2. **Engine streaming config and data [EXTERNAL]**: the engine's own texture-pool and streaming options in the ini or gameoptions files are the safest lever, because the engine stays consistent.
3. **Budget spoofing [EXTERNAL, precedent DXVK, unproven on REDengine]**.
4. **Residency-priority override [EXTERNAL-PARTIAL, no precedent found]**.
5. **DLSS model and preset [EXTERNAL, proven]** and **frame cap plus Reflex [EXTERNAL, proven]** for "feel."
6. VRS injection, barrier rewriting and async-compute restructuring: not recommended from outside (high risk, no precedent found).

### Gaps
- ReShade addon API capabilities for D3D12 resource or residency interception were not researched in this pass.
- NVIDIA driver-profile flags (ReBAR whitelist per profile, readable in nvidiaProfileInspector) were not sourced.
- No sources found on Cyberpunk-specific VRAM or streaming mods with measured results. A Nexus/GitHub survey is a separate task.
