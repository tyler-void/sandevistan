-- perf_lab: sandevistan's in-game tuning panel (Cyber Engine Tweaks mod)
--
-- v0.2
--   * HUD (always on top, toggleable): fps, 1pct low, worst frame, hitch count over the last ~15 s
--   * Panel (open the CET overlay): live on/off switches for hidden engine render toggles
--   * Choices persist (state.txt) and are re-applied at every launch
--   * "Measure 10 s" logs avg / 1pct low / worst / hitches + current toggles to results.txt
--   * "Export" writes only your changed values to sandevistan.ini (an engine ini mod)
--   * "Dump all options" writes every engine option to cyber_engine_tweaks.log (v0.1 behaviour)
--
-- Files it writes live next to this init.lua in the game's CET mods folder.
-- Frame times come from CET's onUpdate delta = frames the game actually renders
-- (frame-generated frames are not counted; slow-mo / menus can read oddly).

local VERSION = "0.2"
local RING = 900            -- frame times kept for the HUD (~15 s at 60 fps)
local MEASURE_SECONDS = 10

-- Hidden render switches (no menu equivalent). def = 2.5 default from data/gameoptions-2.5.txt
local KNOBS = {
    { cat = "Developer/FeatureToggles", key = "DistantFog",                  def = true, label = "Distant fog",                  note = "Fog layer at long range. Off: clearer but flatter skyline." },
    { cat = "Developer/FeatureToggles", key = "DistantVolFog",               def = true, label = "Distant volumetric fog",       note = "Volumetric fog at long range." },
    { cat = "Developer/FeatureToggles", key = "DistantGI",                   def = true, label = "Distant global illumination",  note = "Bounce lighting far away. Off can make distant buildings look oddly lit." },
    { cat = "Developer/FeatureToggles", key = "DistantShadows",              def = true, label = "Distant shadows",              note = "Shadows beyond the cascaded shadow range." },
    { cat = "Developer/FeatureToggles", key = "VolumetricFog",               def = true, label = "Volumetric fog (all)",         note = "BIG look change: all volumetric fog and light shafts. Likely the largest GPU saving here." },
    { cat = "Rendering",                key = "UseExperimentalVolFog",       def = true, label = "Experimental vol-fog path",    note = "On by default in 2.5. Off: older volumetric fog path." },
    { cat = "Developer/FeatureToggles", key = "ScreenSpacePlanarReflection", def = true, label = "Screen-space planar reflections", note = "Planar screen-space reflections." },
    { cat = "Developer/FeatureToggles", key = "ScreenSpaceHeatHaze",         def = true, label = "Heat haze",                    note = "Screen-space heat shimmer." },
    { cat = "Developer/FeatureToggles", key = "Distortion",                  def = true, label = "Distortion / refraction",      note = "Refraction effects (glass, heat, some VFX)." },
    { cat = "Developer/FeatureToggles", key = "ScreenSpaceRain",             def = true, label = "Screen-space rain",            note = "Rain effects; only matters when it rains." },
    { cat = "Developer/FeatureToggles", key = "CharacterSubsurfaceStochastic", def = true, label = "Skin SSS (stochastic)",      note = "Stochastic skin subsurface scattering." },
}

local S = {
    overlayOpen = false,
    showHud = true,
    ring = {}, head = 0, count = 0,
    stats = nil, statsTimer = 0,
    measuring = false, mFrames = nil, mTime = 0,
    lastResult = nil,
    message = nil,
}

-- ---------- helpers ----------

local function flags(...)
    local f = 0
    if not ImGuiWindowFlags then return f end
    for _, name in ipairs({ ... }) do
        local v = ImGuiWindowFlags[name]
        if v then f = f + v end
    end
    return f
end

local COND_FIRST = (ImGuiCond and ImGuiCond.FirstUseEver) or 4

local function id(k) return k.cat .. "|" .. k.key end

local function isChanged(k) return k.value ~= nil and k.value ~= k.def end

local function push(ms)
    S.head = S.head % RING + 1
    S.ring[S.head] = ms
    if S.count < RING then S.count = S.count + 1 end
end

