# How Rockstar ran GTA open worlds on tiny hardware, and what transfers to CP2077 2.5

Context: RTX 3060 Laptop 6 GB, i7-11800H, 3440x1440, stock ~80 W. Goal: high settings plus good crowd density, smooth. Researched 2026-11-26.

**Source tags**
- **[P]** Primary: a developer statement, an official Rockstar/NVIDIA document, or a frame capture by an engineer.
- **[S]** Secondary: press summaries of developer posts, community wikis.
- **[F]** File-format documentation from open tools (CodeWalker, MTA wiki). These are reverse-engineered *data layouts*, not leaked code.
- **[local]** Checked on this machine's 2.5 install, with WolvenKit CLI 9.1.1 and `data/gameoptions-2.5.txt`.

**Sources deliberately not used:** leaked Rockstar source, and the DMCA'd re3/reVC/reSA decompilations.

Eurogamer/Digital Foundry and gtamods.com refused automated fetches. DF findings below therefore come through press summaries and are marked [S].

---

## 0. One-paragraph answer

Rockstar's trick was never one clever renderer. It was **hard memory budgets with graceful degradation everywhere**:
- Only what is near the player is loaded at full detail. Everything else is a coarser LOD that is always resident.
- **Variety** (unique models) is capped by memory. **Count** (how many peds and cars) is capped separately and kept high.
- Expensive simulation and effects are distance-limited: no physics past 20 m, a 128x128 reflection cubemap, a 240x120 water reflection.
- Distant city life is faked with cheap instanced sprites: 32x32 light quads, two headlight dots per far car.
- When streaming loses the race, the game shows lower LOD instead of stalling. If that still fails, it changes the *game* (drag on cars, map layout) so the player can't outrun it.

CP2077 2.5 already has most of this machinery:
- Sector LOD levels L0–L6
- 8,534 `_proxy` meshes
- A generated distant-lights resource with ~119k lights
- AI tick-rate LODs
- Frustum-aware crowd spawning
- Velocity-aware streaming culling

The external-modder levers are therefore mostly **budgets and distances in data tables and GameOptions**. They are not new systems. The system-level ideas, such as a memory-feedback population governor, a new impostor tier, or a new light renderer, need engine work: RED4ext reverse engineering at minimum, effectively engine source.

---

## 1. Streaming

### 1.1 GTA III / VC / SA (PS2: 32 MB RAM, 4 MB VRAM, DVD)

