# REDengine 4 (Cyberpunk 2077, game 2.x / 2.5) engine internals reachable for deep performance modding

Scope note: PC, game 2.0+ (current 2.5, released 2026-10-22). 1.x-era items are labelled **[1.x]**. "Verified" means read in a primary or near-primary source (CDPR slides, SDK headers, official docs, release notes). Search-snippet-only items are flagged. Research date: 2026-11-25.

Most important primary source found: **Charles Tremblay (CDPR VP of Technology), "Anatomy of a frame in Cyberpunk 2077: Phantom Liberty", GDC 2024 slides (66 pages, public PDF)**: https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf. I extracted its text locally with pdftotext. It is the most detailed public description of the 2.0-era frame, job system, streaming, animation, physics, audio and render graph. It is cited as "[Anatomy slides]" below.

## Subsystem map: what is publicly known about each performance-relevant subsystem, and which knobs or hooks expose it?

### Takeaway
CDPR's own GDC 2024 deck shows that in 2.0/Phantom Liberty almost everything runs as a job: gameplay buckets, streaming, animation, PhysX, Wwise, and a parallel render graph. Workers scale well up to about 12, and resource deserialization and decompression run at the lowest job priority behind a throttle. These internals reach modders as engine config variables (ini or GameOptions), RTTI types (through CET, redscript and RED4ext), and raw function hooks (RED4ext Detours). There is no public symbol map of the job, streaming or render internals. Modding below the config layer means reverse engineering per patch.

### Cited Findings

