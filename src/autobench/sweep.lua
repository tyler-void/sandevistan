-- sweep.lua: in-session render-pass / setting cost sweep (loaded by autobench/init.lua)
--
-- Request keys (request.txt): mode=sweep, save=ManualSave-3, passes=3, measure=8, settle=3, worldsettle=30
-- Plan (plan.txt), one variant per line:
--   toggle|<category>|<key>|<value true/false>[|settle=N]        -> GameOptions.SetBool (engine option, live)
--   setting|<group>|<var>|<value>[|settle=N]                     -> userSettings var SetIndex + ConfirmChanges (menu setting, live)
--   option|<category>|<key>|<value>[|settle=N]                     -> GameOptions.Set (any engine option, string parsed per type)
-- Output: sweep.txt (one line per measured block), status.txt (stages + "shot <tag>" requests for the pipeline)
--
-- Every engine call used here was checked against the decompiled 2.5 scripts:
--   gameuiSaveHandlingController.LoadSaveInGame / LoadModdedSave(saveId)    (main menu inherits it)
--   SingleplayerMenuGameController.OnSavesForLoadReady(saves: [String])     (save id = list position)
--   PlayerPuppet.OnGameAttached
--   TimeSystem.GetGameTimeStamp / SetGameTimeBySeconds
--   userSettingsGroup.HasVar(name)  -- NEVER call GetVar on an unregistered var: the engine asserts and crashes
--   ConfigVarListString.GetIndex / SetIndex / GetValues, UserSettings.NeedsConfirmation / ConfirmChanges / NeedsRestartToApply

local Sweep = {}

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

function Sweep.init(AB, req, status, note, after)
    Sweep.AB, Sweep.req, Sweep.status, Sweep.note, Sweep.after = AB, req, status, note, after
    Sweep.passes = tonumber(req.passes or "") or 3
    Sweep.measure = tonumber(req.measure or "") or 8
    Sweep.settle = tonumber(req.settle or "") or 3
    Sweep.worldSettle = tonumber(req.worldsettle or "") or 30
    Sweep.frames = nil
    Sweep.out = io.open("sweep.txt", "w")
    Sweep.out:write("block|pass|idx|kind|name|state|actual|frames|mean_ms|p50_ms|p95_ms|p99_ms|max_ms|rain|gametime|h50|h100|loc|vram\n")
    Sweep.hitchFile = io.open("hitches.txt", "w")
    if Sweep.hitchFile then Sweep.hitchFile:write("block|tag|ms|vram(unixMs|localMB|budgetMB|nonLocalMB|nonLocalBudgetMB|maxLocalMB|n)\n") end
    Sweep.out:flush()

    -- plan
    Sweep.plan = {}
    local f = io.open("plan.txt", "r")
    if f then
        for line in f:lines() do
            line = trim(line)
            if line ~= "" and not line:match("^#") then
                local parts = {}
                for p in (line .. "|"):gmatch("([^|]*)|") do table.insert(parts, trim(p)) end
                local v = { kind = parts[1], cat = parts[2], key = parts[3], value = parts[4], settle = nil }
                for i = 5, #parts do
                    local s = parts[i]:match("^settle=(%d+)")
                    if s then v.settle = tonumber(s) end
                end
                v.name = v.kind .. ":" .. v.key .. "=" .. tostring(v.value)
                table.insert(Sweep.plan, v)
            end
        end
        f:close()
    end
    note("sweep plan: " .. #Sweep.plan .. " variants, " .. Sweep.passes .. " passes, measure " .. Sweep.measure .. " s")

    -- 1) main menu delivers the save list -> load the requested save by its list position
    ObserveAfter("SingleplayerMenuGameController", "OnSavesForLoadReady", function(this, saves)
        if Sweep.loadRequested then return end
        Sweep.loadRequested = true
        local list, idx = {}, nil
        for i, s in ipairs(saves or {}) do
            table.insert(list, tostring(s))
            if tostring(s) == req.save then idx = i - 1 end
        end
        note("saves offered: " .. table.concat(list, ","))
        -- DLSS mode list is filled at runtime (options.json has no values): READ it here in the main menu (no change),
        -- so the harness can write a valid value+index into UserSettings.json offline before a later launch.
        pcall(function()
            local ss = Game.GetSettingsSystem()
            local out = io.open("dlss-values.txt", "w")
            for _, gk in ipairs({ { "/graphics/presets", "DLSS" }, { "/graphics/presets", "DLSS_BackendPreset" }, { "/graphics/presets", "ResolutionScaling" }, { "/video/display", "Resolution" }, { "/video/display", "WindowMode" }, { "/video/display", "VSync" } }) do
                local group, key = gk[1], gk[2]
                if ss:HasVar(group, key) then
                    local var = ss:GetVar(group, key)
                    local vals, names = var:GetValues(), {}
                    for _, x in ipairs(vals) do
                        local okV, v = pcall(function() return x.value end)
                        table.insert(names, (okV and v ~= nil) and tostring(v) or tostring(x))
                    end
                    local line = string.format("%s|index=%s|values=%s", key, tostring(var:GetIndex()), table.concat(names, ","))
                    if out then out:write(line .. "\n") end
                    note("runtime list " .. line)
                end
            end
            if out then out:close() end
        end)
        if not idx then status("ERROR", "save '" .. tostring(req.save) .. "' not in the save list"); return end
        pcall(function() Sweep.menuHandler = this:GetSystemRequestsHandler() end)
        status("loading_save", req.save .. " (index " .. idx .. ")")
        -- vanilla LoadGameMenuGameController.LoadGame: modded saves -> LoadModdedSave, others -> LoadSaveInGame
        local modded = (req.modded == "true")
        after(2, function()
            local ok, err = pcall(function()
                if modded then this:LoadModdedSave(idx) else this:LoadSaveInGame(idx) end
            end)
            if ok then note("load call issued: " .. (modded and "LoadModdedSave" or "LoadSaveInGame") .. "(" .. idx .. ")")
            else status("ERROR", "load failed: " .. tostring(err)) end
        end)
    end)

    -- in-world UI game controller (bottom-left hotkeys HUD): any inkIGameController exposes GetSystemRequestsHandler()
    ObserveAfter("HotkeysWidgetController", "OnInitialize", function(this) Sweep.hudCtrl = this end)

    -- 2) player in the world -> let streaming and crowds settle, then sweep
    ObserveAfter("PlayerPuppet", "OnGameAttached", function()
        if Sweep.started then return end
        Sweep.started = true
        status("in_world", "settling " .. Sweep.worldSettle .. " s")
        after(Sweep.worldSettle, Sweep.begin)
    end)
end

-- frame time collection (called from autobench onUpdate)
-- VRAM telemetry from the sdv_vram RED4ext plugin (native global SdvVram() -> "unixMs|localMB|budgetMB|nonLocalMB|nonLocalBudgetMB|maxLocalMB|n")
function Sweep.vram()
    if Sweep.noVram then return nil end
    local ok, s = pcall(function() return Game.SdvVram() end)
    if not ok or type(s) ~= "string" or s == "" then
        Sweep.noVram = true
        Sweep.note("sdv_vram not available (" .. tostring(s) .. "): VRAM columns will be '-'")
        return nil
    end
    return s
end

function Sweep.onFrame(ms)
    if Sweep.frames then
        table.insert(Sweep.frames, ms)
        -- hitch log: every frame > 50 ms with the VRAM state at that moment (track A)
        if ms > 50 and Sweep.hitchFile then
            Sweep.hitchFile:write(string.format("%d|%s|%.1f|%s\n", Sweep.bi or 0, Sweep.curTag or "?", ms, ((Sweep.vram() or "-"):gsub("|", ";"))))
            Sweep.hitchFile:flush()
        end
    end
    if Sweep.trip then Sweep.stepTrip(ms / 1000) end
    if Sweep.hop then Sweep.stepHop(math.min(ms, 100) / 1000) end
