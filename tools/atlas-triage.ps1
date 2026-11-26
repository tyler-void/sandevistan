<#
  Static triage of the engine option dump into the "atlas" skeleton (data\atlas-2.5.csv).

  Every option gets: Area (what it touches), Priority (whether it is worth measuring), Type (from its default).
  Measured columns (Liveness, Cost, Tested, Notes) start empty / "unknown" and are PRESERVED when the
  script is re-run (e.g. after a game patch regenerates the dump), so test results are never lost.

  This is name-based triage, NOT evidence: Priority only decides test order.

  Usage: .\atlas-triage.ps1 [-Dump ..\data\gameoptions-2.5.txt] [-Out ..\data\atlas-2.5.csv]
#>
param(
  [string]$Dump = (Join-Path $PSScriptRoot '..\data\gameoptions-2.5.txt'),
  [string]$Out  = (Join-Path $PSScriptRoot '..\data\atlas-2.5.csv')
)
$ErrorActionPreference = 'Stop'

# FeatureToggles that duplicate a menu setting (test via the menu instead)
$menuDuplicates = 'MotionBlur','FilmGrain','DepthOfField','Vignette','ChromaticAberration','ScreenSpaceReflection',
                  'VolumetricClouds','ContactShadows','ImageBasedFlares','SSAO','PathTracing','PathTracingForPhotoMode',
                  'DLSSD','RTXDI','Antialiasing','AntialiasingSuppressed'

function Get-Area([string]$k) {
  switch -Regex ($k) {
    '(?i)(^|/)debug(/|$)|/(Draw|Show|Visuali[sz]e|Preview|Dump|Log)\w*$|^Editor/(RenderDebug|Selection|Audio|SceneTree)|^Engine/Watchdog|^Debug/' { return 'debug' }
    '^(Multiplayer|Muppet|Replication|NetworkEmulation|ServerPlayer|RemoteClient|LocalClient|PingSystem|PreGameSession)(/|$)' { return 'multiplayer' }
    '^(Profiler|Game/DebugPopup|Editor/Recording|FunctionalTests|CameraDebugger|GameDebug|animLogger|Editor/ShaderCompiler|Editor/(NavigationGeneration|Snapping|Spline|Camera|Minimap|Ink|Terrain)|ObjectSelection)(/|$)' { return 'debug' }
    '^(RayTracing|RTXDI|PathTracing|Editor/(Denoising|RTXDI|SHARC|ReSTIRGI|ReGIR|PathTracing))(/|$)' { return 'raytracing' }
    '^(DLSS|DLAA|DLSSFrameGen|DLSSMultiFrameGeneration|DLSSDynMultiFrameGeneration|FSR2|FSR3|XESS|DRS|Editor/MipBias)(/|$)' { return 'upscaling' }
    '^(Rendering|Render|Developer/FeatureToggles|Occlusion|LevelOfDetail|Decals|Weather|Visuals|Viewport|WaterSimulation|EntityVisualController|Bump)(/|$)' { return 'rendering' }
    '^(Population|Ragdoll|Facial|GameSenses|MovementPolicies|TargetTracking|ThreatTracking|InertiaBlend|Interactions)(/|$)' { return 'cpu-simulation' }
    '^Editor/(VolumetricFog|VolumetricClouds|FoliageParameters)(/|$)'{ return 'rendering' }
    '^(Streaming|ResourceLoaderThrottler|ResourceBank|World|Session/Loading|Editor/Streaming)(/|$)' { return 'streaming' }
    '^(AI|Crowd|Crowds|CrowdMovement|Traffic|Vehicle|VehicleAI|Animation|AnimationSystem|StreamingAnimation|Physics|LoSFinderSystem|ReactionSystem|SnapToTerrainIk|Lipsync|Locomotion|MoveController|Dangle|ExplorationRadius|SceneSystem|VisualControllerComponent|InfluenceMap|LookAt|Editor/Traffic|Editor/Navigation)(/|$)' { return 'cpu-simulation' }
    '^Editor/Characters(/|$)'                                        { return 'character-shading' }
    '^(Input|Player/Input|FreeCamera|GameServices|GameFramework|Scripts|Backend|UINavigation|UiInput|ChoiceSettings|Failsafe|FriendlyFire|Odyssey3D|SaveConfig|Developer/SaveSlotsConfig)(/|$)' { return 'non-perf' }
    default                                                          { return 'other' }
  }
}

function Get-Priority([string]$k, [string]$area) {
  if ($area -in 'debug', 'multiplayer', 'non-perf') { return 'skip' }
  if ($k -match '^Developer/FeatureToggles/(.+)$' -and $Matches[1] -in $menuDuplicates) { return 'menu-duplicate' }
  switch ($area) {
    'rendering'         { if ($k -match '(?i)ACES|LUT|Tonemap|Exposure|Bloom(Luminance)?Clamp') { 'low' } else { 'high' } }
    'upscaling'         { 'high' }
    'streaming'         { 'high' }
    'cpu-simulation'    { if ($k -match '^(AI|Crowd|Crowds|CrowdMovement|Traffic|Animation|VisualControllerComponent)/') { 'high' } else { 'medium' } }
    'raytracing'        { 'rt-only' }
    'character-shading' { 'low' }
    default             { 'medium' }
  }
}

function Get-Type([string]$v) {
  if ($v -match '^(true|false)$') { 'bool' }
  elseif ($v -match '^-?\d+$') { 'int' }
  elseif ($v -match '^-?\d+\.\d+$') { 'float' }
  else { 'string' }
}

# keep measured columns from a previous atlas
$prev = @{}
if (Test-Path $Out) { Import-Csv $Out | ForEach-Object { $prev[$_.Key] = $_ } }

$rows = foreach ($line in (Get-Content $Dump | Select-Object -Skip 1)) {
  $kv = $line -split ' = ', 2
  $key = $kv[0].Trim()
  if (-not $key) { continue }
  $def = if ($kv.Count -ge 2) { $kv[1].Trim() } else { '' }   # one CET log line is truncated (no value)
  if ($key.IndexOf('/') -lt 0) { continue }
  $i = $key.LastIndexOf('/')
  $area = Get-Area $key
  $p = $prev[$key]
  [pscustomobject][ordered]@{
    Key       = $key
    Section   = $key.Substring(0, $i)
    Name      = $key.Substring($i + 1)
    Default   = $def
    Type      = Get-Type $def
    Area      = $area
    Priority  = Get-Priority $key $area
    Liveness  = if ($p) { $p.Liveness } else { 'unknown' }   # live | world-reload | boot-only | no-effect | unknown
    CostAvgPct= if ($p) { $p.CostAvgPct } else { '' }        # measured avg-fps change when changed (see Notes for the value used)
    Cost1Pct  = if ($p) { $p.Cost1Pct } else { '' }          # measured 1%-low change
    Tested    = if ($p) { $p.Tested } else { '' }            # run ids / date
    Notes     = if ($p -and $p.Notes) { $p.Notes } elseif ($def -eq '') { 'name/value truncated in the CET dump log' } else { '' }
  }
}

$rows | Export-Csv $Out -NoTypeInformation -Encoding UTF8
"atlas: $Out ($($rows.Count) options, $($prev.Count) previous rows merged)"
""
"By priority:"; $rows | Group-Object Priority | Sort-Object Count -Descending | ForEach-Object { "  {0,-15} {1}" -f $_.Name, $_.Count }
""
"High-priority by area:"; $rows | Where-Object Priority -eq 'high' | Group-Object Area | Sort-Object Count -Descending | ForEach-Object { "  {0,-15} {1}" -f $_.Name, $_.Count }