**Cited findings**
- Whole-map residency was impossible. "There was no way we could fit the whole map of GTA 3 in PS2 memory." Streaming was "the hardest technical challenge". — Obbe Vermeij (Rockstar technical director 1995–2009), quoted by 80.lv, 26 Apr 2024, [tweet](https://twitter.com/ObbeVermeij/status/1783484201171321148) **[S quoting P]**
- **Seek-aware disc layout.**
  - Load speed depended on disc distance: "Models that are close together are loaded quickly but models that are far away are slow."
  - Adam Fowler reordered models on disc so that world-neighbours were also disc-neighbours, and **repeated common files** (duplication to avoid seeks).
  - Sources: Vermeij blog post "Streaming", 9 Nov 2023 (blog taken down; preserved in a [gist](https://gist.github.com/WillPresley/d57d48b3d5f7f7b4bde4a2a3547c7de6)) **[P via archive copy]**; [80.lv](https://80.lv/articles/gta-3-developer-explained-why-he-had-to-slow-players-down/) **[S]**
- **Losing the race → slow the player.**
  - When the player outran streaming, "the world just wasn't there yet", and older, scratched discs made it worse.
  - In problem zones, vehicle air drag was raised by "Maybe 5 or 10%" ("hardly noticeable but it helped").
  - Artists also changed Portland's long straight so players couldn't build up speed.
  - Source: Vermeij, same gist and 80.lv. **[P/S]**
- **Defragmentation.** Load/unload fragmented memory, so Fowler's code moved models around, "tricky as models sometimes had to be moved while they could be rendered". — 80.lv **[S quoting P]**
- **Map design as a streaming tool.** SA was briefly planned as three separate maps to save memory. Vermeij argued for one 6x6 km map; GTA III and VC were 4x4 km with lots of water. — gist, "Development of San Andreas", 22 Nov 2023 **[P]**; [GamesRadar](https://www.gamesradar.com/games/grand-theft-auto/on-its-20th-anniversary-gta-san-andreas-veteran-shares-the-open-world-was-originally-split-into-three-maps-memory-was-very-tight-on-the-ps2) **[S]**
- **Data layout** [F]:
  - IMG archives are 2048-byte sector-aligned, with a 32-byte directory entry each.
  - Each entry carries a "streaming size" in sectors, so the streamer can allocate before reading. — [GrandTheftWiki IMG](https://www.grandtheftwiki.com/IMG_Archive), mirroring gtamods
  - Two native read "slicers" (channels) each **batch nearby requests within an IMG into one read**. They share one buffer sized to the largest resource. — [MTA wiki: GTA:SA Resource Streaming](https://wiki.multitheftauto.com/wiki/GTA:SA_Resource_Streaming)
  - COL and IPL data are streamed as world-space sectors in a quadtree, triggered when the streaming position (normally the player) intersects a sector. — same MTA page
  - Path nodes come in 8x8 areas of 750 units. — same MTA page
  - 26,310 resource IDs in total; TXD hard limit 5,000. — same MTA page
  - Placement (IPL) instances carry a **LOD index** pointing to their low-detail parent. SA added binary `_streamNN` IPLs, which only support `inst` and `cars`. — [gtamods Item Placement / LOD / Map system](https://gtamods.com/wiki/LOD) via search snippets **[F]**
- **Eviction** [F]:
  - Streaming memory is the sum of loaded resource chunk sizes. At the limit, a garbage collector destroys the RenderWare data of entities that are **out of sight and far away**.
  - The sorted container holds 1,000 entities. The engine "steals" nodes from the first registered entities, which is the source of LOD flicker.
  - Source: [MTA wiki: Streaming Garbage Collection](https://wiki.multitheftauto.com/wiki/GTA:SA_Streaming_Garbage_Collection)

### 1.2 GTA V (PS3 256+256 MB split, X360 512 MB unified, mandatory HDD install)

**Cited findings**
- "Streaming is the backbone of everything we do." — Adam Fowler, technical director. — [MCV "Inside Rockstar North part 3: the tech"](https://www.mcvuk.com/inside-rockstar-north-part-3-the-tech/) **[P]**
- "pretty much everything is in a streaming state", meaning the immediate area, mission objects and the AI navmesh are loaded around the player. — Phil Hooker, associate TD, same article **[P]**
- **Dual-source streaming on 360.**
  - The 360 shipped on 2 discs. Disc 1 had to be installed to HDD (8 GB); Disc 2 was played from the drive. — [Rockstar Support](https://support.rockstargames.com/articles/70WBCPVYJF1twEcuaxYH98/grand-theft-auto-v-xbox-360-and-ps3-installation-requirements) **[P]**
  - Rockstar advised against also installing the play disc to HDD. — Rockstar Support **[P]**
  - DF found that installing both to one HDD caused texture and object pop-in, and that moving the play disc to a USB stick fixed it. This implies the streamer was tuned for **two independent devices read in parallel**. — reported by [Engadget](https://www.engadget.com/2013/09/16/rockstar-doesnt-recommend-installing-gta5-play-disc-on-360/), [VideoGamer](https://www.videogamer.com/news/gta-5-play-disc-install-performance-issues-fixed-when-using-usb-flash-drive), [CinemaBlend](https://cinemablend.com/games/Digital-Foundry-Confirms-GTA-5-Framerate-Asset-Issues-Xbox-360-PS3-59165.html) **[S]**
  - The PSN digital PS3 version (all-HDD) also showed more pop-in than the retail disc. — same DF reports **[S]**
- **Streaming data units and LOD hierarchy** [F] (CodeWalker [MetaTypes.cs](https://github.com/dexyfex/CodeWalker/blob/master/CodeWalker.Core/GameFiles/MetaTypes/MetaTypes.cs)):
  - A `CMapData` (ymap) is a streaming unit with `streamingExtentsMin/Max` and `entitiesExtentsMin/Max`.
  - It holds `entities`, `boxOccluders`, `occludeModels`, `carGenerators`, `timeCycleModifiers`, plus **`LODLightsSOA` and `DistantLODLightsSOA`**.
  - Each `CEntityDef` has `lodDist`, `childLodDist`, `parentIndex`, `numChildren`, `lodLevel` and `priorityLevel`.
  - `lodLevel` ∈ {HD, LOD, SLOD1, SLOD2, SLOD3, ORPHANHD, SLOD4}.
  - `priorityLevel` ∈ {REQUIRED, OPTIONAL_HIGH, OPTIONAL_MEDIUM, OPTIONAL_LOW}. *Inference:* optional priorities let the streamer drop detail props under pressure or at lower settings.
- **Flying beats the streamer.** Planes are "way too fast for the streaming system", so meshes stay at lower LOD in flight. The PC option "High Detail Streaming While Flying" costs "a little over 4 fps" in the benchmark. — [Courrèges part 2](https://www.adriancourreges.com/blog/2015/11/02/gta-v-graphics-study-part-2/) **[P, frame analysis]**; [NVIDIA guide](https://www.nvidia.com/en-us/geforce/news/grand-theft-auto-v-pc-graphics-and-performance-guide/) **[P]**
- **Distant geometry is cheap.** The Vinewood Hills render as "a single draw-call pushing only 2500 triangles"; up close the same area is "thousands of draw-calls". — Courrèges part 2 **[P]**
- **PS3/360 results:** both 720p, with a ~30 fps average dipping "as low as 20fps" in hectic scenes. The PS3 was capped at 30; the 360 peaked just above. — DF via [CinemaBlend](https://cinemablend.com/games/Digital-Foundry-Confirms-GTA-5-Framerate-Asset-Issues-Xbox-360-PS3-59165.html) **[S]**
- **PS4 version:** "more than double the draw distance" over PS3. — Rockstar on the [PlayStation Blog](https://blog.playstation.com/archive/2014/11/05/grand-theft-auto-v-playstation-4-features-major-technical-enhancements/) **[P]**

### 1.3 CP2077 2.5 equivalents [local]

- **Sector LOD grid.** WolvenKit listing of `base\worlds\03_night_city\**.streamingsector` gives 23,642 files:
  - exterior L0 6,517 · L1 6,414 · L2 1,349 · L3 504 · L4 277 · L5 29 · L6 30
  - interior L0 1,322 · L1 642 · L2 264 · L3 44 · L4 130
  - navigation L3 3,811
  - quest sectors
  - This is a multi-level sector hierarchy like HD/LOD/SLODn. Coarse levels are few and cover large areas.
- **Proxies.** 8,534 archive paths match `_proxy` (HLOD-style proxy meshes). There are also dedicated `*_distant_shadow_mesh*` meshes for megabuildings, i.e. separate cheap shadow casters.
- **Streaming budgets are GameOptions:**
  - `Streaming/TimeLimitStreamedPerFrame 6.0`, `TimeLimitSectorLoadPerFrame 2.0`, `MaxNodesPerFrame 300`, `World/StreamingTeleportMagSq 4096`
  - `Streaming/ObserverMaxNonAirVehicleForwardVelocity 20`, `ObserverMaxOnFootForwardVelocity 5`, `ObserverVelocityOffsetEnabled false`
  - `Streaming/Culling/NonAirVehicle/{CentralMaxYawDegrees 30, PeripheralMaxYawDegrees 60, MaxStreamingRadius 64, ThresholdVelocity 5, SaturationVelocity 20, FakeTotalRoadWidth 40}`
  - Reading: CDPR already narrows streaming to a road-aware forward cone when driving fast. That is the modern form of "don't let the player outrun the disc".
- **Crowd spawning is already streaming-aware.** `Crowd/MinStreamingVelocityNormalizedToBlockSpawn 10` blocks spawns at high observer speed. That is the name-based reading; it is unverified.
- **Occlusion.** Software occlusion is configurable: `Occlusion/MaxDistance 2000`, `DepthBufferDimScale 6`, `MinBufferWidth/Height 256/128`, `SortDist0-2`. GTA V's analogue is the ymap `boxOccluders`/`occludeModels`.

### Inferences
- Seek-aware layout, file duplication and dual-device streaming were answers to **latency of optical media**. On NVMe they do not transfer as such. The principle that does transfer: **bound the per-frame streaming work and degrade to an already-resident coarser LOD instead of stalling the frame.** CP2077 exposes exactly those per-frame budgets (`TimeLimit*PerFrame`, `MaxNodesPerFrame`).
- The prior note `research_notes/VRAM streaming and GPU utilization/redengine_vram_streaming.md` found that Ultra+ *halves* `TimeLimitStreamedPerFrame` (6 → 3) to cut hitches. That is the GTA philosophy (spread the work, accept pop-in), not more streaming per frame. Unverified on our build.
- GTA's "slow the player" lever is a design lever. A modder could replicate it (vehicle top speed in TweakXL `Vehicle.*` records), but it degrades feel. Not recommended except as a diagnostic.

### Gaps
- What the PS3 used its SPUs for in GTA V is not publicly documented by Rockstar. Courrèges only notes that the PC compute-shader culling/LOD pass would have to run on Cell/SPUs on PS3. No Rockstar GDC/SIGGRAPH talk on GTA V's engine exists that I could find.
- SA's PC streaming memory default ("64 MB") appears only in secondary or AI-generated pages. **Unverified.**

---

## 2. Population management

### Cited findings
- **Variety capped by memory, not count.**
  - PS2: "only room for about 7" vehicle models loaded at once out of ~80 (Vermeij, "Why so many cars of the same type?", 7 Nov 2023, gist **[P]**). Elsewhere: "We had to limit the number of used vehicle models to 8." (Vermeij, [x.com/ObbeVermeij/status/1790730197286752530](https://x.com/ObbeVermeij/status/1790730197286752530), via [VidaExtra](https://www.vidaextra.com/accion/ps2-apenas-tenia-32mb-ram-asi-que-rockstar-se-devano-sesos-para-gestionar-trafico-enorme-trafico-gta-san-andreas) **[S quoting P]**)
  - A model was unloaded only once no instance was left on the map; then a new, **zone-appropriate** model could load (sports cars in business districts, old cars in poor areas).
  - Forced loads ate slots: wanted level (police, FBI, helicopter), mission vehicles, ambulances and fire trucks.
  - "The last car the player drove stayed in memory." Garages deleted cars on door close and recreated them on open. **[S quoting P]**
  - *Inference:* the famous "my car is everywhere in traffic" effect follows from this. The spawner chooses among *loaded* models, and the player's model is always loaded. The memory reuse is the cause; it was not a deliberate cloning feature.
  - Peds were handled the same way. Each area also had an always-resident generic ped model as a filler. — VidaExtra **[S quoting P]**
- **Spawn/despawn geometry.** Vermeij, Oct 2024: [cars](https://x.com/ObbeVermeij/status/1841467041917686189), [peds](https://x.com/ObbeVermeij/status/1841471454430314999); via [LibertyCity](https://libertycity.net/news/8122-how-cars-appear-and-disappear-in-the.html) and [Mein-MMO](https://mein-mmo.de/en/there-are-so-many-cars-in-gta-that-rockstar-needs-a-trick-to-manage-the-traffic,1191346) **[S quoting P]**
  - In view: spawn at ~70 m, remove at ~90 m.
  - Out of view: spawn at ~15 m, remove at ~25 m.
  - SA added a rule: off-screen for **≥ 2 s** before removal, to stop "look backwards to clear the road".
  - Peds used the same algorithm with much shorter distances. GTA IV used the same algorithm with larger distances.
- **AI/physics LOD.** Cars beyond ~20 m ran reduced physics with no collision (they could drive through walls). Full physics switched on near the player and never switched back. — same sources **[S quoting P]**
- **Population tables are data** [S/F]:
  - SA `popcycle.dat` gives ped and car density per zone type (Business, Countryside, …) and per time of day, with ped-group mixes. — [Traffic+ docs](https://red-ita.gitbook.io/traffic-plus+/learn-more/popcycle.dat), community copies
  - `cargrp.dat` holds zone car groups.
- **GTA V PC sliders** (NVIDIA guide, written with Rockstar's co-operation) **[P]**:
  - **Population Variety:** "no performance effect" but limited by VRAM. At 50% it loads 50 of 100 vehicles and 25 of 50 peds: "Variety is therefore dictated by your GPU's VRAM." On 2 GB cards it is the first thing to sacrifice.
  - **Population Density:** 75% is the "sweet spot". The benchmark spread is only a few fps, but gameplay is often 2–3x that. Higher density amplifies the cost of reflections, shadows and Post FX.
  - `settings.xml` keys include `CityDensity`, `PedVarietyMultiplier`, `VehicleVarietyMultiplier`, `LodScale`, `PedLodBias` (default 0.2) and `VehicleLodBias`. — [Guru3D settings excerpt](https://forums.guru3d.com/goto/post?id=5062973), [gta5-mods settings.xml mod](https://www.gta5-mods.com/misc/settings-xml) **[S]**

### CP2077 2.5 equivalents [local + docs/findings.md]
- `crowd_settings.csv` holds per-profile `VehDensity`, `PedDensity` (and mounted variants), `PedMaxStubs`, `VehMaxStubs`, `PedSpawnRange` and `VehSpawnRange`:
  - PC High: 0.17 / 0.035 / 450 / 200, ranges 85 / 200
  - PS5 perf: 0.13 / 0.022 / 300 / 100, ranges 85 / 165
  - EmporiumHandheld: stubs 30 / 40
- `population_settings.csv` holds `MaxAttached`, `MaxUnattached`, `LowQualityMaxAttached` and **`MaxLoadedCrowdAppearancesThreshold`**:
  - The threshold is set to **30** on SteamDeck and EmporiumHandheld.
  - **This is CDPR's direct analogue of GTA V's "Population Variety"**: a cap on distinct loaded appearances, used on low-memory platforms.
- GameOptions:
  - `Crowd/UseFrustum true`, `DespawnLastSeenMinTime 20`, `AppropriateMinDistToPlayer 10`, `AppropriateMinLastSeenTime 10`. This is the SA "off-screen ≥ 2 s" rule, at 20 s.
  - `Crowd/SpawnLimit 1`, `ZCutoff 20`
  - `AI/LOD0..3TickRate 1/4/8/16`, `LOD1/2BucketSize 16`, `VariableTickRateEnabled true`
  - `AI/EnableLowFPSDetection true` with `LowFPSThreshold 24–29` and `LowFPSPerfThreshold 48–59`. *Inference:* an existing FPS-adaptive AI governor.
  - `Traffic/DisableLOD true`, `CrowdMovement/GlobalDisableLOD false`, `Vehicle/ForceSimplifiedMovement false`, `Vehicle/trafficVsTrafficCollisions false`
  - `RayTracing/CullingDistanceCharacter 15`, `CullingDistanceVehicle 40`
- All semantics above are **name-based inferences** until decompiled or tested.

### Inferences
- GTA split **count** (density) from **variety** (unique assets resident). On a 6 GB card the VRAM cost of a crowd is dominated by *distinct* meshes and textures, not instance count. Per-instance cost is mostly CPU (AI/anim) plus GPU draw/skinning.
  - The best data-level lever for "good crowd density on 6 GB" is to **keep `PedDensity`/`PedMaxStubs` near High and cap `MaxLoadedCrowdAppearancesThreshold`** to a console-like value.
  - Whether the PC rows define that column, and what "Threshold" means exactly, must be checked in the extracted CSV and then measured (VRAM via `tools/gpu-logger.ps1`, CPU on a crowd route).
- GTA's density lives within ~90 m. CP2077's `VehSpawnRange` 200 m on High (vs 165 on consoles) spends traffic budget far away, where it is mostly occluded. Lowering *range* but not *density* is the GTA-style trade. Unmeasured.
- `Traffic/DisableLOD = true` is worth a decompile and RTTI check: GTA's single biggest traffic CPU saving was "no collision beyond 20 m". Do **not** flip it blind (hard rule 1).

---

## 3. LOD, distant lights, impostors, night lighting

### Cited findings
- **SA**:
  - IDE object draw distances plus IPL LOD linking; LOD objects use flag 0x100 `IGNORE_DRAW_DISTANCE`. — [GrandTheftWiki Item Definition](https://www.grandtheftwiki.com/Item_Definition) **[F]**
  - Lights are 2dfx entries with a corona texture and a view distance **capped by the host object's draw distance**, so lights vanished with their HD model. — [GrandTheftWiki 2DFX](https://grandtheftwiki.com/2DFX) **[F]**
  - Night-only objects use TOBJ time objects. — [GrandTheftWiki TOBJ](https://www.grandtheftwiki.com/TOBJ) **[F]**
- **Modder precedent:** Project2DFX (ThirteenAG) adds "thousands of distant lamppost and streetlight glows" as **LOD coronas** to III/VC/SA/IV, optionally with distant cars as headlight and taillight sprites. It does this as an external ASI plugin, with no engine source. — [GitHub](https://github.com/ThirteenAG/III.VC.SA.IV.Project2DFX) **[P for the mod]**
- **GTA V distant lights** (Courrèges part 2, PC capture) **[P]**:
  - Each distant light bulb is "a quad rendered with a small 32x32 texture", batched as instanced geometry: "tens of thousands of polygons".
  - Far cars are "only 2 headlights"; LOD increases as you approach until the full car is drawn.
  - Halos are untextured octahedra shaped in the vertex shader.
- **GTA V data** [F]:
  - Each ymap carries `CDistantLODLight` {position[], RGBI[], numStreetLights, category}.
  - It also carries `CLODLight` {direction, falloff, falloffExponent, timeAndStateFlags, hash, cone angles, coronaIntensity}.
  - Both live in `lodlights.rpf`, split into small, medium and large categories. — CodeWalker MetaTypes; [Distant LOD Light Editor](https://www.gta5-mods.com/tools/distant-lod-light-editor)
  - Suggested `visualsettings.dat` values: `lodlight.small/medium/large.range` 250/500/1000 m, corona range 25, sphere expand 250–500 m. These are *the mod author's suggested* values, not verified vanilla.
  - The `distantlights.dat` / `distantlights_hd.dat` binary files drive the far-away road traffic-light illusion. — [GrandTheftWiki DAT](https://www.grandtheftwiki.com/DAT) **[F]**
- **Night city lighting cheaply**:
  - GTA V's timecycle has `light_artificial_ext_down/up_col` terms, an artificial ambient for city glow rather than computed GI. — LOD Light Editor page **[F]**
  - `CEntityDef` has `artificialAmbientOcclusion`, a per-entity baked AO scalar. **[F]**
  - SA picks a weather each in-game hour from a ~40-entry table, with visuals blended over the hour. — Vermeij gist **[P]**
- **LOD transitions:** GTA V cross-fades LODs with a checkerboard/alpha dither (alpha < 0.75 discard) and smooths it in one constant-cost post pass. — [Courrèges part 1](https://www.adriancourreges.com/blog/2015/11/02/gta-v-graphics-study/) **[P]**
- **PC Distance Scaling / Extended Distance Scaling:**
  - Distance Scaling is the LOD option that reduces pop-in.
  - "Extended" upgrades "every single game element" at long range and is the single most expensive setting.
  - "Extended Shadow Distance" was "seemingly insignificant" in cost.
  - Source: NVIDIA guide **[P]**

### CP2077 2.5 equivalents [local]
- **`base\worlds\03_night_city\sectors\_generated\distantlight.lights`** is a `CDistantLightsResource`, extracted and serialized with WolvenKit 9.1.1.
  - It holds one packed buffer of 2,866,272 bytes = **119,428 records × 24 bytes**. 2,866,272 divides exactly by 24, and the hex dump repeats on a 24-byte stride.
  - The first 4 bytes look like RGB+pad. A float32 follows (e.g. 31.8), then fp16-looking values (5.0, 40.0, 0.22), then ~10 bytes that look like a packed position. **Field meanings are my guess from the hex.**
  - So CDPR already ships GTA V's distant-light technique, baked offline ("_generated").
- `base\fx\vehicles\av\_lights\v_av_distant_emissives.effect` and `fx_sphere_distant_light.mesh` / `fx_light_blinking_distant.particle` exist: far AVs and beacons appear to be effect-sprites.
- Feature toggles exist: `Developer/FeatureToggles/DistantShadows`, `DistantFog`, `DistantGI`, `DistantVolFog`.
- Shadow distance knobs:
  - `Rendering/Shadows/CascadeRange0-3 = 6/20/50/100 m` (and `...AtNight`)
  - `CascadesHeuristicMinMeshSizeInCascade0-3 = 0.1/0.5/1.5/2.0` and `...MinMeshAutohideDistInCascade0-3 = 20/40/50/50`
  - The `DistantHeuristic*` equivalents (cascade 2: 6 m size, 300 m)
  - `Rendering/DistantShadowsMaxBatchSize 500`, `MaxTrianglesPerBatch 400000`
  - The size and autohide heuristics are exactly GTA's "small things don't cast far shadows".

### Inferences
- The CP2077 night skyline is *already* sprite lights plus proxies. That makes **distance-limiting the expensive real lights** (local light shadows, RT light sampling, volumetrics) a cheaper trade than in a game without a distant-light layer: the distant layer hides the cut. `LocalShadowsResolution` and `LocalShadowsMapUpdatesPerFrame` (hidden settings in docs/findings.md) are the candidate knobs. Unverified.
- Editing `distantlight.lights` (more, fewer or brighter lights) is data-moddable in principle. The format is undocumented, though, and it is a look lever, not a perf lever. Low priority.
- A Project2DFX-style *runtime-added* layer (e.g. far-traffic headlight sprites) would need RED4ext rendering hooks. Treat it as engine-level work.

### Gaps
- Distances at which CP2077 switches sector levels L0→L6, and whether any GameOption scales them. `Streaming/DistanceBoost 0.0` and `Streaming/RadiusNear*` are candidates; decompile/RTTI first. CP2077 has no public analogue of GTA V's `LodScale`.

---

## 4. Rendering budget tricks (console era and PC frame captures)

### Cited findings (Courrèges, GTA V PC DX11; techniques shared with console builds per his text) [P]
- Deferred renderer with 5 MRTs: 4×RGBA8 plus depth. "About 1900 draw calls" for the G-buffer; frame total 4,155 draws, 1,113 textures, 88 RTs.
- A culling and LOD pass per object by distance. Grass is never drawn beyond a distance.
- Reflections:
  - Environment cubemap rendered each frame from **low-poly scenery only**: 6 × 128×128 faces, ~30 draws per face, then a dual-paraboloid.
  - Water planar reflection at **240×120** (~650 draws).
  - Refraction at half resolution.
  - Mirrors are skipped when off-screen or the player is far (drawn as a black quad).
- CSM: **4 cascades packed into one 1024×4096 texture** (1024² each), ~1,000 draws, plus a 1/8-res early-out mask.
- Effect resolutions:
  - SSAO at half res with depth-aware separable blur
  - Light shafts at half res
  - Bloom from a 1/4-res chain down to 1/16
  - Transparents/particles in "only 11 draw-calls" via instancing
- Consoles: 720p, 30 fps target with drops to ~20 under load. **[S, DF via CinemaBlend]**
- PC VRAM meter **[P, NVIDIA guide]**:
  - The settings screen shows a **predicted total** VRAM usage. It shows "merely the total", not per setting.
  - By default "Ignore Suggested Limits" **prevents** enabling settings that exceed the GPU's VRAM. Turning it on allows "stuttering, game pauses, and crashing".
  - NVIDIA's measured per-setting VRAM table at 1080p: minimum-settings baseline 1,066 MB; best textures +1,335 MB; 8×MSAA +1,211 MB. "you need a 4GB GPU to switch every single doodad on at 1920x1080."
  - Texture Quality High (vs Very High) uses "lower-quality larger textures farther from the ground", i.e. distance-aware mip budget.
  - **How** the meter computes its estimate is not documented by Rockstar. Community reports say the detected VRAM can be overridden in `settings.xml`/preferences. **[S]**

### CP2077 2.5 equivalents
- CP2077 has no VRAM prediction or enforcement in the menu. The known engine budget is `RayTracing/BlasCache/Budget = 1,468,006,400` bytes (1.37 GiB).
- No texture-pool knob was found (see `redengine_vram_streaming.md`).

### Inferences
- GTA V's meter is a **static cost model**: a baseline plus per-setting deltas scaled by resolution, checked against detected VRAM. A modder can build the same for CP2077 without engine source:
  - Measure the per-setting VRAM deltas once with the existing autobench and gpu-logger pipeline at 3440x1440.
  - Show predicted vs live usage. Live usage needs DXGI `QueryVideoMemoryInfo` from a small RED4ext plugin, since CET Lua cannot call DXGI.
  - Warn in Native Settings UI.
  - This is genuine community value for 4–8 GB cards, and it builds the understanding the project needs.
- The console-era principle "expensive secondary views render a cheaper world" (low-poly cubemap, tiny planar reflection) maps to CP2077's RT culling radii:
  - `RayTracing/Collector/VisibilityCullingRadius 2000`, `LocalShadowCullingRadius 100`, `CullingDistanceCharacter/Vehicle 15/40`
  - For the RT stretch goal, a smaller RT world radius is the direct analogue of "reflections use SLOD". The BLAS cache budget is its memory twin.
- A frame-rate target with stable pacing (GTA's 30 cap) is a *feel* principle. For this laptop that means an fps cap the GPU can hold at 80 W, rather than an uncapped average. It is not an engine change.

---

## 5. Mapping table: GTA principle → CP2077 2.5 lever → feasibility

| # | GTA principle (source) | CP2077 lever (all [local] names; semantics unverified unless stated) | Who can do it | Fit for 6 GB / 80 W |
|---|---|---|---|---|
| 1 | Variety capped by memory; count kept high (SA 7–8 car slots; GTA V Population Variety) | `population_settings.csv` `MaxLoadedCrowdAppearancesThreshold` (30 on Deck/handheld); keep `crowd_settings.csv` densities/stubs at High | **Data mod** (archive replace of C2dArray; ArchiveXL cannot row-merge CSVs, so conflicts with other crowd mods) | **High.** Directly targets VRAM while keeping density. Top pick. |
| 2 | Density near, nothing far (spawn 70/90 m in view, 15/25 m out of view) | `crowd_settings.csv` `VehSpawnRange` 200→165 (console), `PedSpawnRange`; `Crowd/UseFrustum`, `DespawnLastSeenMinTime` | Data mod + GameOptions | Medium-high, CPU side. Measure on a crowd route, not the benchmark. |
| 3 | Simplified far simulation (no collision > 20 m) | `AI/LOD*TickRate`/`BucketSize`, `Traffic/DisableLOD`, `CrowdMovement/GlobalDisableLOD`, `Vehicle/ForceSimplifiedMovement` | GameOptions; **decompile first** | Medium, CPU. Risk of AI bugs. |
| 4 | Bounded per-frame streaming work; degrade LOD instead of stalling (GTA III race; GTA V flight LOD) | `Streaming/TimeLimit*PerFrame`, `MaxNodesPerFrame`, `Streaming/Culling/NonAirVehicle/*`, `ResourceLoaderThrottler/*` | GameOptions | Medium. Targets the ~311 ms hitches. One change per run. |
| 5 | Distance-limit expensive effects; small objects drop out of far shadows | `Rendering/Shadows/CascadeRange*`, `CascadesHeuristicMinMeshSize*`/`AutohideDist*`, `Distant*Heuristic*`; hidden `LocalShadowsResolution`/`LocalShadowsMapUpdatesPerFrame` | GameOptions / options.json | Medium. Visible quality trade (user notices pixelated shadows), so say so. |
| 6 | Secondary views render a cheap world (128² cubemap, 240×120 water) | `RayTracing/Collector/VisibilityCullingRadius`, `LocalShadowCullingRadius`, `CullingDistance*`, `BlasCache/Budget` | GameOptions | High for the RT stretch goal. |
| 7 | Cheap distant lights (32×32 instanced quads) | Already shipped: `distantlight.lights` (119,428 × 24 B). Lever is indirect: cut real-light distance because this layer hides it | Data (format undocumented); runtime layer = RED4ext | Look, not perf. |
| 8 | VRAM meter + enforcement (GTA V PC) | New tool: measured cost table + DXGI budget readout + NSUI warning | **RED4ext plugin** + CET/NSUI | High community value; builds understanding. |
| 9 | Seek-aware layout, duplication, dual-device reads | Not applicable on NVMe; archive layout is CDPR's | No | None. |
| 10 | Defragmenting allocator, streaming priority classes (`PRI_OPTIONAL_*`), memory-feedback population governor | Engine internals | **Engine source** (RED4ext RE at best) | High value, out of reach for now. |
| 11 | Baked/artificial night ambient (timecycle artificial light, SA day/night prelight) | Environment/weather data exists; raster GI already probe-based | Data, but a look lever | Low for perf. |
| 12 | Stable frame target (30 cap, consistent pacing) | fps cap / VRR (user-level) | User setting | Feel. Cheap. |

### Engine-source-only (be frank)
These ideas exist in GTA but have no exposed CP2077 control, so they would need engine source or deep RED4ext reverse engineering:
- Changing the LOD selection rule or per-level switch distances (no `LodScale` analogue found)
- Adding an impostor/HLOD tier
- Reprioritising the streaming queue (GTA V entity priority classes)
- Defragmenting GPU memory
- A closed-loop "population follows free VRAM" governor (Rockstar implied this by tying variety to VRAM)
- Rendering a new far-traffic sprite layer
- Changing reflection-view geometry

---

## 6. Recommended next steps (engine-first, small verification set)
1. Extract `population_settings.csv` and `crowd_settings.csv` again, and confirm which columns the PC Low/Medium/High rows populate (especially `MaxLoadedCrowdAppearancesThreshold`).
   - Find the readers in the decompiled scripts or RTTI (`redscript-cli decompile`) before changing anything.
   - Then build a single "Handheld-variety, High-density" profile and verify it with one VRAM log and one crowd-route capture.
2. Decompile/RTTI-check `Traffic/DisableLOD` and the `AI/LOD*` buckets before touching them.
3. Prototype the VRAM meter: a RED4ext DXGI budget readout plus a measured per-setting cost table.
4. Leave `distantlight.lights` alone except as reference for how CDPR built the night skyline.

Not done here: nothing was installed or changed in the game. The only game data touched was read-only extraction of `distantlight.lights` and `v_av_distant_emissives.effect` into the session scratchpad.