end

local function stats(t)
    local n = #t
    if n == 0 then return 0, 0, 0, 0, 0, 0 end
    local s, sum = {}, 0
    for i = 1, n do s[i] = t[i]; sum = sum + t[i] end
    table.sort(s)
    local function pct(p) return s[math.max(1, math.ceil(p * n))] end
    return n, sum / n, pct(0.5), pct(0.95), pct(0.99), s[n]
end

-- ---------- applying variants ----------
local function settingsSystem() return Game.GetSettingsSystem() end

-- UserSettings.HasVar(groupPath, varName): checked first, GetVar on an unregistered var asserts
local function hasVar(group, key)
    local ok, res = pcall(function() return settingsSystem():HasVar(group, key) end)
    return ok and res == true
end

-- CName -> string (CET exposes .value on CName userdata); plain values via tostring
local function valStr(x)
    if type(x) == "userdata" then
        local ok, s = pcall(function() return x.value end)
        if ok and s ~= nil then return tostring(s) end
    end
    return tostring(x)
end

local function isBoolPlan(v) return v.value == "true" or v.value == "false" end

-- multi: several changes as one variant. Plan line: multi|<sub>;<sub>;...|<name>|-   with each <sub> = kind,cat,key,value
-- (e.g. multi|toggle,Developer/FeatureToggles,CascadeShadows,false;toggle,Developer/FeatureToggles,LocalShadows,false|AllShadowsOff|-)
local function multiSubs(v)
    if v.subs then return v.subs end
    v.subs = {}
    for spec in (v.cat .. ";"):gmatch("([^;]*);") do
        local p = {}
        for x in (spec .. ","):gmatch("([^,]*),") do table.insert(p, trim(x)) end
        if #p >= 4 then table.insert(v.subs, { kind = p[1], cat = p[2], key = p[3], value = p[4] }) end
    end
    return v.subs
end
local readVariant, applyVariant, readActual   -- forward declarations (multi recurses into them)

-- baseline: list settings -> current index, bool settings -> current value, toggles -> current bool
readVariant = function(v)
    if v.kind == "multi" then
        local subs = multiSubs(v)
        if #subs == 0 then return nil end
        for _, sv in ipairs(subs) do
            sv.baseline = readVariant(sv)
            if sv.baseline == nil then return nil end
        end
        return "multi(" .. #subs .. ")"
    end
    if v.kind == "toggle" or v.kind == "option" then
        -- CET: GetBool on a missing option returns false (no error); Get returns "" -> use Get as the existence check
        local ok, raw = pcall(function() return GameOptions.Get(v.cat, v.key) end)
        if not ok or raw == nil or raw == "" then return nil end
        if v.kind == "option" then return raw end
        local okB, val = pcall(function() return GameOptions.GetBool(v.cat, v.key) end)
        if okB and type(val) == "boolean" then return val end
        return nil
    elseif v.kind == "native" then
        -- our plugins' runtime switches: plan line native|<setter>|<getter>|<value> (e.g. native|SdvBarrier|SdvBarrierMode|2)
        local ok, val = pcall(function() return Game[v.key]() end)
        if ok and val ~= nil then return val end
        return nil
    elseif v.kind == "setting" then
        if not hasVar(v.cat, v.key) then return nil end
        local ok, val = pcall(function()
            local var = settingsSystem():GetVar(v.cat, v.key)
            if isBoolPlan(v) then return var:GetValue() end
            return var:GetIndex()
        end)
        if ok and val ~= nil then return val end
        return nil
    end
end

-- returns ok, info  (info = "<from> -> <to>" or the reason it was not applied)
function Sweep.saveApply()
    local errs = {}
    for _, src in ipairs({ { "hud", function() return Sweep.hudCtrl:GetSystemRequestsHandler() end },
                           { "menu", function() return Sweep.menuHandler end } }) do
        local ok, err = pcall(function()
            local h = src[2]()
            if h == nil then error("no handler") end
            h:RequestSaveUserSettings()
        end)
        if ok then return true, src[1] .. " controller -> RequestSaveUserSettings" end
        table.insert(errs, src[1] .. ": " .. tostring(err))
    end
    return false, table.concat(errs, " | ")
end

local function applySetting(v, on)
    local ss = settingsSystem()
    local var = ss:GetVar(v.cat, v.key)
    if isBoolPlan(v) then
        local want; if on then want = (v.value == "true") else want = v.baseline end
        var:SetValue(want)
    else
        local idx
        if on then
            local values = var:GetValues()
            for i, x in ipairs(values) do if valStr(x) == v.value then idx = i - 1 end end
            if idx == nil then
                local all = {}; for _, x in ipairs(values) do table.insert(all, valStr(x)) end
                return false, "value '" .. v.value .. "' not in [" .. table.concat(all, ",") .. "]"
            end
        else
            idx = v.baseline
        end
        var:SetIndex(idx)
    end
    if ss:NeedsConfirmation() then ss:ConfirmChanges() end
    if ss:NeedsRestartToApply() then return false, "engine says it needs a restart to apply" end
    if ss:NeedsLoadLastCheckpoint() then return false, "engine says it needs a checkpoint reload to apply" end
    -- settingsMain.CheckAcceptSettings: no confirmation/restart/reload needed -> GetSystemRequestsHandler().RequestSaveUserSettings()
    if Sweep.req.apply ~= "none" then
        local okH, path = Sweep.saveApply()
        if not okH then return false, "RequestSaveUserSettings failed: " .. tostring(path) end
        if not Sweep.applyPathLogged then Sweep.applyPathLogged = true; Sweep.note("settings apply path: " .. path) end
    end
    return true, valStr(var:GetValue())
end

applyVariant = function(v, on)
    if v.kind == "multi" then
        for _, sv in ipairs(multiSubs(v)) do
            local ok, why = applyVariant(sv, on)
            if not ok then return false, (sv.key or "?") .. ": " .. tostring(why) end
        end
        return true
    elseif v.kind == "toggle" then
        local val; if on then val = (v.value == "true") else val = v.baseline end
        return pcall(function() GameOptions.SetBool(v.cat, v.key, val) end)
    elseif v.kind == "option" then
        -- GameOptions.Set parses the string per the option's own type (int/float/bool)
        local val; if on then val = v.value else val = v.baseline end
        local ok, err = pcall(function() GameOptions.Set(v.cat, v.key, val) end)
        if not ok then return false, err end
        return true
    elseif v.kind == "native" then
        local val; if on then val = tonumber(v.value) else val = v.baseline end
        local ok, res = pcall(function() return Game[v.cat](val) end)
        if not ok then return false, res end
        if res ~= true then return false, v.cat .. "(" .. tostring(val) .. ") refused" end
        return true
    elseif v.kind == "setting" then
        local ok, res, why = pcall(function() return applySetting(v, on) end)
        if not ok then return false, res end
        return res, why
    end
    return false, "unknown kind"
end

-- engine readback of the current state (proof the change took)
readActual = function(v)
    if not v then return "-" end
    if v.kind == "multi" then
        local t = {}
        for _, sv in ipairs(multiSubs(v)) do table.insert(t, readActual(sv)) end
        return table.concat(t, "+")
    end
    local ok, s = pcall(function()
        if v.kind == "toggle" then return tostring(GameOptions.GetBool(v.cat, v.key)) end
        if v.kind == "option" then return tostring(GameOptions.Get(v.cat, v.key)) end
        if v.kind == "native" then return tostring(Game[v.key]()) end
        return valStr(settingsSystem():GetVar(v.cat, v.key):GetValue())
    end)
    return ok and s or "?"
end