local function computeStats(list, n)
    if n < 10 then return nil end
    local sorted, sum = {}, 0
    for i = 1, n do
        local v = list[i]
        sorted[i] = v
        sum = sum + v
    end
    table.sort(sorted)
    local median = sorted[math.floor(n / 2) + 1]
    local p99 = sorted[math.max(1, math.ceil(n * 0.99))]
    local hitches = 0
    for i = 1, n do
        if sorted[i] > 2 * median then hitches = hitches + 1 end
    end
    return {
        avgFps = 1000 * n / sum,
        low1 = 1000 / p99,
        worst = sorted[n],
        median = median,
        hitches = hitches,
        frames = n,
        seconds = sum / 1000,
    }
end

local function changedList()
    local out = {}
    for _, k in ipairs(KNOBS) do
        if isChanged(k) then table.insert(out, k.key .. "=" .. tostring(k.value)) end
    end
    return out
end

-- ---------- engine options ----------

local function readCurrent(k)
    local ok, v = pcall(function() return GameOptions.GetBool(k.cat, k.key) end)
    if ok and type(v) == "boolean" then k.value = v else k.value = k.def end
end

local function apply(k, v)
    local ok, err = pcall(function() GameOptions.SetBool(k.cat, k.key, v) end)
    if ok then
        k.value = v
    else
        print("[perf_lab] SetBool failed for " .. id(k) .. ": " .. tostring(err))
    end
end

-- ---------- files ----------

local function saveState()
    local f = io.open("state.txt", "w")
    if not f then return end
    f:write("hud|" .. tostring(S.showHud) .. "\n")
    for _, k in ipairs(KNOBS) do
        if isChanged(k) then f:write(id(k) .. "|" .. tostring(k.value) .. "\n") end
    end
    f:close()
end

local function loadState()
    local f = io.open("state.txt", "r")
    if not f then return end
    local saved = {}
    for line in f:lines() do
        local c, key, val = line:match("^(.-)|(.-)|(.-)$")
        if c then
            saved[c .. "|" .. key] = (val == "true")
        else
            local hud = line:match("^hud|(.*)$")
            if hud then S.showHud = (hud == "true") end
        end
    end
    f:close()
    for _, k in ipairs(KNOBS) do
        local v = saved[id(k)]
        if v ~= nil and v ~= k.value then apply(k, v) end
    end
end

local function exportIni()
    local cats, byCat = {}, {}
    for _, k in ipairs(KNOBS) do
        if isChanged(k) then
            if not byCat[k.cat] then
                byCat[k.cat] = {}
                table.insert(cats, k.cat)
            end
            table.insert(byCat[k.cat], k.key .. " = " .. tostring(k.value))
        end
    end
    if #cats == 0 then
        S.message = "Nothing to export: every toggle is at its default."
        return
    end
    local f = io.open("sandevistan.ini", "w")
    if not f then
        S.message = "Could not write sandevistan.ini"
        return
    end
    f:write("; sandevistan engine tweaks - exported by perf_lab " .. VERSION .. "\n")
    f:write("; install: copy to <game>\\engine\\config\\platform\\pc\\sandevistan.ini\n\n")
    for _, c in ipairs(cats) do
        f:write("[" .. c .. "]\n")
        for _, line in ipairs(byCat[c]) do f:write(line .. "\n") end
        f:write("\n")
    end
    f:close()
    S.message = "Exported " .. #changedList() .. " change(s) to sandevistan.ini (in the perf_lab mod folder)."
end