**Frame structure and job system (2.0 / Phantom Liberty)**
- The frame is a fixed sequence of update buckets: `FrameBegin → EntityUpdateState → PreBucket → VehicleBucket → CharacterBucket → ObjectBucket → PostBucket → CameraUpdate → PlayerAim → PostPlayerAim → MappinsUpdate → PreRenderUpdate`. Finer phases include `EntityPreTick`, `EntityPreServiceEvents`, `PrePhysicsTick`, `PrePhysicsUpdateTransform`, `PhysicsFlushBufferedState`, `PhysicsExecuteAsyncQueries`, `PostPhysicsSyncResults`, `PostPhysicsUpdateTransform`, `AnimationUpdate`, `PostPhysicsTick`, `EntityPostTick` and `EntityPostServiceEvents`. — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- Job system principles: "Unshackle Main & Render Thread", "Everything should be a job", "No more custom thread", "Easy to build a job chain", "Thousands of jobs per frame". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- Threads: the main thread "only schedules beginning of frame and waits for completion" and "acts as a regular job worker while waiting". Job workers "scale well to up to 12". The other named thread categories are Async IO, Middlewares and Telemetry. — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- Methodology: numbers were taken on PC with an i9-13950HX and an RTX 4090 Laptop. "Number of Job Workers limited to 5" for the captures, and measurements came from "internal profiler code". This implies the worker count can be configured internally. — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- CPU frame time against job worker count (chart values, mapped in axis order): 5 workers 16.1 ms, 9 workers 11.9 ms, 12 workers 10.2 ms, 15 workers 10.4 ms, 18 workers 11.1 ms, 24 workers 11.6 ms. Past about 12 workers, frame time gets slightly worse. (The values-to-axis mapping is my reading of the extracted chart labels.) — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- Systems model: "World Systems" have a lifetime limited to the world. "Game System[s]" are available for the whole game process and are the "main method to register to frame update". Any system can register to any update group or bucket and is constrained to it by default, "however, it is possible to unshackle a system". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- Dedicated talk: David Block (Senior Engine Programmer), "The Job System in 'Cyberpunk 2077': Scaling Night City on the CPU", GDC 2024 (March 21). It covers the thread-based job system API, internals, "counters for dependencies", debugging and profiling, and composability. The recording is members-only. — [GDC Vault](https://gdcvault.com/play/1034296/The-Job-System-in-Cyberpunk); [GDC schedule](https://schedule.gdconf.com/session/the-job-system-in-cyberpunk-2077-scaling-night-city-on-the-cpu/899530)
- CDPR's retrospective: "Frame structure & Budgets were defined late" and "Refactoring to be scalable in production was painful". What went right was "Everything was multithreaded – Including gameplay & rendering". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- SDK exposure: RED4ext.SDK contains `include/RED4ext/JobQueue.hpp`, `JobQueue-inl.hpp` and `Detail/JobQueue.hpp`. No JobDispatcher or JobHandle headers were visible. — [RED4ext.SDK tree](https://api.github.com/repos/WopsS/RED4ext.SDK/git/trees/master?recursive=1)

**World streaming and sectors**
- `WorldStreaming` system is "Responsible for streaming 'sectors'". Its "Job Chain Kick start[s] as soon as we have camera position". `NodeStreaming` system streams node/actor/entity in and out and follows the WorldStreaming job graph. The `Entity` system does attach/detach and "Static and Dynamic spawning". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- Data model: `.streamingsector` files hold a node tree (meshes, entities, plus navigation, sound, collision and illumination data). Only 3 `.streamingblock` files gather more than 26,300 sectors, and each sector and its variants must be declared in a streamingblock. A sector loads when the player is inside its "extents". Each node also has its own streaming distance. Environment LOD switching is controlled by each world node's `forceAutoHideDistance`. — [RED wiki: .streamingsector](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators-theory/files-and-what-they-do/file-formats/the-whole-world-.streamingsector); [RED wiki: .streamingblock](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators-theory/files-and-what-they-do/file-formats/the-whole-world-.streamingsector/.streamingblock-sector-definitions-and-variants); [RED wiki: environment LOD](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators-theory/files-and-what-they-do/file-formats/the-whole-world-.streamingsector/environment-level-of-detail) (details from search excerpts of these pages)
- GDC 2023 talk: "Building Night City: The Technology of 'Cyberpunk 2077'" (Charles Tremblay) covers the prefab-based world hierarchy, "approaches for streaming different game systems", and memory/CPU management. Abstract only; no numbers are public. — [GDC Vault](https://gdcvault.com/play/1028981/Building-Night-City-The-Technology)
- Tooling: ArchiveXL can add world streaming content ("add and extend rather than replace"). RedHotTools can "Inspect game entities and world nodes". — [RED wiki: Core mods explained](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators/core-mods-explained); [RedHotTools](https://github.com/psiberx/cp2077-red-hot-tools)

**Resource loading, IO and decompression**
- "Deserialization & Decompression on Jobs – At the lowest job priority". "Throttle the amount of resource processed at any given time". "All render resources are created asynchronously". "No frame dependent job chain can wait on any resource streaming." — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- SDK exposure: `ResourceLoader.hpp`, `ResourceDepot.hpp`, `ResourcePath.hpp` and `ResourceReference.hpp`. — [RED4ext.SDK tree](https://api.github.com/repos/WopsS/RED4ext.SDK/git/trees/master?recursive=1)
- Compression: community tools (CP77Tools, WolvenKit) need the game's `bin\x64\oo2ext_7_win64.dll` (an Oodle runtime) to read archives. — [CP77Tools README](https://github.com/Hengle/CP77Tools); [ooz (open-source Kraken decompressor)](https://github.com/baconwaifu/ooz)

**Memory pools and allocators**
- SDK exposure: `Memory/Allocators.hpp`, `Memory/Pool.hpp`, `Memory/Pools.hpp` (about 128 KB of pool definitions), `Memory/Vault.hpp`, `SharedPtr` and `UniquePtr`. GPU-side: `GpuApi/D3D12MemAlloc.hpp`, `GpuApi/DeviceData.hpp`, `GpuApi/SwapChain.hpp`, `GpuApi/CommandListContext.hpp` and `GpuApi/Buffer.hpp`. — [RED4ext.SDK tree](https://api.github.com/repos/WopsS/RED4ext.SDK/git/trees/master?recursive=1)
- **[1.x]** The `memory_pool_budgets.csv` "fix" did nothing. CDPR said the file was a development leftover "not connected with the final version of the game", and it was removed in hotfix 1.05. ComputerBase measured no gains. — [GOG forum: Hotfix 1.05](https://gog.com/forum/cyberpunk_2077/hotfix_105); [PCGamesN](https://www.pcgamesn.com/cyberpunk-2077/config-file-fix); [eTeknix](https://eteknix.com/cdpr-cyberpunk-2077-pc-config-edit-did-nothing); [ComputerBase](https://www.computerbase.de/2020-12/cyberpunk-2077-ram-pool-optimizer/)

**Entity, gameplay, AI, crowd and traffic**
- `Vehicles System` updates all vehicles, suspension and NPC collision. `Puppet System` handles "Complex & simple NPC". Vehicles and NPCs "cannot communicate directly to another Entity"; the "Event System was the main communication method". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- In 2.0 the Crowd Density setting moved to the Graphics tab. Mod authors report that density/`SpawnLimit` increases "heavily impact CPU performance". Realistic Traffic Density recommends Medium/Low in-game crowd density and conflicts with other traffic/crowd `.archive` mods. (Nexus mod pages, search excerpts.) — [Night City Streets (Nexus 21129)](https://nexusmods.com/cyberpunk2077/mods/21129); [Realistic Traffic Density (Nexus 6457)](https://www.nexusmods.com/cyberpunk2077/mods/6457); [Steam thread on 2.0 crowd density](https://steamcommunity.com/app/1091500/discussions/0/3875967769026563108)
- SDK exposure: a large generated `Scripting/Natives/Generated/AI/` type set (AI events, action spots, behaviour-tree `CTreeNode*Definition` types). — [RED4ext.SDK tree](https://api.github.com/repos/WopsS/RED4ext.SDK/git/trees/master?recursive=1)

**Animation**
- Animation components register to the Animation System, which does a "Parallel update per bucket". It uses "Animation instancing for massive standing crowd". There is "No update if occluded (exception if closer than 5m of player)", a "Sleep mode for door / vehicles if no movement", and an "Animation Streaming of 40mb budget" covering "3k – 4k animations in game". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)

**Physics (PhysX)**
- "Physic system was built on top of PhysX". "PhysX tasks were adapted to be compatible with our job system". It manages collision streaming in and out, async queries and simulation. — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)

**Audio (Wwise)**
- Three layers. The Audio Game layer handles game–audio interaction and raycast "hedgehog". The Audio System layer double-buffers audio entities and turns events into sounds. In the Audio Engine layer, the "Wwise main processing loop [is] processed by job system – High Priority!" — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- CDPR audio talks: "Sounds of Night City: Audio Technology in 'Cyberpunk 2077'" (Colin Walder) covers dynamic reverb, sound loading and interactive music. At GDC 2024: "Mixing, Music, and Mods: Cyberpunk 2077 Audio Technical Pipelines" (Walder, Marano). — [GDC Vault](https://www.gdcvault.com/play/1029310/Sounds-of-Night-City-Audio); [Anatomy slides, final page](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)

**Rendering**
- Render Graph: "Breaking up the Monolithic Render Thread – Fully parallelized, using job system". "Multiple graphs for different use cases". It "Runs across threads at lower priority than game jobs" and "Fill[s] nicely the 'gap' in frame". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- RT Overdrive / path tracing: the 2023 launch used RTXDI and NVIDIA Real-Time Denoisers (NRD). The GDC 2024 NVIDIA/CDPR session covers ReSTIR GI, radiance caching and DLSS Ray Reconstruction. — [NVIDIA launch article](https://www.nvidia.com/en-us/geforce/news/cyberpunk-2077-ray-tracing-overdrive-update-launches-april-11.md); [NVIDIA On-Demand GDC24 session](https://www.nvidia.cn/on-demand/session/gdc24-gdc1002)
- GPU profiling: Chips and Cheese profiled path tracing. On an RX 6900 XT, Jig Jig Street ran at about 5.5 FPS, dominated by one large ray-tracing dispatch with low occupancy and heavy vector-register use; the same call took about 26 ms on an Ada GPU. — [Chips and Cheese](https://chipsandcheese.com/2023/05/07/cyberpunk-2077s-path-tracing-update/)
- Patch 2.5 (2026-10-22) adds DLSS 4.5 and "numerous performance optimisations" including RT improvements, plus cross-platform/console mod support. — [TwistedVoxel](https://twistedvoxel.com/cyberpunk-2077-update-2-5/); [MP1st](https://mp1st.com/news/cyberpunk-2077-edgerunners-2-update-version-2-5-new-features-and-patch-notes-revealed)
- SDK exposure: `Rendering/RenderProxy.hpp`, `RenderObject.hpp`, `RenderResource.hpp` and the `GpuApi/*` headers listed above. — [RED4ext.SDK tree](https://api.github.com/repos/WopsS/RED4ext.SDK/git/trees/master?recursive=1)

**UI (ink)**
- "User Interface in 'Cyberpunk 2077': Challenges and Optimizations" (Arkadiusz Antonik, GDC Showcase 2023). The UI technology was built from scratch and optimized to support "thousands of independent UI instances around Night City", with pipelines to keep the UI within performance budgets. Abstract only. — [GDC Vault](https://gdcvault.com/play/1034160/User-Interface-in-Cyberpunk-2077)
- Tooling: RedHotTools can "Inspect ink layers and widgets". Codeware exposes UI widget building. — [RedHotTools](https://github.com/psiberx/cp2077-red-hot-tools); [Core mods explained](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators/core-mods-explained)

**Scripting VM**
- redscript compiles `.reds` into the binary the game's script runtime reads (`r6/cache/final.redscripts.modded`). It can import native types and functions registered by RED4ext plugins. CET is "a Lua wrapper" reaching anything exposed through RTTI, scripted or native. — [Core mods explained](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators/core-mods-explained)
- RED4ext 1.24.0 added writing modded scripts "to a separate cache file, preserving the original cache file". — [RED4ext releases](https://api.github.com/repos/wopss/RED4ext/releases?per_page=30)

### Inferences
- The `ResourceLoaderThrottler/*` GameOptions almost certainly parameterize the throttle the slides describe ("Throttle the amount of resource processed at any given time"). Because decompression runs at the lowest job priority, raising throttle limits trades pop-in for CPU contention with gameplay and render-graph jobs. On CPUs with fewer than about 12 effective workers, that contention is the likely source of stutter. This should be A/B tested, not assumed.
- Since the main thread is just a scheduler and worker, "main-thread bound" in the classic sense mostly does not apply. CPU-bound frames are bounded by the critical path of the bucket job chains (Vehicle → Character → Object → physics → animation). Crowd and traffic density therefore cost CPU roughly linearly through the Puppet and Vehicle systems, which is consistent with mod authors' reports.
- Animation's "no update if occluded" rule ties occlusion quality (`Occlusion/*` options) to CPU cost as well as GPU cost.
- The internal ability to limit worker count, used for the slides, suggests a hidden config knob, possibly a `JobSystem`-like ini or GameOptions entry. Grep the 1537-option dump and the exe strings for "Worker" or "Job". Unverified.

### Gaps
- No public, non-paywalled content from David Block's job-system talk was found beyond the abstract (fibers vs threads, priorities, counter API).
- No public symbol names or addresses were found for WorldStreaming, NodeStreaming or the render-graph internals in the SDK. They appear to be unreversed, or at least not in the SDK.
- I could not confirm from a primary source that archives use Oodle Kraken specifically, as opposed to another Oodle codec. Only the dependency on `oo2ext_7_win64.dll` is verified.
- There are no public CPU cost figures for ink, crowds or traffic per entity.

## What does the RED4ext SDK expose, and what are its limits and stability risks across patches?

### Takeaway
RED4ext is a plugin loader. RED4ext.SDK, a header-only C++20 library, provides reversed engine types (RTTI, scripting, memory, resources, GpuApi, JobQueue), a minimal Detours-backed hooking API (`Attach` and `Detach`), game-state callbacks, and two address schemes. One uses fixed offsets (`RelocFunc`); the other uses hash-resolved "universal" relocations (`UniversalRelocFunc`), resolved by RED4ext's per-patch address database. Since RED4ext 1.23 (2.12 era), hash-based plugins can survive patches without recompiling, provided the loader ships updated addresses and the hooked function's signature and semantics did not change.

### Cited Findings
- RED4ext "is the loader, it only takes care of managing plugins". Developers should "add only RED4ext.SDK" to their project. — [RED4ext GitHub](https://github.com/wopss/RED4ext)
- The SDK can be used header-only (include `include/RED4ext`, C++20) or as a static library (`RED4EXT_STATIC_LIB`). Build requirements are VS2022 and CMake 3.23 or newer. MIT licensed. — [RED4ext.SDK GitHub](https://github.com/WopsS/RED4ext.SDK)
- Hooking API (`RED4ext::v1::Hooking`): `bool (*Attach)(PluginHandle aHandle, void* aTarget, void* aDetour, void** aOriginal)` returns a trampoline through `aOriginal`. `bool (*Detach)(PluginHandle aHandle, void* aTarget)` detaches "all hooks at the target". There are no other hooking functions. — [Api/v1/Hooking.hpp](https://raw.githubusercontent.com/WopsS/RED4ext.SDK/master/include/RED4ext/Api/v1/Hooking.hpp)
- RED4ext 1.30.0 (2026-03-09): "Improve the thread suspending code in detour transactions". This confirms Detours-style transactions that suspend threads during attach. — [RED4ext releases](https://api.github.com/repos/wopss/RED4ext/releases?per_page=30)
- Relocation (`Relocation.hpp`): `RelocFunc<T>`, `RelocPtr<T>` and `RelocVtbl` are "offset + image base" via `RelocBase::GetImageBase()`. `UniversalRelocFunc<T>`, `UniversalRelocPtr<T>` and `UniversalRelocVtbl` take a `uint32_t` hash and call `UniversalRelocBase::Resolve(uint32_t aHash)`, which uses a resolver function obtained from the RED4ext module. On failure it shows an error and terminates the process. Hashes live in `include/RED4ext/Detail/AddressHashes.hpp`. — [Relocation.hpp](https://raw.githubusercontent.com/WopsS/RED4ext.SDK/master/include/RED4ext/Relocation.hpp); [SDK tree](https://api.github.com/repos/WopsS/RED4ext.SDK/git/trees/master?recursive=1)
- RED4ext 1.23.0 (2024-02-29) introduced `UniversalReloc<Ptr,Func,Vtbl>`: "Implement support for universal game patches, eliminating the need for frequent updates". Developers should "adjust your plugin's runtime to `RED4EXT_RUNTIME_INDEPENDENT`." — [RED4ext releases](https://api.github.com/repos/wopss/RED4ext/releases?per_page=30)
- Plugin contract. `Supports()` returns the API version (`RED4EXT_API_VERSION_LATEST`). `Query()` fills `PluginInfo` (name, author, version, `runtime`, `sdk`) and "must not perform any setup work". `runtime = RED4EXT_RUNTIME_LATEST` (recommended) or `RED4EXT_RUNTIME_INDEPENDENT`. "A plugin with a specific runtime (e.g., 1.21) loads only on that game version." `Main(..., EMainReason::Load ...)` is where you attach hooks, register RTTI types and add states, but "Memory is not initialized yet". — [RED4ext docs (llms-full)](https://docs.red4ext.com/llms-full.txt)
- Game states. Custom states have `OnEnter`, `OnUpdate` and `OnExit`; `OnUpdate` "runs every frame" until it returns true. They are registered via `aSdk->gameStates->Add(aHandle, RED4ext::EGameStateType::BaseInitialization, &state)`. `RunningState` is special: only the game's own return value matters. Callbacks receive `CGameApplication*`. — [RED4ext docs](https://docs.red4ext.com/llms-full.txt)
- RTTI and scripting. Native functions use the signature `(IScriptable* aContext, CStackFrame* aFrame, T* aOut, int64_t)` with `RED4ext::GetParameter`. Registration is via `CClassFunction::Create`, `AddParam`, `SetReturnType` and `RegisterFunction`. `RTTIRegistrator::Add(RegisterTypes, PostRegisterTypes)` adds hooks. RedLib macros include `RTTI_DEFINE_CLASS`, `RTTI_METHOD` and `RTTI_GETTER`. Native classes must be declared in redscript with `native`. — [RED4ext docs](https://docs.red4ext.com/llms-full.txt)
- SDK header surface (non-generated) includes: `GameEngine.hpp` (CGameEngine), `JobQueue.hpp`, `Memory/*`, `ResourceLoader/Depot/Path`, `Rendering/RenderProxy|RenderObject|RenderResource`, `GpuApi/*` (D3D12MemAlloc, SwapChain, CommandListContext), `Scripting/IScriptable|Functions|CProperty`, `Hashing/CRC|FNV1a|Murmur3`, and `Api/v1/{Hooking,Sdk,GameStates,Logger,Scripts,Runtime,PluginInfo}`. — [SDK tree](https://api.github.com/repos/WopsS/RED4ext.SDK/git/trees/master?recursive=1)
- Patch cadence and breakage history:
  - 1.22.0: patch 2.11
  - 1.23.1: fixed loading on pre-2.12
  - 1.24.2: "Fix main's function address for 2.12a"
  - 1.25.1: "Fix addresses for 2.13"
  - 1.26.0: 2.2
  - 1.27.0: 2.21
  - 1.28.0: 2.3
  - 1.29.0: 2.31
  - 1.30.0: "Remove the maximum SDK version check"
  - 1.31.0 (2026-10-24): "The minimum supported game version is now patch 2.5"
  - 1.31.1 (2026-11-11): fixed redscript compiler args

  Sources: [RED4ext releases](https://api.github.com/repos/wopss/RED4ext/releases?per_page=30)
- The RED wiki warns that core mods are "prone to breaking whenever CDPR changes their API" and recommends disabling auto-update. — [Core mods explained](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators/core-mods-explained)
- Related RTTI tooling exists: rayshader/RED4.RTTIDumper (repo found; contents not reviewed). — [GitHub](https://github.com/rayshader/RED4.RTTIDumper)

### Inferences
- **Stability ladder** (most to least patch-robust):
  1. RTTI-level access: calling or overriding scripted or native functions by name via CET, redscript or `CRTTISystem` lookups. Names rarely change.
  2. UniversalReloc hash-addressed engine functions. These survive if RED4ext ships new address data. A changed signature or inlining breaks silently or crashes.
  3. Raw offsets or signature scans. These break on most patches.

  Engine internals such as streaming and job internals are only reachable at tiers 2–3, and only if the function is in the SDK's `AddressHashes.hpp`. Otherwise the modder must find it themselves, with no RED4ext-maintained hash.
- `Detach` removes "all hooks at the target", and hooking is transaction-based with thread suspension. Hot-path hooks are safe to install at Load but add a trampoline indirection per call. Avoid hooking per-entity or per-job functions called thousands of times per frame.
- Since 2.5 enabled cross-platform/console mods, CDPR seems to be formalizing the mod surface. Anything outside REDmod, archive and script content is likely to stay PC-only and unofficial.

### Gaps
- I did not find documentation of how RED4ext's address database is generated or distributed per patch (file name and format). The SDK only shows that `Resolve()` delegates to the RED4ext module.
- The count and coverage of hashes in `AddressHashes.hpp` is unknown: which engine subsystems such as streaming, render or job functions have universal addresses.
- No official statement on whether `RED4EXT_RUNTIME_INDEPENDENT` plugins are guaranteed to load on a new patch before RED4ext updates.

## What is publicly known about the job system, world streaming, resource loader threads and memory budgets, and what do community investigations say helps or hurts?

### Takeaway
CDPR's GDC 2024 material is the authoritative public account. A counter-based job system with thousands of jobs per frame scales to about 12 workers. Sector streaming is kicked off from the camera position each frame. Resource decompression and deserialization sit at the lowest priority behind a throttle, and render resources are created asynchronously. Community "streaming" tuning is almost entirely ini or GameOptions work (Ultra+, Not So Good Draw Distance, user.ini stutter tweaks). Its evidence is mostly anecdotal, and the most famous 1.x memory tweak (`memory_pool_budgets.csv`) was proven placebo.

### Cited Findings
- Job system, worker scaling and resource-streaming facts: see the subsystem map above. — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf); [GDC Vault job system talk](https://gdcvault.com/play/1034296/The-Job-System-in-Cyberpunk)
- Patch 2.11 (2024-01-31) added Gameplay → Performance → "Hybrid CPU Utilization" with two values. "Auto" leaves scheduling to the OS. "Prioritize P-Cores" restricts the game to P-cores. — [TechPowerUp](https://www.techpowerup.com/318549/cyberpunk-2077-patch-2-11-adds-hybrid-cpu-utilization-setting-on-pc?cp=1); [Tom's Hardware via Yahoo](https://tech.yahoo.com/general/articles/cyberpunk-2077-adds-core-prioritization-214859381.html)
- Results for "Prioritize P-Cores" were mixed. HotHardware saw stutter and recommended Auto. Beebom saw some stutter but a small FPS gain on an i7-14700HX. — [HotHardware](https://hothardware.com/news/cyberpunk-2077-patch-211); [Beebom](https://beebom.com/cyberpunk-2077-2-11-patch-intel-cpu-prioritize-p-cores-setting/amp/)
- **[1.x]** The AMD SMT thread-count hex edit was reported as up to about 23% faster in some CPU-bound cases. Other testing found it often reduced performance. (Search excerpts.) — [PC Gamer](https://www.pcgamer.com/uk/get-a-23-percent-performance-boost-in-cyberpunk-2077-on-amd-cpus); [Tom's Hardware](https://www.tomshardware.com/news/cyberpunk-2077-amd-ryzen-performance-bug-fix-testing); [HotHardware](https://hothardware.com/news/cyberpunk-2077-smt-cpu-tweak)
- **[1.x]** `memory_pool_budgets.csv` had no effect. CDPR called it a dev leftover and removed it in 1.05. — [GOG forum Hotfix 1.05](https://gog.com/forum/cyberpunk_2077/hotfix_105); [PCGamesN](https://www.pcgamesn.com/cyberpunk-2077/config-file-fix)
- Ultra+ (sammilucia):
  - Ultra+ ini files go in `Cyberpunk 2077\engine\config\platform\pc\`. The mod "configures VRAM and frame timing for more reliable/smoother streaming".
  - It removed some streaming/distance settings that "may unintentionally override Not So Good Draw Distance", which "may be triggering LOD issues".
  - It is CET-based (`bin/x64/plugins/cyber_engine_tweaks/mods/UltraPlus`), with a goal to "Change modes in real-time".
  - v5.5.0 was "the last version that is open source".
  - Open to-dos: BVH distance tiers (Low 1000 / Med 2000 / High 3000 / Insane 5000) and raising the light batch size to 512+ to fix PTNext flicker.

  Sources: [Nexus 10490](https://www.nexusmods.com/cyberpunk2077/mods/10490); [GitHub sammilucia/cyberpunk-ultra-plus](https://github.com/sammilucia/cyberpunk-ultra-plus)
- Ultra+ was reported to improve path-tracing performance "by up to 40%" (press report of the author's claim). — [DSOGaming](https://www.dsogaming.com/pc-performance-analyses/this-cyberpunk-2077-mod-can-improve-path-tracing-performance-by-up-to-40/)
- Community ini guidance (Nexus, anecdotal):
  - Split tweaks into separate ini files per section, because the game can ignore settings "when too many are stacked in one file".
  - A user.ini that makes object streaming "slower" to reduce stutter.
  - Enable the in-game "slow HDD mode" even on SSD to reduce stutter.
  - `[Streaming/Culling]` edits are mentioned with `ForceSSDMode = 1`; I only saw this in a search excerpt.

  Sources: [Nexus 5927](https://www.nexusmods.com/cyberpunk2077/mods/5927/); [Nexus 6500](https://www.nexusmods.com/cyberpunk2077/mods/6500); [Nexus 193 posts](https://www.nexusmods.com/cyberpunk2077/mods/193?tab=posts)

### Inferences
- The slides' scaling curve (best around 12 workers, with regression at 18–24) suggests that on high-core-count CPUs, extra workers add contention rather than speed. A RED4ext experiment capping the worker count, or pinning workers away from SMT siblings or E-cores, is a plausible but unproven win. The 2.11 P-core option is CDPR's own coarse version of this, and its stutter reports show the risk.
- "Slow HDD mode helps stutter even on SSD" fits the slide design. Slowing or throttling streaming reduces bursts of lowest-priority decompression jobs competing with frame jobs. The trade is more pop-in. This mechanism is plausible but not demonstrated in any source.
- Changes to the sector/node streaming distances (`forceAutoHideDistance`, per-node streaming distance, NSGDD) shift CPU cost into NodeStreaming and Entity attach/detach. The cost lands in the bucket chain, not only on the GPU.

### Gaps
- I found no controlled community benchmark of specific `Streaming/*` or `ResourceLoaderThrottler/*` values on 2.x.
- No public description of streaming memory budgets on 2.x beyond the 40 MB animation-streaming budget. A VRAM budget system is implied by Ultra+'s "VRAM config" but not documented.
- No public data on resource loader thread count, the "Async IO" thread design, or whether DirectStorage is used. I found no source either way.

## How expensive is script execution per frame, and which profiling tools exist for script and mod overhead?

### Takeaway
There are no published, controlled measurements of redscript, CET Lua or Codeware per-frame overhead on 2.x. The only guidance is qualitative: CET's docs warn that `onUpdate` runs continuously and give Lua hygiene tips, and Observe is preferred over Override. CDPR used an internal profiler that is not public, and no public Tracy, Optick or Superluminal integration for CP2077 mods was found. GPU-side work can be profiled externally with Nsight Graphics or RGP-style tools, as done for RT Overdrive.

### Cited Findings
- CET `onUpdate`: "Use this event with caution, as it is triggered continuously once the game is launched" and "it is best practice to only run your code when needed" (it suggests Observers). `onDraw` "gets triggered on every frame". — [CET wiki (llms-full)](https://wiki.redmodding.org/cyber-engine-tweaks/llms-full.txt)
- CET Lua good practices: early returns, define strings outside loops, avoid regex, cache globals in locals. String handling "can be the difference between a brief stutter and a complete freeze." For Cron, define callbacks outside the call; otherwise "This can have a noticable performance impact." — [CET wiki](https://wiki.redmodding.org/cyber-engine-tweaks/llms-full.txt)
- CET `Observe()` is an alias of `ObserveBefore()`. "It is generally advisable to use `Observe` whenever possible, and only use `Override` when absolutely necessary." — [CET wiki](https://wiki.redmodding.org/cyber-engine-tweaks/llms-full.txt)
- redscript output is consumed by the game's own script runtime (`final.redscripts.modded`). — [Core mods explained](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators/core-mods-explained)
- RED4ext custom game-state `OnUpdate` "runs every frame". — [RED4ext docs](https://docs.red4ext.com/llms-full.txt)
- CDPR measured frames with "internal profiler code" and "custom made" job-chain visualization. — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- RedHotTools offers hot reload and entity, node and ink inspection, but no profiling features are listed. — [RedHotTools](https://github.com/psiberx/cp2077-red-hot-tools)
- External GPU profiling: a guide walks through Nsight Graphics on CP2077 RT Overdrive (RTX 4090, Ray Reconstruction). Chips and Cheese published per-dispatch path-tracing analysis. — [Wccftech Nsight guide](https://wccftech.com/how-to/how-to-profile-modern-pc-games-with-nvidia-nsight-graphics/); [Chips and Cheese](https://chipsandcheese.com/2023/05/07/cyberpunk-2077s-path-tracing-update/)
- Search for an overhead benchmark of CET, redscript or Codeware found none. One anecdotal Nexus report: a tweak mod gave "+1" average FPS but "+25" minimum FPS. — [Nexus 7330 posts](https://www.nexusmods.com/cyberpunk2077/mods/7330?tab=posts)

### Inferences
- redscript produces the same bytecode format the vanilla game runs, so a redscript mod's cost is roughly the cost of the extra script calls it adds; there is no separate runtime. Cost goes up when you wrap hot functions (per-NPC ticks, per-frame UI updates) or add `@wrapMethod` chains. CET `Observe` adds a crossing into Lua on each call of the observed function, likely costlier per call than a redscript wrap. For hot paths, prefer redscript or native RED4ext.
- **Practical script/mod profiling recipe** (unverified tools, derived from available pieces):
  1. Run the built-in benchmark A/B with and without the mod. This repo has a `cp2077-autobench` skill for that.
  2. Use ETW/WPA or Superluminal sampling on the stock exe. Sampling needs no integration, but there are no public PDBs, so you get exe offsets plus Lua or RED4ext DLL symbols.
  3. Add a RED4ext plugin that wraps suspected hooks with QueryPerformanceCounter or Tracy zones in your own DLL.
  4. Use PresentMon for frame-time and present-pacing metrics.

  These are standard techniques, not documented CP2077-specific tools.
- Since the main thread is a worker and the buckets are parallel job chains, script work that runs inside a bucket (for example, `CharacterBucket` puppet logic) lengthens the critical path only if it is on that chain. Per-frame cost must be measured as change in CPU frame time, not as raw script milliseconds.

### Gaps
- No published numbers for redscript VM per-call cost, CET Observe overhead, or the ink update cost per widget.
- No public Tracy, Optick or Superluminal integration plugin for CP2077 was found. If one exists, it is likely in a Discord rather than on GitHub or Nexus.
- No public PIX capture write-up of CP2077 2.x was found (only Nsight and Chips and Cheese analyses).

## Are there native plugins that change engine behaviour for performance or rendering, and what did they learn?

### Takeaway
Rendering and upscaler changes come almost entirely from DLL-proxy injection, not RED4ext. Examples are Nukem's dlssg-to-fsr3, DLSS Enabler, OptiScaler and ReShade/RenoDX. These sit at the DXGI/D3D12/NGX boundary and survive game patches well because they do not touch game code. Engine-side performance changes come from CET or ini option tuning (Ultra+, CET's legacy patches) and from CDPR's own settings (Hybrid CPU Utilization). I found no public RED4ext plugin that changes job scheduling, streaming or LOD internals. That is an open niche, and a risky one.

### Cited Findings
- dlssg-to-fsr3 (Nukem) lets games with DLSS 3 Frame Generation use AMD FSR 3 frame interpolation, enabling FG on RTX 20/30. "DLSS Enabler 2077 Edition" bundles it, installs DLLs in `bin/x64` (proxy `dxgi.dll`; uninstall by renaming to `d3d12.dll`), and on AMD/Intel needs `nvapi64-proxy.dll`. — [Nexus 14726](https://www.nexusmods.com/cyberpunk2077/mods/14726); [PC Gamer](https://pcgamer.com/well-that-didnt-take-long-fsr-3-mod-released-that-replaces-dlss-3-frame-gen-in-any-game)
- OptiScaler adds FSR 4 (and other upscalers, frame-gen options and Anti-Lag 2) to DLSS-supporting games including CP2077. It was reported to let an RX 9070 XT run 1440p path tracing. — [Tom's Hardware](https://www.tomshardware.com/pc-components/gpus/optiscaler-mod-adds-amd-fsr-4-support-to-dlss-supporting-games); [Notebookcheck](https://www.notebookcheck.net/OptiScaler-mod-brings-FSR4-to-any-game-that-supports-DLSS2-XeSS.976952.0.html)
- ReshadeBridge is a RED4ext plugin bridging ReShade's addon API with redscript. Preset switching works; other features are "implemented but not tested". — [Nexus 31007](https://www.nexusmods.com/cyberpunk2077/mods/31007)
- ReShade depth access in CP2077 needs "copy depth buffer before clear operations" (D3D12 tab). Depth-buffer selection jumps with FSR, DLSS or Frame Gen in some events. — [ReShade forum](https://reshade.me/forum/suggestions/9689-depth-buffer-additional-filter-based-on-the-number-of-draw-calls?rCH=2); [Nexus 829](https://www.nexusmods.com/cyberpunk2077/mods/829)
- RenoDX (clshortfuse) maintains a list of shader-replacement HDR/tonemap mods. Whether CP2077 has an entry was not verified. — [RenoDX wiki mods](https://github.com/clshortfuse/renodx/wiki/mods)
- CET's current engine patches are `patches.disable_antialiasing`, `patches.disable_async_compute` ("can increase performance on older hardware"), `patches.disable_boundary_teleport`, `patches.disable_vignette` and `patches.disable_win7_vsync`. Deprecated: `disable_intro_movies`, `skip_start_menu`, `minimap_flicker`. — [CET wiki](https://wiki.redmodding.org/cyber-engine-tweaks/llms-full.txt)
- **[1.x]** CET originated as "PerformanceOverhaulCyberpunk" and once shipped an "AMD SMT" option "enabling all cores". — [Gamepressure CET listing](https://www.gamepressure.com/download/cyberpunk-2077-cyberenginetweaks-performanceoverhaulcyberpunk-v1/ze12c44)
- Hybrid CPU Utilization (patch 2.11) is CDPR's own thread-affinity feature. Its mixed results (stutter in some tests) are the closest public data point on P/E-core affinity in this engine. — [HotHardware](https://hothardware.com/news/cyberpunk-2077-patch-211); [Beebom](https://beebom.com/cyberpunk-2077-2-11-patch-intel-cpu-prioritize-p-cores-setting/amp/)
- A rendering-level native project exists: the "cyberpunk-vr-port" repo. Its contents and hooking approach were not reviewed. — [GitHub dariulone/cyberpunk-vr-port](https://github.com/dariulone/cyberpunk-vr-port)
- Crowd and traffic "performance" mods work through archive or ini data, not native code. "Alternate Crowd Behavior" claims to tweak crowd generation to improve performance (claim only). — [Nexus 3955](https://www.nexusmods.com/cyberpunk2077/mods/3955) (search excerpt)

### Inferences
- **Lesson from the upscaler and frame-gen ecosystem:** hooking at the API boundary (DXGI, D3D12, NGX, Streamline) is far more patch-robust than hooking engine code. Sandevistan's rendering and frame-pacing features should prefer that layer, e.g. a frame limiter or Reflex-style pacing via a DXGI/Present hook. Engine-code hooks should be reserved for things only reachable there.
- A thread-affinity or worker-count plugin is feasible. You could hook thread creation and CPU-set calls at startup in RED4ext's `Load` (`SetThreadSelectedCpuSets`/`SetThreadAffinityMask` on the job workers). The 2.11 stutter reports suggest that naive P-core pinning causes stalls, likely when Async IO, middleware or Wwise threads, or the high-priority Wwise job, lose cores. Any such plugin should leave non-worker threads unrestricted. This is speculation and needs benchmarking.
- For PSO and shader caching, no RED4ext plugin was found. Driver-level caches (NVIDIA or AMD shader-cache size) are the realistic knob.

### Gaps
- No public write-up found of a RED4ext plugin that modifies LOD selection, streaming, job scheduling or PSO caching. Discord-only projects may exist.
- The internals of PureDark's 1.x/2.0-era paid FG/DLSS mods are not public.
- No source found on whether CP2077 uses NVIDIA Streamline (sl.interposer) on 2.5. This matters for how upscaler injection works post-DLSS 4.5.

## Which engine behaviours are configurable live (GameOptions), only at startup (ini), or hard-coded?

### Takeaway
Three tiers exist, but no authoritative per-option list of live versus startup behaviour is public.
- **Live:** user settings and the many `GameOptions` (CVar-like) entries that CET can set at runtime. Ultra+ switches modes in real time this way.
- **Startup:** `engine/config/platform/pc/*.ini` overrides, read at boot, plus things fixed at init like job worker counts and thread creation.
- **Hard-coded:** the frame bucket structure, job priorities (decompression lowest, Wwise high, render graph below game jobs), the animation occlusion rule (5 m) and similar policies. These need RED4ext hooks or binary patching.

Each option has to be classified empirically with set → measure → restart tests.

### Cited Findings
- CET can dump "all options and their default values" to the log (`developer.dump_game_options`). — [CET wiki](https://wiki.redmodding.org/cyber-engine-tweaks/llms-full.txt)
- Ultra+ applies settings through a CET Lua mod with the goal to "Change modes in real-time". Its unchecked to-do "Enable RTPT option (including changing the engine's ray tracing mode in real-time)" suggests that switching RT/PT mode live is non-trivial. — [GitHub sammilucia/cyberpunk-ultra-plus](https://github.com/sammilucia/cyberpunk-ultra-plus)
- Ultra+ ini files go in `engine\config\platform\pc\`. Community advice is to split ini tweaks by section because overloaded files may be ignored (anecdotal). — [Nexus 10490](https://www.nexusmods.com/cyberpunk2077/mods/10490); [Nexus 5927](https://www.nexusmods.com/cyberpunk2077/mods/5927/)
- TweakDB is a separate data layer from engine options. CET Tweak Browser edits are live but "do not persist across game restarts" because TweakDB is rebuilt at runtime. `SetFlat` updates immediately; `SetFlatNoUpdate` requires `Update`. "some values can only be change[d] very early during the loading process" (use `onTweak`). TweakXL provides persistent edits. — [CET wiki](https://wiki.redmodding.org/cyber-engine-tweaks/llms-full.txt); [Core mods explained](https://wiki.redmodding.org/cyberpunk-2077-modding/for-mod-creators/core-mods-explained)
- RED4ext's `Load` phase runs before game memory is initialized, so it is the place for startup-only hooks such as thread creation. Per-frame logic can live in a custom game state's `OnUpdate`. — [RED4ext docs](https://docs.red4ext.com/llms-full.txt)
- Hard-coded policies described by CDPR: decompression and deserialization at "lowest job priority"; the Wwise loop at "High Priority"; the render graph "at lower priority than game jobs"; animation "No update if occluded (exception if closer than 5m of player)"; a 40 MB animation streaming budget; "No frame dependent job chain can wait on any resource streaming". — [Anatomy slides](https://media.gdcvault.com/gdc2024/Slides/GDC+slide+presentations/Tremblay_Charles_Anatomy_of_a.pdf)
- 2.0 moved Crowd Density to the Graphics tab. Whether it applies live on 2.x was not established. — [Night City Streets (Nexus 21129)](https://nexusmods.com/cyberpunk2077/mods/21129)

### Inferences
- **Test protocol for each of the 1537 dumped options:**
  1. Run `GameOptions.Set`, then read it back.
  2. Check for an observable change: a benchmark delta, or a visible change such as a debug view or LOD.
  3. Try again after a save reload, then after a restart.
  4. Compare against the same value placed in `platform/pc/*.ini`.

  This yields "live", "on world reload" (likely for Streaming, Crowd and Traffic systems initialized per world, since CDPR's "World Systems" have world-limited lifetime) and "boot-only" tiers.
- Options under `Developer/FeatureToggles` and the RT/PT mode switches are the most likely to be read only at init or at render-graph rebuild. The Ultra+ to-do hints at this.
- Values that look like budgets or limits (ResourceLoaderThrottler, Streaming) may be read each frame by the throttle, which would make them live. That cannot be verified from public sources and should be tested.

### Gaps
- No public, authoritative list of which GameOptions are live versus restart-only on 2.x. CET's GameOptions API page was not reachable (404 at the expected URL), and the official CET docs excerpt I could read did not cover it.
- Not established whether the internal "job workers" count CDPR used in its measurements is exposed as an option or ini key on retail builds.
- No information on whether 2.5's console and cross-platform mod support changed ini override loading or GameOptions behaviour on PC.