-- ---------- the sweep ----------
function Sweep.begin()
    local note, status, after = Sweep.note, Sweep.status, Sweep.after
    local okT, t0 = pcall(function() return Game.GetTimeSystem():GetGameTimeStamp() end)
    Sweep.t0 = okT and t0 or nil
    note("time lock: GetGameTimeStamp=" .. tostring(Sweep.t0))

    -- savereq (request savereq=<seconds>[:forced],...): ask the autosave system for a checkpoint at fixed times after this
    -- point, whatever the run is doing (used to learn whether a requested save restarts the engine's periodic timer).
    -- gameAutoSaveSystem.RequestCheckpoint() / RequestForcedCheckpoint() -> Bool (decompiled orphans.script).
    if Sweep.req.savereq and Sweep.req.savereq ~= "" then
        for spec in (Sweep.req.savereq .. ","):gmatch("([^,]*),") do
            local sec, kind = trim(spec):match("^(%d+):?(%a*)$")
            sec = tonumber(sec)
            if sec then
                local forced = (kind == "forced")
                after(sec, function()
                    local ok, res = pcall(function()
                        local s = Game.GetAutoSaveSystem()
                        if forced then return s:RequestForcedCheckpoint() end
                        return s:RequestCheckpoint()
                    end)
                    note(string.format("savereq +%d s: %s -> %s (unixMs %s)", sec, forced and "RequestForcedCheckpoint" or "RequestCheckpoint",
                        ok and tostring(res) or ("FAILED: " .. tostring(res)), ((Sweep.vram() or "-"):match("^(%d+)") or "-")))
                end)
            else
                note("savereq: cannot read '" .. tostring(spec) .. "'")
            end
        end
    end

    -- hold (request hold=<plan line>[;<plan line>...]): apply these once, for the whole session, before anything is
    -- measured (used to keep e.g. VolumetricFog off for a whole GPU Trace run). Read back from the engine as proof.
    if Sweep.req.hold and Sweep.req.hold ~= "" then
        for spec in (Sweep.req.hold .. ";"):gmatch("([^;]*);") do
            spec = trim(spec)
            if spec ~= "" then
                local p = {}
                for x in (spec .. "|"):gmatch("([^|]*)|") do table.insert(p, trim(x)) end
                local hv = { kind = p[1], cat = p[2], key = p[3], value = p[4] }
                hv.baseline = readVariant(hv)
                local okA, why = applyVariant(hv, true)
                note(string.format("hold %s:%s=%s -> %s (was %s, engine now %s)", tostring(hv.kind), tostring(hv.key), tostring(hv.value),
                    okA and "applied" or ("FAILED: " .. tostring(why)), tostring(hv.baseline), readActual(hv)))
            end
        end
    end

    -- baseline values; drop variants that cannot be read (unregistered / missing)
    local usable = {}
    for _, v in ipairs(Sweep.plan) do
        v.baseline = readVariant(v)
        local bad = nil
        if v.baseline == nil then bad = "cannot read current value"
        elseif v.kind == "setting" and not isBoolPlan(v) then
            local okV, values = pcall(function() return settingsSystem():GetVar(v.cat, v.key):GetValues() end)
            local found, all = false, {}
            if okV then for _, x in ipairs(values) do table.insert(all, valStr(x)); if valStr(x) == v.value then found = true end end end
            if not found then bad = "value '" .. v.value .. "' not in [" .. table.concat(all, ",") .. "]" end
        end
        if bad then note("skip " .. v.name .. ": " .. bad) else table.insert(usable, v) end
    end
    Sweep.plan = usable
    if Sweep.req.creep == "1" then return Sweep.creep() end
    if Sweep.req.savestall == "1" then return Sweep.saveStall() end
    if Sweep.req.combat then return Sweep.combat() end
    Sweep.speed = tonumber(Sweep.req.speed or "") or 6

    -- locations (request locations=locations.txt, lines name|x|y|z|yaw|source); none = where the save put V
    Sweep.locs = {}
    if Sweep.req.locations then
        local lf = io.open(Sweep.req.locations, "r")
        if lf then
            for line in lf:lines() do
                line = trim(line)
                if line ~= "" and not line:match("^#") then
                    local p = {}
                    for x in (line .. "|"):gmatch("([^|]*)|") do table.insert(p, trim(x)) end
                    local x, y, z, yaw = tonumber(p[2]), tonumber(p[3]), tonumber(p[4]), tonumber(p[5]) or 0
                    if x and y and z then table.insert(Sweep.locs, { name = p[1], x = x, y = y, z = z, yaw = yaw })
                    else note("bad location line: " .. line) end
                end
            end
            lf:close()
        else note("locations file not found: " .. Sweep.req.locations) end
    end
    if #Sweep.locs == 0 then Sweep.locs = { { name = "save", here = true } } end
    Sweep.locSettle = tonumber(Sweep.req.locsettle or "") or 45

    local selfCheck = Sweep.loadingActive()
    if selfCheck then
        Sweep.loadDetectOff = true
        note("loading-screen detector fires during gameplay (" .. selfCheck .. "): detector DISABLED (unreliable), hop travel still used")
    else
        note("loading-screen detector self-check: nothing detected in gameplay (ok)")
    end
    status("sweep_begin", #usable .. " variants, " .. #Sweep.locs .. " location(s)")
    Sweep.out:write(string.format("# t0=%s variants=%d passes=%d measure=%d settle=%d locations=%d traverse=%s\n", tostring(Sweep.t0), #usable, Sweep.passes, Sweep.measure, Sweep.settle, #Sweep.locs, tostring(Sweep.req.traverse == "1")))

    -- block queue per location: go-to marker, then per pass [baseline, variant] pairs (even passes reversed), final baseline
    local blocks = {}
    for li = 1, #Sweep.locs do
        table.insert(blocks, { go = li })
        for pass = 1, Sweep.passes do
            local order = {}
            for i = 1, #usable do order[i] = i end
            if pass % 2 == 0 then local r = {}; for i = #order, 1, -1 do table.insert(r, order[i]) end; order = r end
            -- ABBA: odd passes measure baseline then variant, even passes variant then baseline, so a monotonic drift
            -- (clouds, NPCs, warming) does not bias variant - baseline the same way in every pair (outside review, 2026-11-26)
            for _, i in ipairs(order) do
                local first, second = "baseline", "variant"
                if pass % 2 == 0 then first, second = "variant", "baseline" end
                table.insert(blocks, { pass = pass, idx = i, state = first, li = li })
                table.insert(blocks, { pass = pass, idx = i, state = second, li = li })
            end
        end
        table.insert(blocks, { pass = Sweep.passes, idx = 0, state = "baseline", li = li })
    end
    Sweep.blocks, Sweep.bi = blocks, 0
    Sweep.nextBlock()
end

-- move to a location (teleport unless it is the save's own spot), let streaming/crowds settle, build the
-- traversal route there if requested, take a proof screenshot, continue
-- is a loading screen visible? Codeware ink layer walk (same technique as AB.findDialog, which found the
-- benchmark dialog): any visible controller that IsA ILoadingLogicController. Returns "<layer>" or nil.
function Sweep.loadingActive()
    if Sweep.loadDetectOff then return nil end
    local found = nil
    pcall(function()
        local layers = GameInstance.GetInkSystem():GetLayers()
        local function visit(w, depth, lname)
            if found or w == nil or depth > 60 then return end
            local okV, vis = pcall(function() return w:IsVisible() end)
            if okV and vis == false then return end              -- hidden subtree cannot show a loading screen
            local okC, ctrls = pcall(function() return w:GetControllers() end)
            if okC and ctrls then
                for _, c in ipairs(ctrls) do
                    local okA, isIt = pcall(function() return c:IsA("ILoadingLogicController") end)
                    if okA and isIt then found = lname; return end
                end
            end
            local okN, n = pcall(function() return w:GetNumChildren() end)
            if okN and n then
                for i = 0, n - 1 do
                    local okW, child = pcall(function() return w:GetWidgetByIndex(i) end)
                    if okW then visit(child, depth + 1, lname) end
                    if found then return end
                end
            end
        end
        for li, layer in ipairs(layers) do
            local okN, nm = pcall(function() return layer:GetClassName().value end)
            local lname = string.format("%d:%s", li, okN and tostring(nm) or "?")
            local okR, r = pcall(function() return layer:GetVirtualWindow() end)
            if okR and r then visit(r, 0, lname) end
            if found then break end
        end
    end)
    return found
end

-- move V to loc in small per-frame steps (speed m/s), then an exact final teleport; aborts if a loading screen shows
function Sweep.hopTo(loc, done)
    local okP, p = pcall(function() return Game.GetPlayer():GetWorldPosition() end)
    if not okP then return done(false, "no player position") end
    local dx, dy, dz = loc.x - p.x, loc.y - p.y, loc.z - p.z
    local dist = math.sqrt(dx * dx + dy * dy)
    local speed = tonumber(Sweep.req.hopspeed or "") or 40
    Sweep.note(string.format("hop to %s: %.0f m at %.0f m/s (~%.0f s)", loc.name, dist, speed, dist / speed))
    local yaw = math.deg((math.atan2 or math.atan)(-dx, dy))
    Sweep.lastHop = { dist = dist, speed = speed }
    Sweep.hop = { x0 = p.x, y0 = p.y, z0 = p.z, dx = dx, dy = dy, dz = dz, dist = math.max(dist, 0.01), d = 0, speed = speed,
                  yaw = yaw, loc = loc, done = done, checkT = 0 }
end

function Sweep.stepHop(dt)
    local h = Sweep.hop
    h.d = math.min(h.dist, h.d + h.speed * dt)
    local t = h.d / h.dist
    local ok = pcall(function()
        Game.GetTeleportationFacility():Teleport(Game.GetPlayer(), ToVector4{ x = h.x0 + h.dx * t, y = h.y0 + h.dy * t, z = h.z0 + h.dz * t + 2.0 * math.sin(math.pi * t), w = 1 }, ToEulerAngles{ roll = 0, pitch = 0, yaw = h.yaw })
    end)
    if not ok then Sweep.hop = nil; return h.done(false, "teleport error during hop") end
    h.checkT = h.checkT + dt
    if h.checkT >= 1.0 then                                   -- loading-screen check once per second during travel
        h.checkT = 0
        local ld = Sweep.loadingActive()
        if ld then Sweep.hop = nil; Sweep.status("shot", "hop_LOADING_" .. h.loc.name:gsub("[^%w]", "_")); return h.done(false, "loading screen appeared during hop (" .. ld .. ")") end
    end
    if h.d >= h.dist then
        Sweep.hop = nil
        local okT = pcall(function()
            Game.GetTeleportationFacility():Teleport(Game.GetPlayer(), ToVector4{ x = h.loc.x, y = h.loc.y, z = h.loc.z, w = 1 }, ToEulerAngles{ roll = 0, pitch = 0, yaw = h.loc.yaw })
        end)
        return h.done(okT, okT and nil or "final teleport failed")
    end
end

function Sweep.writeHop(li, loc, ok, why)
    local frames = Sweep.frames or {}; Sweep.frames = nil
    local n, mean, p50, p95, p99, mx = stats(frames)
    local h50, h100, sum = 0, 0, 0
    for _, ms in ipairs(frames) do sum = sum + ms; if ms > 50 then h50 = h50 + 1 end; if ms > 100 then h100 = h100 + 1 end end
    local lh = Sweep.lastHop or { dist = 0, speed = 0 }
    if lh.dist < 50 then return end                                          -- the 0 m "hop" to the save spot is not a test
    if not Sweep.hopFile then
        Sweep.hopFile = io.open("hops.txt", "w")
        Sweep.hopFile:write("li|to|dist_m|speed_ms|seconds|frames|mean_ms|p50_ms|p95_ms|p99_ms|max_ms|h50|h100|vram_start|vram_end|ok\n")
    end
    Sweep.hopFile:write(string.format("%d|%s|%.0f|%.1f|%.1f|%d|%.3f|%.3f|%.3f|%.3f|%.3f|%d|%d|%s|%s|%s\n", li, loc.name, lh.dist, lh.speed, sum / 1000,
        n, mean, p50, p95, p99, mx, h50, h100, ((Sweep.hopVram0 or "-"):gsub("|", ";")), ((Sweep.vram() or "-"):gsub("|", ";")), ok and "ok" or ("fail:" .. tostring(why))))
    Sweep.hopFile:flush()
end

function Sweep.gotoLoc(li)
    local note, status, after = Sweep.note, Sweep.status, Sweep.after
    local loc = Sweep.locs[li]
    if Sweep.lastVariant then applyVariant(Sweep.lastVariant, false); Sweep.lastVariant = nil end
    Sweep.route = nil
    if not loc.here and not Sweep.arrived then
        -- hop travel: one long teleport triggers a blocking "press to continue" loading screen whose
        -- skip is native-only; moving V < 1 m per frame keeps streaming continuous (engine streaming-teleport
        -- threshold World/StreamingTeleportMagSq = 4096 -> 64 m)
        status("location", string.format("%d %s (hopping)", li, loc.name))
        -- hopmeasure=1: the hop itself is a streaming load test (km-long straight line at hop speed);
        -- its frames and hitches go to hops.txt (one row per hop), never into the paired sweep.txt blocks
        local hopTag = nil
        if Sweep.req.hopmeasure == "1" then
            hopTag = string.format("L%d_hop_%s", li, (loc.name:gsub("[^%w]", "_")))
            Sweep.hopVram0 = Sweep.vram() or "-"
            Sweep.frames = {}; Sweep.curTag = hopTag
            status("measuring", hopTag)
        end
        return Sweep.hopTo(loc, function(ok, why)
            if hopTag then Sweep.writeHop(li, loc, ok, why) end
            if not ok then note("travel to " .. loc.name .. " failed: " .. tostring(why) .. " -> location skipped"); Sweep.skipLoc = li; return Sweep.nextBlock() end
            Sweep.arrived = true
            Sweep.gotoLoc(li)
        end)
    end
    Sweep.arrived = nil
    status("location", string.format("%d %s (settling %d s)", li, loc.name, loc.here and 3 or Sweep.locSettle))
    after(loc.here and 3 or Sweep.locSettle, function()
        local ld = Sweep.loadingActive()
        if ld then note("loading screen still active at " .. loc.name .. " (" .. ld .. ") -> location skipped, nothing measured"); status("shot", string.format("p0_%03d_STUCK_%s", li, loc.name:gsub("[^%w]", "_"))); Sweep.skipLoc = li; return after(3, Sweep.nextBlock) end
        if Sweep.t0 then pcall(function() Game.GetTimeSystem():SetGameTimeBySeconds(math.floor(Sweep.t0)) end) end
        if Sweep.req.traverse == "1" then
            local r = Sweep.buildRoute(tonumber(Sweep.req.maxdist or "") or 300)
            if not r or r.L < 40 then
                note(string.format("no usable traversal route at %s (longest %.1f m): location skipped", loc.name, r and r.L or 0))
                Sweep.skipLoc = li; return Sweep.nextBlock()
            end
            Sweep.route = r
            note(string.format("route at %s: %.1f m, yaw %.1f, speed %.1f m/s -> %.0f s per trip", loc.name, r.L, r.yaw, Sweep.speed, 2 * r.L / Sweep.speed))
        end
        local okP, pos = pcall(function() return Game.GetPlayer():GetWorldPosition() end)
        if okP then note(string.format("at %s: player %.1f %.1f %.1f", loc.name, pos.x, pos.y, pos.z)) end
        status("shot", string.format("p0_%03d_world_%s", li, loc.name:gsub("[^%w]", "_")))
        after(2.5, Sweep.nextBlock)
    end)
end

function Sweep.nextBlock()
    local note, status, after = Sweep.note, Sweep.status, Sweep.after
    Sweep.bi = Sweep.bi + 1
    local blk = Sweep.blocks[Sweep.bi]
    if not blk then
        Sweep.out:close()
        if Sweep.hitchFile then Sweep.hitchFile:close(); Sweep.hitchFile = nil end
        if Sweep.hopFile then Sweep.hopFile:close(); Sweep.hopFile = nil end
        status("sweep_done", (Sweep.bi - 1) .. " blocks")
        return
    end
    if blk.go then return Sweep.gotoLoc(blk.go) end
    if blk.li == Sweep.skipLoc then return Sweep.nextBlock() end   -- location unusable (teleport/route failed)
    local v = Sweep.plan[blk.idx]
    if v and v.broken then return Sweep.nextBlock() end   -- variant could not be applied: skip its baseline blocks too
    -- set state: variant on, or everything at baseline
    if blk.state == "variant" then
        -- ABBA: a variant block can follow another variant block (pass boundary); restore a different one first
        if Sweep.lastVariant and Sweep.lastVariant ~= v then applyVariant(Sweep.lastVariant, false) end
        local ok, why = applyVariant(v, true)
        if not ok then note("variant failed, skipped: " .. v.name .. " (" .. tostring(why) .. ")"); v.broken = true
        elseif blk.pass == 1 then note("applied " .. v.name .. " -> engine now " .. readActual(v)) end
    elseif Sweep.lastVariant then
        applyVariant(Sweep.lastVariant, false)
    end
    Sweep.lastVariant = (blk.state == "variant") and v or nil
    if blk.state == "variant" and v.broken then applyVariant(v, false); Sweep.lastVariant = nil; return Sweep.nextBlock() end
    if Sweep.t0 then pcall(function() Game.GetTimeSystem():SetGameTimeBySeconds(math.floor(Sweep.t0)) end) end

    local settle = (v and v.settle) or Sweep.settle
    local tag = string.format("p%d_%03d_%s_%s", blk.pass, blk.idx, blk.state, v and v.key or "final")
    if #Sweep.locs > 1 then tag = string.format("L%d_%s", blk.li, tag) end
    local locName = Sweep.locs[blk.li].name
    local function finish()
        local frames = Sweep.frames; Sweep.frames = nil
        local n, mean, p50, p95, p99, mx = stats(frames)
        local h50, h100 = 0, 0
        for _, ms in ipairs(frames) do if ms > 50 then h50 = h50 + 1 end; if ms > 100 then h100 = h100 + 1 end end
        local okR, rain = pcall(function() return Game.GetWeatherSystem():GetRainIntensity() end)
        local okG, gt = pcall(function() return Game.GetTimeSystem():GetGameTimeStamp() end)
        Sweep.out:write(string.format("%d|%d|%d|%s|%s|%s|%s|%d|%.3f|%.3f|%.3f|%.3f|%.3f|%s|%s|%d|%d|%s|%s\n",
            Sweep.bi, blk.pass, blk.idx, v and v.kind or "-", v and v.name or "final", blk.state, readActual(v), n, mean, p50, p95, p99, mx,
            okR and string.format("%.3f", rain) or "?", okG and string.format("%.0f", gt) or "?", h50, h100, locName, (Sweep.vram() or "-"):gsub("|", ";")))
        Sweep.out:flush()
        -- pass 1: hold the state 2.5 s after measuring so the pipeline's screenshot
        -- shows this exact state without disturbing the measured frames
        if blk.pass == 1 then
            status("shot", tag)
            after(2.5, Sweep.nextBlock)
        else
            after(0.6, Sweep.nextBlock)
        end
    end
    local waited = 0
    local function startMeasure()
        local ld = Sweep.loadingActive()
        if ld then
            if waited >= 30 then
                note("loading screen for 30 s at block " .. tag .. " (" .. ld .. ") -> rest of location skipped")
                Sweep.skipLoc = blk.li; return Sweep.nextBlock()
            end
            waited = waited + 5
            return after(5, startMeasure)
        end
        Sweep.frames = {}
        status("measuring", tag)
        Sweep.curTag = tag
        if Sweep.route then
            Sweep.trip = { d = 0, dir = 1, onDone = finish }   -- frames are collected over the whole out-and-back trip
        else
            after(Sweep.measure, finish)
        end
    end
    after(settle, startMeasure)
end

-- ---------- traversal: V moves along a fixed street route by per-frame teleport (request traverse=1) ----------
-- APIs (decompiled 2.5): TeleportationFacility.Teleport(obj, Vector4, EulerAngles);
-- SpatialQueriesSystem.SyncRaycastByCollisionGroup(start, end, opt group, out TraceResult, opt staticOnly, opt dynamicOnly)
-- CET (RTTIHelper.cpp) returns out params as extra values: hit, trace = sqs:SyncRaycastByCollisionGroup(start, end, "Static", true, false)
local function v4(x, y, z) return ToVector4{ x = x, y = y, z = z, w = 1 } end

local function ray(ax, ay, az, bx, by, bz)
    local ok, hit, tr = pcall(function()
        return Game.GetSpatialQueriesSystem():SyncRaycastByCollisionGroup(v4(ax, ay, az), v4(bx, by, bz), "Static", true, false)
    end)
    if not ok then Sweep.rayErr = tostring(hit); return nil end
    if hit and tr then return tr end
    return nil
end

-- walk a line from (x0,y0,z0) along (dx,dy) in 0.5 m buckets: chest-height obstacle ray + ground ray
local function probeRoute(x0, y0, z0, dx, dy, maxd)
    local zs, z, d = { [0] = z0 }, z0, 0
    while d + 0.5 <= maxd do
        local nd = d + 0.5
        local px, py = x0 + dx * d, y0 + dy * d
        local nx, ny = x0 + dx * nd, y0 + dy * nd
        if ray(px, py, z + 1.2, nx + dx * 0.6, ny + dy * 0.6, z + 1.2) then break end   -- wall/obstacle ahead
        local g = ray(nx, ny, z + 2.0, nx, ny, z - 4.0)
        if not g then break end                                                      -- no ground (edge/unloaded)
        local gz = g.position.z
        if gz - z > 0.6 then break end                                               -- too high a step to walk
        z = gz; d = nd; zs[math.floor(d / 0.5 + 0.5)] = z
    end
    return d, zs
end

function Sweep.buildRoute(maxd)
    local p = Game.GetPlayer()
    local pos = p:GetWorldPosition()
    local f = p:GetWorldForward()
    local len = math.sqrt(f.x * f.x + f.y * f.y)
    local fx, fy = f.x / len, f.y / len
    local best
    for _, rot in ipairs({ 0, 180, 90, -90 }) do
        local a = math.rad(rot)
        local dx, dy = fx * math.cos(a) - fy * math.sin(a), fx * math.sin(a) + fy * math.cos(a)
        local L, zs = probeRoute(pos.x, pos.y, pos.z, dx, dy, maxd)
        Sweep.note(string.format("route probe rot %d: %.1f m clear", rot, L))
        if not best or L > best.L then
            best = { L = L, zs = zs, x0 = pos.x, y0 = pos.y, z0 = pos.z, dx = dx, dy = dy, yaw = math.deg((math.atan2 or math.atan)(-dx, dy)) }
        end
    end
    if Sweep.rayErr then Sweep.note("raycast error: " .. Sweep.rayErr) end
    return best
end

-- every frame while a trip is active: advance along the route, teleport V there facing the travel direction
function Sweep.stepTrip(dt)
    local t, r = Sweep.trip, Sweep.route
    local nd = t.d + t.dir * Sweep.speed * dt
    if t.dir > 0 and nd >= r.L then nd = r.L; t.dir = -1 end
    local done = false
    if t.dir < 0 and nd <= 0 then nd = 0; done = true end
    t.d = nd
    local z = r.zs[math.floor(nd / 0.5 + 0.5)] or r.z0
    local yaw = (t.dir > 0) and r.yaw or (r.yaw + 180)
    local ok, err = pcall(function()
        Game.GetTeleportationFacility():Teleport(Game.GetPlayer(), v4(r.x0 + r.dx * nd, r.y0 + r.dy * nd, z), ToEulerAngles{ roll = 0, pitch = 0, yaw = yaw })
    end)
    if not ok and not Sweep.tpErrLogged then Sweep.tpErrLogged = true; Sweep.note("teleport error: " .. tostring(err)) end
    if done then Sweep.trip = nil; t.onDone() end
end


-- ---------- VRAM creep test (request creep=1, cycles=N, menus=world_map,inventory_screen,...) ----------
-- Opens and closes hub menus exactly like the game's own notification actions do:
--   StartHubMenuEvent:SetStartMenu(<menu>) + QueueBroadcastEvent  /  ForceCloseHubMenuEvent + QueueBroadcastEvent
-- (decompiled notificationActions.script / questCodexLink.script; QueueBroadcastEvent is native on worlduiIGameController,
--  an ancestor of the in-world HotkeysWidgetController we capture). After every full cycle V is back in gameplay:
-- record VRAM (sdv_vram) + 8 s of frame times. Output creep.txt.
function Sweep.creep()
    local note, status, after = Sweep.note, Sweep.status, Sweep.after
    local cycles = tonumber(Sweep.req.cycles or "") or 12
    local menus = {}
    for m in (Sweep.req.menus or "world_map,inventory_screen"):gmatch("[^,]+") do table.insert(menus, m) end
    local open_s = tonumber(Sweep.req.open_s or "") or 6
    local cf = io.open("creep.txt", "w")
    cf:write("cycle|frames|mean_ms|p99_ms|max_ms|vram(unixMs;localMB;budgetMB;nonLocalMB;nonLocalBudgetMB;maxLocalMB;n)\n")
    if not Sweep.hudCtrl then status("ERROR", "creep: no in-world game controller captured (HotkeysWidgetController)"); return end
    local function broadcast(evt)
        local ok, err = pcall(function() Sweep.hudCtrl:QueueBroadcastEvent(evt) end)
        if not ok then note("broadcast failed: " .. tostring(err)) end
        return ok
    end
    local function measure(cycle, nextFn)
        Sweep.frames = {}
        Sweep.curTag = "creep_" .. cycle
        status("measuring", Sweep.curTag)
        after(8, function()
            local fr = Sweep.frames; Sweep.frames = nil
            local n, mean, p50, p95, p99, mx = stats(fr)
            cf:write(string.format("%d|%d|%.3f|%.3f|%.3f|%s\n", cycle, n, mean, p99, mx, ((Sweep.vram() or "-"):gsub("|", ";"))))
            cf:flush()
            nextFn()
        end)
    end
    local cycle = 0
    local function runCycle()
        if cycle >= cycles then cf:close(); status("sweep_done", "creep " .. cycles .. " cycles"); return end
        cycle = cycle + 1
        local mi = 0
        local function nextMenu()
            mi = mi + 1
            if mi > #menus then
                after(5, function() measure(cycle, runCycle) end)   -- back in gameplay: settle, then measure
                return
            end
            local okE, evt = pcall(function() local e = StartHubMenuEvent.new(); e:SetStartMenu(menus[mi]); return e end)
            if not okE or not broadcast(evt) then status("ERROR", "creep: cannot open " .. menus[mi] .. " (" .. tostring(evt) .. ")"); return end
            if cycle == 1 then status("shot", string.format("creep_%s_open", menus[mi])) end
            after(open_s, function()
                broadcast(ForceCloseHubMenuEvent.new())
                after(2, nextMenu)
            end)
        end
        nextMenu()
    end
    status("sweep_begin", string.format("creep: %d cycles of [%s], %d s open each", cycles, table.concat(menus, ","), open_s))
    measure(0, runCycle)   -- cycle 0 = baseline before any menu
end

-- ---------- autosave stall test (request savestall=1, cycles=N, savegap=S, reps=R) ----------
-- Stands still where the save put V and asks the engine for a checkpoint save once per cycle, 3 s into it:
--   gameAutoSaveSystem.RequestForcedCheckpoint() -> Bool   (decompiled orphans.script; the call gameObject.RequestAutoSave
--   uses when isForced). sweep-20261126-101249 showed RequestCheckpoint() returns true but does not save when V stands
--   still, so only forced requests are used.
-- Cycle 0 is a control with no request. Without a plan: N forced cycles. With a plan: per variant, R repetitions of a
-- baseline save and a variant save (order alternates per repetition, A/B/B/A), the state applied v.settle s (default 5)
-- before the cycle. Every frame is kept; frames > 50 ms are listed with their time after the request.
-- Marks go to the sdv_stall sampler (SdvStallMark) when it is installed. Output savestall.txt.
-- ---------- combat mode (request combat=<heat 1-5>) ----------
-- Dense-combat load without manual play: at each location V is made invulnerable (GodModeSystem.AddGodMode, Invulnerable)
-- and the game's own PreventionSystem is asked for a wanted level (SetWantedLevel request, the one quests use; decompiled
-- core/systems/preventionSystem.script). NCPD / MaxTac then arrive and fight: gunfire, grenades, vehicles, panicking crowds.
-- Windows of `measure` s are recorded: calm (heat 0), then escalation windows; the heat read back each window.
-- Output combat.txt: loc|phase|window|heat|chasing|frames|mean|p50|p95|p99|max|h33|h50
function Sweep.combat()
    local note, status, after = Sweep.note, Sweep.status, Sweep.after
    local heat = math.max(1, math.min(5, tonumber(Sweep.req.combat) or 4))
    local measure = tonumber(Sweep.req.measure or "") or 10
    local windows = tonumber(Sweep.req.windows or "") or 6
    local calmWin = tonumber(Sweep.req.calmwindows or "") or 2
    local locSettle = tonumber(Sweep.req.locsettle or "") or 30
    local cf = io.open("combat.txt", "w")
    cf:write("loc|phase|window|heat|chasing|frames|mean_ms|p50_ms|p95_ms|p99_ms|max_ms|h33|h50\n")
    local locs = {}
    if Sweep.req.locations then
        local lf = io.open(Sweep.req.locations, "r")
        if lf then
            for line in lf:lines() do
                line = trim(line)
                if line ~= "" and not line:match("^#") then
                    local p = {}
                    for x in (line .. "|"):gmatch("([^|]*)|") do table.insert(p, trim(x)) end
                    local x, y, z = tonumber(p[2]), tonumber(p[3]), tonumber(p[4])
                    if x and y and z then table.insert(locs, { name = p[1], x = x, y = y, z = z, yaw = tonumber(p[5]) or 0 }) end
                end
            end
            lf:close()
        end
    end
    if #locs == 0 then table.insert(locs, { name = "save_spot" }) end
    local function prevention() return Game.GetScriptableSystemsContainer():Get("PreventionSystem") end
    -- SetWantedLevel (preventionSystem.script 4200) is handled by PreventionSystem.OnSetWantedLevel (3259), which calls
    -- ChangeHeatStage (2141). That returns early when the UI_WantedBar blackboard is missing, and clamps the new heat to
    -- [m_minHeatLevel, m_maxHeatLevel] unless m_defaultHeatLevels (quest-set limits). The first run (2026-11-27) queued
    -- Heat_4 without error and read heat 0 back, so the request now carries the quest fields that widen where it
    -- applies, the value is read back from the request itself, and the system's internals are logged after each request.
    local function setWanted(level)
        local readBack = "?"
        local ok, err = pcall(function()
            local r = SetWantedLevel.new()
            r.m_wantedLevel = Enum.new("EPreventionHeatStage", level)          -- by number: Heat_0..Heat_5 = 0..5 (orphans.script 9235)
            if level > 0 then
                r.m_forceIgnoreSecurityAreas = true                            -- request fields quests use (4211-4215)
                r.m_forcePlayerPositionAsLastCrimePoint = true
            end
            readBack = tostring(r.m_wantedLevel)
            prevention():QueueRequest(r)
        end)
        return ok, ok and readBack or tostring(err)
    end
    -- Private fields: CET returns nil for ps.m_<name> (run 2026-11-27 12:32), so they are read through Codeware's
    -- reflection (Codeware.Global.reds: Reflection.GetClass(CName) -> ReflectionClass.GetProperty(CName) ->
    -- ReflectionProp.GetValue(owner: Variant) -> Variant). Public getters (preventionSystem.script 331/335) as a cross-check.
    local function internals()
        local ps = prevention()
        local out = {}
        local okE, e = pcall(function() return ps:IsSystemEnabled() end)
        local okL, l = pcall(function() return ps:IsSystemLocked() end)
        table.insert(out, "IsSystemEnabled=" .. (okE and tostring(e) or "?") .. " IsSystemLocked=" .. (okL and tostring(l) or "?"))
        local okC, cls = pcall(function() return Reflection.GetClass("PreventionSystem") end)
        if not okC or not cls then table.insert(out, "reflection class: " .. tostring(cls)); return table.concat(out, " ") end
        local firstErr = nil
        for _, f in ipairs({ "m_heatStage", "m_defaultHeatLevels", "m_minHeatLevel", "m_maxHeatLevel", "m_playerIsInPreventionFreeArea" }) do
            local okF, v = pcall(function() return FromVariant(cls:GetProperty(f):GetValue(ToVariant(ps))) end)
            if okF then table.insert(out, (f:gsub("^m_", "")) .. "=" .. tostring(v))
            else table.insert(out, (f:gsub("^m_", "")) .. "=?"); firstErr = firstErr or tostring(v) end
        end
        -- the first error in full (minus the script path), so a failed read explains itself
        if firstErr then table.insert(out, "| reflection error: " .. (firstErr:gsub("^.-sweep%.lua:%d+: ", ""))) end
        return table.concat(out, " ")
    end
    local function readHeat()
        local okH, h = pcall(function() return prevention():GetHeatStageAsInt() end)
        local okC, c = pcall(function() return prevention():IsChasingPlayer() end)
        return okH and tostring(h) or "?", okC and tostring(c) or "?"
    end
    local function god(on)
        return pcall(function()
            local gm, id = Game.GetGodModeSystem(), Game.GetPlayer():GetEntityID()
            if on then gm:AddGodMode(id, gameGodModeType.Invulnerable, "sdv_combat")
            else gm:RemoveGodMode(id, gameGodModeType.Invulnerable, "sdv_combat") end
        end)
    end
    local okG, errG = god(true)
    note("combat: god mode " .. (okG and "on" or ("FAILED: " .. tostring(errG))))
    if not okG then cf:close(); status("sweep_done", "combat aborted: god mode failed"); return end
    local function window(li, phase, w, done)
        Sweep.frames = {}; Sweep.curTag = string.format("combat_%s_%s_%d", locs[li].name, phase, w)
        status("measuring", Sweep.curTag)
        after(measure, function()
            local fr = Sweep.frames; Sweep.frames = nil
            local n, mean, p50, p95, p99, mx = stats(fr)
            local h33, h50 = 0, 0
            for _, ms in ipairs(fr) do if ms > 33.4 then h33 = h33 + 1 end; if ms > 50 then h50 = h50 + 1 end end
            local h, c = readHeat()
            cf:write(string.format("%s|%s|%d|%s|%s|%d|%.3f|%.3f|%.3f|%.3f|%.3f|%d|%d\n", locs[li].name, phase, w, h, c, n, mean, p50, p95, p99, mx, h33, h50))
            cf:flush()
            done()
        end)
    end
    -- crime fallback (owner, 2026-11-27): V invulnerable, a crime is reported, then V runs with the police on it.
    -- The scripted equivalent of a bystander reporting gunfire is PreventionSystem.CrimeWitnessRequestToPreventionSystem
    -- (preventionSystem.script 3595): it queues PreventionCrimeWitnessRequest, handled by OnCrimeWitnessRequest (2756),
    -- which raises heat by one through HeatPipeline when V is not being chased yet. No input is simulated.
    local function crimeWitness()
        return pcall(function()
            local r = PreventionCrimeWitnessRequest.new()
            r.criminalPosition = Game.GetPlayer():GetWorldPosition()
            prevention():QueueRequest(r)
        end)
    end
    -- raise heat with proof: SetWantedLevel first; if V is still not chased 3 s later, report a crime and try again
    local function raise(li, done)
        local name = locs[li].name
        note("combat at " .. name .. ": before request: " .. internals())
        local okW, rb = setWanted(heat)
        note(string.format("combat at %s: SetWantedLevel %d %s", name, heat, okW and ("queued, request value " .. rb) or ("FAILED: " .. rb)))
        after(3, function()
            local h, c = readHeat()
            note("combat at " .. name .. ": 3 s after SetWantedLevel: heat " .. h .. ", chasing " .. c .. "; " .. internals())
            if c == "true" then return done(true, "SetWantedLevel") end
            local okC, errC = crimeWitness()
            note("combat at " .. name .. ": crime witness request " .. (okC and "queued" or ("FAILED: " .. tostring(errC))))
            after(3, function()
                local h2, c2 = readHeat()
                note("combat at " .. name .. ": 3 s after crime witness: heat " .. h2 .. ", chasing " .. c2)
                if c2 ~= "true" then return done(false, "neither") end
                setWanted(heat)                                   -- already chased: lift it to the test's heat level
                after(3, function()
                    local h3, c3 = readHeat()
                    note("combat at " .. name .. ": after lifting: heat " .. h3 .. ", chasing " .. c3)
                    done(true, "crime witness")
                end)
            end)
        end)
    end
    local function finish()
        setWanted(0)
        after(5, function()
            local okR = god(false)
            note("combat: wanted level reset, god mode " .. (okR and "removed" or "REMOVE FAILED"))
            cf:close(); status("sweep_done", "combat " .. #locs .. " location(s)")
        end)
    end
    -- li: location index; chased: V arrives while the police are after it (the hop was the "run" and is measured)
    local function runLoc(li, chased)
        if li > #locs then return finish() end
        local function atLoc()
            if chased then setWanted(0); note("combat at " .. locs[li].name .. ": arrived, wanted level reset") end
            after(chased and math.max(locSettle, 20) or locSettle, function()
                local w = 0
                local function calm()
                    w = w + 1
                    if w <= calmWin then return window(li, "calm", w, calm) end
                    raise(li, function(ok, how)
                        if not ok then
                            local h, c = readHeat()
                            cf:write(string.format("%s|no_effect|0|%s|%s|0|0|0|0|0|0|0|0\n", locs[li].name, h, c)); cf:flush()
                            note("combat at " .. locs[li].name .. ": NO EFFECT, combat windows skipped here")
                            setWanted(0)
                            return after(5, function() runLoc(li + 1, false) end)
                        end
                        note("combat at " .. locs[li].name .. ": chase started by " .. how)
                        w = 0
                        local function fight()
                            w = w + 1
                            if w <= windows then return window(li, "combat", w, fight) end
                            if li < #locs then
                                return runLoc(li + 1, true)            -- run: hop to the next spot with the police still on V
                            end
                            setWanted(0)
                            note("combat at " .. locs[li].name .. ": wanted level reset")
                            after(20, function() runLoc(li + 1, false) end)
                        end
                        fight()
                    end)
                end
                calm()
            end)
        end
        if locs[li].x then
            if chased then
                Sweep.frames = {}; Sweep.curTag = string.format("combat_%s_chase", locs[li].name)
                status("measuring", Sweep.curTag)
            end
            Sweep.hopTo(locs[li], function(ok, why)
                if not ok then note("combat hop failed: " .. tostring(why)) end
                if chased then
                    local fr = Sweep.frames or {}; Sweep.frames = nil
                    local n, mean, p50, p95, p99, mx = stats(fr)
                    local h33, h50 = 0, 0
                    for _, ms in ipairs(fr) do if ms > 33.4 then h33 = h33 + 1 end; if ms > 50 then h50 = h50 + 1 end end
                    local h, c = readHeat()
                    cf:write(string.format("%s|chase|1|%s|%s|%d|%.3f|%.3f|%.3f|%.3f|%.3f|%d|%d\n", locs[li].name, h, c, n, mean, p50, p95, p99, mx, h33, h50))
                    cf:flush()
                end
                atLoc()
            end)
        else atLoc() end
    end
    status("sweep_begin", string.format("combat: heat %d, %d location(s), %d calm + %d combat windows of %d s", heat, #locs, calmWin, windows, measure))
    runLoc(1, false)
end

function Sweep.saveStall()
    local note, status, after = Sweep.note, Sweep.status, Sweep.after
    local gap = tonumber(Sweep.req.savegap or "") or 20
    local reps = tonumber(Sweep.req.reps or "") or 2
    local sf = io.open("savestall.txt", "w")
    sf:write("cycle|kind|variant|state|actual|accepted|req_vram_unix_ms|frames|mean_ms|p50_ms|p99_ms|max_ms|max_at_s|h50|h100|over50(ms@s_after_request)\n")
    local function mark(t) pcall(function() return Game.SdvStallMark(t) end) end
    -- schedule
    local sched = { { kind = "none" } }
    -- fix A validation (request fixab=1): forced saves with sdv_savefix fix A off/off/on/on/off/on, world slowed by time
    -- dilation (request dilate=<factor>) so consecutive saves see near-identical state; consecutive CommunitySystem
    -- nodes are then compared byte by byte (off/off = natural drift, off/on must not differ more)
    if Sweep.req.fixab == "1" then
        for _, st in ipairs({ false, false, true, true, false, true }) do table.insert(sched, { kind = "forced", fixA = st }) end
    elseif #Sweep.plan == 0 then
        for _ = 1, tonumber(Sweep.req.cycles or "") or 10 do table.insert(sched, { kind = "forced" }) end
    else
        for _, v in ipairs(Sweep.plan) do
            for r = 1, reps do
                local order = (r % 2 == 1) and { "baseline", "variant" } or { "variant", "baseline" }
                for _, st in ipairs(order) do table.insert(sched, { kind = "forced", v = v, state = st }) end
            end
        end
    end
    local ci = 0
    local function run()
        ci = ci + 1
        local c = sched[ci]
        if not c then
            if Sweep.lastVariant then applyVariant(Sweep.lastVariant, false); Sweep.lastVariant = nil end
            Sweep.stressOn = false; Sweep.hop = nil
            if Sweep.req.dilate then pcall(function() Game.GetTimeSystem():UnsetTimeDilation("sdv_savefix") end) end
            pcall(function() Game.SdvSaveFix("A", false) end)
            sf:close(); status("sweep_done", "savestall " .. (#sched - 1) .. " saves"); return
        end
        local cycle = ci - 1
        -- state for this cycle
        local settle = 0
        if c.v then
            if c.state == "variant" then
                local ok, why = applyVariant(c.v, true)
                if not ok then note("variant failed, skipped: " .. c.v.name .. " (" .. tostring(why) .. ")"); c.v.broken = true end
                Sweep.lastVariant = c.v
            elseif Sweep.lastVariant then
                applyVariant(Sweep.lastVariant, false); Sweep.lastVariant = nil
            end
            settle = c.v.settle or 5
        end
        if c.v and c.v.broken then return run() end
        if c.fixA ~= nil then
            local okF, res = pcall(function() return Game.SdvSaveFix("A", c.fixA) end)
            note(string.format("fix A %s -> %s", tostring(c.fixA), okF and tostring(res) or ("error: " .. tostring(res))))
        end
        local vname = c.v and c.v.key or (c.fixA ~= nil and ("fixA_" .. tostring(c.fixA)) or "-")
        local tag = string.format("save_%02d_%s_%s", cycle, c.state or c.kind, vname)
        after(math.max(settle, 0.5), function()
            local actual = c.v and readActual(c.v) or "-"
            Sweep.frames = {}; Sweep.curTag = tag
            status("measuring", tag)
            local reqIdx, accepted, reqStamp = nil, "-", "-"
            after(3, function()
                reqIdx = #Sweep.frames
                reqStamp = ((Sweep.vram() or "-"):match("^(%d+)") or "-")
                mark("request " .. tag)
                if c.kind ~= "none" then
                    local ok, res = pcall(function() return Game.GetAutoSaveSystem():RequestForcedCheckpoint() end)
                    accepted = ok and tostring(res) or ("error:" .. tostring(res))
                    note(tag .. ": request returned " .. accepted .. (c.v and (" (" .. c.v.key .. " = " .. actual .. ")") or ""))
                end
            end)
            after(gap, function()
                mark("end " .. tag)
                local fr = Sweep.frames; Sweep.frames = nil
                local n, mean, p50, p95, p99, mx = stats(fr)
                local h50, h100, t, maxAt, over = 0, 0, 0, 0, {}
                for i, ms in ipairs(fr) do
                    if reqIdx and i > reqIdx then t = t + ms / 1000 end
                    if ms > 50 then h50 = h50 + 1; table.insert(over, string.format("%.0f@%.2f", ms, (reqIdx and i > reqIdx) and t or -1)) end
                    if ms > 100 then h100 = h100 + 1 end
                    if ms == mx then maxAt = (reqIdx and i > reqIdx) and t or -1 end
                end
                sf:write(string.format("%d|%s|%s|%s|%s|%s|%s|%d|%.3f|%.3f|%.3f|%.3f|%.2f|%d|%d|%s\n", cycle, c.kind, vname, c.state or "-", actual, accepted, reqStamp,
                    n, mean, p50, p99, mx, maxAt, h50, h100, (#over > 0) and table.concat(over, " ") or "-"))
                sf:flush()
                after(0.5, run)
            end)
        end)
    end
    -- stress (request stress=1, locations=...): V hop-travels between the listed locations for the whole run (streaming +
    -- crowd churn), so saves happen while the world changes; each arrival immediately starts the next hop
    if Sweep.req.stress == "1" and Sweep.req.locations then
        local locs = {}
        local lf = io.open(Sweep.req.locations, "r")
        if lf then
            for line in lf:lines() do
                line = trim(line)
                if line ~= "" and not line:match("^#") then
                    local p = {}
                    for x in (line .. "|"):gmatch("([^|]*)|") do table.insert(p, trim(x)) end
                    local x, y, z = tonumber(p[2]), tonumber(p[3]), tonumber(p[4])
                    if x and y and z then table.insert(locs, { name = p[1], x = x, y = y, z = z, yaw = tonumber(p[5]) or 0 }) end
                end
            end
            lf:close()
        end
        if #locs >= 2 then
            local li = 0
            Sweep.stressOn = true
            local function nextHop()
                if not Sweep.stressOn then return end
                li = li % #locs + 1
                Sweep.hopTo(locs[li], function(ok, why)
                    if not ok then note("stress hop failed: " .. tostring(why)) end
                    after(1, nextHop)
                end)
            end
            note("stress: hopping between " .. #locs .. " locations during the saves")
            nextHop()
        end
    end
    local dil = tonumber(Sweep.req.dilate or "")
    if dil then
        local okD, err = pcall(function() Game.GetTimeSystem():SetTimeDilation("sdv_savefix", dil) end)
        note("time dilation " .. tostring(dil) .. ": " .. (okD and "set" or ("error: " .. tostring(err))))
    end
    status("sweep_begin", string.format("savestall: %d saves + control, %d s cycles (request at 3 s), %d plan variants x %d reps", #sched - 1, gap, #Sweep.plan, reps))
    run()
end
return Sweep