local function appendResult(r)
    local f = io.open("results.txt", "a")
    if not f then return end
    local ts = (os and os.date) and os.date("%Y-%m-%d %H:%M:%S") or "?"
    local ch = changedList()
    f:write(string.format("%s | avg %.1f fps | 1pct low %.1f | worst %.1f ms | hitches %d | %d frames | %s\n",
        ts, r.avgFps, r.low1, r.worst, r.hitches, r.frames, (#ch > 0) and table.concat(ch, ", ") or "all defaults"))
    f:close()
end

-- ---------- events ----------

registerForEvent("onInit", function()
    for _, k in ipairs(KNOBS) do readCurrent(k) end
    loadState()
    print("[perf_lab] " .. VERSION .. " ready. Changed toggles: " .. #changedList())
end)

registerForEvent("onOverlayOpen", function() S.overlayOpen = true end)
registerForEvent("onOverlayClose", function() S.overlayOpen = false end)

registerForEvent("onUpdate", function(dt)
    if not dt or dt <= 0 then return end
    local ms = dt * 1000
    if ms > 1000 then return end -- ignore loading pauses
    push(ms)

    S.statsTimer = S.statsTimer + dt
    if S.statsTimer >= 0.5 then
        S.statsTimer = 0
        S.stats = computeStats(S.ring, S.count)
    end

    if S.measuring then
        table.insert(S.mFrames, ms)
        S.mTime = S.mTime + dt
        if S.mTime >= MEASURE_SECONDS then
            S.measuring = false
            local r = computeStats(S.mFrames, #S.mFrames)
            if r then
                S.lastResult = r
                appendResult(r)
            end
        end
    end
end)

local function drawHud()
    local s = S.stats
    if not s then return end
    ImGui.SetNextWindowPos(20, 20, COND_FIRST)
    if ImGui.SetNextWindowBgAlpha then ImGui.SetNextWindowBgAlpha(0.35) end
    if ImGui.Begin("perf_lab HUD", flags("NoTitleBar", "AlwaysAutoResize", "NoFocusOnAppearing", "NoNav", "NoScrollbar")) then
        ImGui.Text(string.format("%.0f fps   %.1f ms", s.avgFps, 1000 / s.avgFps))
        ImGui.Text(string.format("1pct low %.0f   worst %.0f ms   hitches %d", s.low1, s.worst, s.hitches))
        if S.measuring then
            ImGui.Text(string.format("measuring... %.0f s left", math.max(0, MEASURE_SECONDS - S.mTime)))
        end
    end
    ImGui.End()
end

local function drawPanel()
    ImGui.SetNextWindowPos(20, 120, COND_FIRST)
    if ImGui.Begin("sandevistan / perf_lab " .. VERSION, flags("AlwaysAutoResize")) then
        local hud, hudPressed = ImGui.Checkbox("Show fps HUD", S.showHud)
        if hudPressed then
            S.showHud = hud
            saveState()
        end

        ImGui.Separator()
        ImGui.Text("Hidden render toggles (apply live, saved across launches)")
        ImGui.Text("Hover a toggle for details. * = changed from default.")
        ImGui.Spacing()

        for _, k in ipairs(KNOBS) do
            local cur = k.value
            if cur == nil then cur = k.def end
            local label = k.label .. (isChanged(k) and "  *" or "") .. "###" .. k.key
            local v, pressed = ImGui.Checkbox(label, cur)
            if pressed then
                apply(k, v)
                saveState()
            end
            if ImGui.IsItemHovered() then
                ImGui.SetTooltip(k.cat .. "/" .. k.key .. "  (default " .. tostring(k.def) .. ")\n" .. k.note)
            end
        end

        ImGui.Separator()
        if S.measuring then
            ImGui.Text(string.format("Measuring... %.0f s left - keep the camera still", math.max(0, MEASURE_SECONDS - S.mTime)))
        else
            if ImGui.Button("Measure " .. MEASURE_SECONDS .. " s") then
                S.measuring, S.mFrames, S.mTime = true, {}, 0
            end
            if ImGui.IsItemHovered() then
                ImGui.SetTooltip("Stand still, close the overlay, wait. Logged to results.txt with your current toggles.\nCompare A/B in the same spot.")
            end
        end
        if S.lastResult then
            local r = S.lastResult
            ImGui.Text(string.format("Last: avg %.1f fps | 1pct low %.1f | worst %.1f ms | hitches %d",
                r.avgFps, r.low1, r.worst, r.hitches))
        end

        ImGui.Separator()
        if ImGui.Button("Reset all to defaults") then
            for _, k in ipairs(KNOBS) do
                if isChanged(k) then apply(k, k.def) end
            end
            saveState()
            S.message = "All toggles back to defaults."
        end
        ImGui.SameLine()
        if ImGui.Button("Export to sandevistan.ini") then exportIni() end
        ImGui.SameLine()
        if ImGui.Button("Dump all options") then
            pcall(function() GameOptions.Dump() end)
            S.message = "All engine options written to cyber_engine_tweaks.log"
        end

        if S.message then ImGui.Text(S.message) end
    end
    ImGui.End()
end

registerForEvent("onDraw", function()
    if S.showHud then drawHud() end
    if S.overlayOpen then drawPanel() end
end)
