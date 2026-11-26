# RT engine options (non-path-traced), what is known (research agent, 2026-11-26)

Labels: [M] measured, [D] developer or vendor documentation, [C] modder config claim, [A] anecdote.

**Sources:**
- The Ultra+ source, sammilucia/cyberpunk-ultra-plus: helpers/setquality.lua, perceptualautoscale.lua, config/common.ini.
- jackmaxwil/cp2077-metalfx-denoiser docs/CONFIG_VARS.md. Its measurements are real but come from **macOS 2.3.1 on an M4 Max at 779x487**, not Ampere.
- Article excerpts: TechSpot, TechPowerUp, 80.lv (Hardware Unboxed), wccftech, Radeon Raytracing Refined (Nexus 21176). The full pages returned 403, so these are lower confidence.

**Unknown:** no per-feature RT measurement on an RTX 3060 Laptop, or any Ampere laptop, exists in the sources. Our own RT cost atlas is the first.

## Measured levers (macOS, relative only)
- `RayTracing/Reflection/EnableHalfResolutionTracing` (default 1): full res costs +1.5 ms (+12 %) in RT Ultra [M]. Keep it at 1.
- `RayTracing/Diffuse/EnableHalfResolutionTracing` (default 1): full res costs +1.2 ms (+10 %) [M]. Keep it at 1.
- NRD with its passes costs 1-3 ms in RT Ultra; ray generation is 41 % of the frame; AS refits cost 0.3-0.5 ms [M]. "The FPS lever is the amount of ray tracing", not the denoiser.
- `RayTracing/Multilayer/ResolutionScale` 0.5 and `AmbientOcclusionRayNumber` 0: no measurable effect [M].

## Claimed levers (unmeasured, to test on our hardware)
- **Distances:**
  - `TracingRadius` 200 -> 100 and `TracingRadiusReflections` 2000 -> 800: Ultra+ "Fast" [C].
  - `Collector/VisibilityCullingRadius` 2000 -> 1000-1500 [C].
  - `CullingDistanceCharacter` / `CullingDistanceVehicle` 15/40 [C].
- `LocalLight/Capacity` 128: "rarely goes over 64; 256 is 1-2 fps slower" [C].
- `InstanceFlagForceOMM2StateOnLODXAndAbove`: "2 is faster than 3" [C]. Opacity micromaps are hardware-decoded only on RTX 40 [D]; what they do on Ampere is unknown.
- `ReLAX/Indirect/Common/AntiFirefly`: "~0.5 fps" [C].
- `EnableShadowCascades`: "small cost", more accurate [C].

## Cost order of the menu features (desktop GPUs)
- RT lighting is the most expensive non-PT feature (-36 to -48 %).
- RT reflections cost -24 % on a 4070 vs SSR Ultra.
- RT local shadows cost about the same as RT sun shadows, and both together cost little more than one alone. Local shadows look better (TechSpot).
- The cheapest RT mix used by Ultra+: reflections on, local shadows off, lighting Medium.

## VRAM
- With RT at 1440p, cards use about 11-12 GB (usage, not need, measured on large cards).
- 8 GB cards struggle with RT on.
- Nothing is known about 6 GB at 3440x1440 with DLSS. sdv_vram will measure it.

## Pitfalls
- **Out-of-range values can crash** (a denoiser var set to 2 crashed on macOS). Write only the default or 0/1 until the reader has been checked.
- **Crash or instability warnings:**
  - `DynamicInstance/UpdateUseHalfFloat`: crash warning [C].
  - `AccelerationStructureBuildNumMax`: set per RT mode by the game; changing it causes instability [C].
- **NRD with RR:** with Ray Reconstruction on, a partly re-enabled NRD causes a slowdown in vehicles and cutscenes (Ultra+ forces `EnableNRD=false` with RR) [C]. On macOS, `EnableNRD` changed live had no effect.
- **ini files vs runtime:** on macOS, ini files did not change the RT vars; the runtime config-var registry did [M]. Ultra+ on PC sets everything at runtime through CET GameOptions.
- **Old mods:** 1.x-era RT mods (Optimized Raytracing 491, PerformanceRT 391) are outdated.
- A GitHub repo that turned up in code search appears to contain leaked engine source. It was **not used**, and under this project's rules never will be.

## Plan consequence
1. Measure RT local shadows, reflections and lighting Medium separately on our machine (crowd + combat, VRAM).
2. Budgeted-RT candidates, each switched live through GameOptions:
   - the distance and culling radii;
   - LocalLight capacity;
   - the OMM flag;
   - AntiFirefly.

   Each is scored by GPU ms (trace difference) plus visual difference. Only keys present in data/gameoptions-2.5.txt are used, and only with in-range values.