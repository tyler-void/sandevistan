-- autobench: run the built-in benchmark hands-free (Cyber Engine Tweaks mod)
--
-- INERT unless request.txt exists in this folder. tools/autobench.ps1 creates it before
-- launching the game and deletes it afterwards, so normal play is never affected.
--
-- When armed:  main menu -> open Settings -> RunGraphicsBenchmark() -> results screen -> ExitGame()
-- Progress is appended to status.txt (read by the pipeline) and to autobench.log.

local AB = {
    armed = false,
    stage = "idle",
    t = 0,
    timers = {},
    menu = nil,
    exitDelay = 6,
}

-- stage = machine-readable step; detail = optional text for the log
local function status(stage, detail)
    if not stage:match("^ERROR") then AB.stage = stage end
    local line = stage .. (detail and (" " .. detail) or "")
    local f = io.open("status.txt", "a")
    if f then
        f:write(string.format("%.1f %s\n", AB.t, line))
        f:close()
    end
    if spdlog then spdlog.info("[autobench] " .. line) end
end

-- log a line without changing the stage
local function note(detail)
    local f = io.open("status.txt", "a")
    if f then
        f:write(string.format("%.1f note %s\n", AB.t, detail))
        f:close()
    end
end

local function after(seconds, fn)
    table.insert(AB.timers, { at = AB.t + seconds, fn = fn })
end

-- Walk every ink layer (Codeware GameInstance.GetInkSystem) and return the first live
-- inkGenericSystemNotificationLogicController. dumpInfo=true writes layers.txt for diagnosis.
function AB.findDialog(dumpInfo)
    local out = dumpInfo and io.open("layers.txt", "w") or nil
    local function log(s) if out then out:write(s .. "\n") end end
    local result = nil
    local okAll, errAll = pcall(function()
        local ink = GameInstance.GetInkSystem()
        if dumpInfo then log(tostring(DumpType("inkLayerWrapper", false))) end
        local layers = ink:GetLayers()
        log("layers: " .. #layers)
        local function visit(w, depth)
            if result or w == nil or depth > 60 then return end
            local okC, ctrls = pcall(function() return w:GetControllers() end)
            if okC and ctrls then
                for _, c in ipairs(ctrls) do
                    local okA, isIt = pcall(function() return c:IsA("inkGenericSystemNotificationLogicController") end)
                    if okA and isIt then result = c; return end
                end
            end
            local okN, n = pcall(function() return w:GetNumChildren() end)
            if okN and n then
                for i = 0, n - 1 do
                    local okW, child = pcall(function() return w:GetWidgetByIndex(i) end)
                    if okW then visit(child, depth + 1) end
                    if result then return end
                end
            end
        end
        for li, layer in ipairs(layers) do
            local okN, nm = pcall(function() return layer:GetClassName().value end)
            local roots = {}
            for _, m in ipairs({ "GetVirtualWindow", "GetRootWidget" }) do
                local okR, r = pcall(function() return layer[m](layer) end)
                if okR and r then table.insert(roots, r) end
            end
            for _, m in ipairs({ "GetGameControllers", "GetGameController" }) do
                local okG, g = pcall(function() return layer[m](layer) end)
                if okG and g then
                    local list = (type(g) == "table") and g or { g }
                    for _, gc in ipairs(list) do
                        local okRW, rw = pcall(function() return gc:GetRootWidget() end)
                        if okRW and rw then table.insert(roots, rw) end
                    end
                end
            end
            log(string.format("layer %d %s roots=%d", li, okN and tostring(nm) or "?", #roots))
            for _, r in ipairs(roots) do visit(r, 0); if result then break end end
            if result then log("  -> dialog controller found here"); break end
        end
    end)
    if not okAll then log("scan error: " .. tostring(errAll)) end
    if out then out:close() end
    return result
end

local function readRequest()
    local f = io.open("request.txt", "r")
    if not f then return nil end
    local req = {}
    for line in f:lines() do
        local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
        if k then req[k] = v end
    end
    f:close()
    return req
end

-- The menu event dispatcher is handed to menu controllers via OnSetMenuEventDispatcher.
-- Capture it there; fall back to known field names on the main menu controller.
local function findDispatcher()
    if AB.dispatcher then return AB.dispatcher, AB.dispatcherSource end
    if AB.menu then
        -- CET exposes script fields without the m_ prefix (verified via DumpType: menuEventDispatcher, baseEventDispatcher)
        for _, field in ipairs({ "menuEventDispatcher", "baseEventDispatcher", "m_menuEventDispatcher", "m_baseEventDispatcher" }) do
            local ok, d = pcall(function() return AB.menu[field] end)
            if ok and d then return d, "field " .. field end
        end
    end
    return nil, nil
end

-- Route A: menu event dispatcher -> SpawnEvent("OnSwitchToSettings")
-- Route B: active menu scenario -> OnSwitchToSettings() / SwitchToScenario("MenuScenario_Settings")
-- Each route gets 10 s to make Settings appear before the next one is tried.
local function settingsRoutes()
    local list = {}
    local d, src = findDispatcher()
    if d then
        table.insert(list, { name = "dispatcher(" .. tostring(src) .. "):SpawnEvent",
                             fn = function() d:SpawnEvent("OnSwitchToSettings") end })
    end
    if AB.scenario then
        table.insert(list, { name = AB.scenarioSource .. ":OnSwitchToSettings",
                             fn = function() AB.scenario:OnSwitchToSettings() end })
        table.insert(list, { name = AB.scenarioSource .. ":SwitchToScenario",
                             fn = function() AB.scenario:SwitchToScenario("MenuScenario_Settings") end })
    end
    return list
end

local function tryRoute(list, i, errors)
    local r = list[i]
    if not r then
        local why = (#errors > 0) and table.concat(errors, " | ") or "no route (no dispatcher, no scenario captured)"
        status("ERROR", "open_settings failed: " .. why)
        return
    end
    local ok, err = pcall(r.fn)
    if ok then
        status("opening_settings", "via " .. r.name)
        after(10, function()
            if AB.stage == "opening_settings" then
                table.insert(errors, r.name .. ": no effect after 10 s")
                tryRoute(list, i + 1, errors)
            end
        end)
    else
        table.insert(errors, r.name .. ": " .. tostring(err))
        tryRoute(list, i + 1, errors)
    end
end

local function openSettings()
    AB.stage = "opening_settings"
    tryRoute(settingsRoutes(), 1, {})
end

registerForEvent("onInit", function()
    local req = readRequest()
    if not req then return end

    AB.armed = true
    AB.exitDelay = tonumber(req.exit_delay or "") or AB.exitDelay
    local s = io.open("status.txt", "w")
    if s then s:close() end
    status("armed", "run=" .. tostring(req.run or "?"))

    -- sweep mode: load a save and measure render passes / settings in-session (see sweep.lua)
    if req.mode == "sweep" then
        local okS, mod = pcall(require, "sweep")
        if not okS then status("ERROR", "cannot load sweep.lua: " .. tostring(mod)); return end
        AB.sweep = mod
        local okI, errI = pcall(function() mod.init(AB, req, status, note, after) end)
        if not okI then status("ERROR", "sweep init: " .. tostring(errI)) end
        return
    end

    -- 0) capture the menu event dispatcher whichever menu class receives it
    for _, cls in ipairs({ "gameuiMenuItemListGameController", "SingleplayerMenuGameController", "MainMenuGameController", "PreGameSubMenuGameController" }) do
        pcall(function()
            ObserveAfter(cls, "OnSetMenuEventDispatcher", function(this, dispatcher)
                if dispatcher and not AB.dispatcher then
                    AB.dispatcher = dispatcher
                    AB.dispatcherSource = cls .. ".OnSetMenuEventDispatcher"
                end
            end)
        end)
    end

    -- capture the active main-menu scenario (route B)
    for _, cls in ipairs({ "MenuScenario_SingleplayerMenu", "MenuScenario_BaseMenu", "MenuScenario_PreGameSubMenu" }) do
        pcall(function()
            ObserveAfter(cls, "OnEnterScenario", function(this)
                if AB.stage == "armed" or AB.stage == "main_menu" then
                    AB.scenario = this
                    AB.scenarioSource = cls
                end
            end)
        end)
    end

    -- 1) main menu is up -> open Settings
    ObserveAfter("SingleplayerMenuGameController", "OnInitialize", function(this)
        if not AB.armed or AB.stage ~= "armed" then return end
        AB.menu = this
        status("main_menu", string.format("dispatcher=%s scenario=%s",
            tostring(AB.dispatcherSource), tostring(AB.scenarioSource)))

        -- introspection mode: write CET type dumps, then quit (also exercises ExitGame)
        -- probe=settings -> report what the settings system knows about chosen vars, then quit
        if req.probe == "settings" then
            after(3, function()
                local f = io.open("probe.txt", "w")
                local function line(s) if f then f:write(s .. "\n"); f:flush() end end   -- flush: survive a crash
                local ss = nil
                local okSS, errSS = pcall(function() ss = Game.GetSettingsSystem() end)
                line("settingsSystem: " .. tostring(okSS and ss ~= nil) .. (okSS and "" or (" err=" .. tostring(errSS))))
                local vars = {}
                for v in (req.vars or ""):gmatch("[^,%s]+") do table.insert(vars, v) end
                -- NEVER call GetVar on an unregistered name: the engine asserts and the game dies
                -- ("Could not find in-game config var ..." in inGameConfigGroup.cpp). List each
                -- group's registered vars first and only query names that are present.
                local registered = {}
                local function groupVars(group)
                    if registered[group] then return registered[group] end
                    local set = {}
                    local okG, err = pcall(function()
                        local g = ss:GetGroup(group)
                        if not AB.dumpedGroupType then
                            AB.dumpedGroupType = true
                            local okD, d = pcall(function() return Dump(g, false) end)
                            line("group type: " .. tostring(okD and d or "?"))
                        end
                        local list = g:GetVars(true)          -- signature: GetVars(sorted: Bool)
                        for _, v in ipairs(list) do
                            local nm = v:GetName()
                            set[type(nm) == "string" and nm or tostring(nm.value or nm)] = true
                        end
                    end)
                    if not okG then line("GetGroup(" .. group .. ") failed: " .. tostring(err)) end
                    registered[group] = set
                    local names = {}
                    for n, _ in pairs(set) do table.insert(names, n) end
                    table.sort(names)
                    line("group " .. group .. ": " .. #names .. " vars: " .. table.concat(names, ","))
                    return set
                end
                for _, name in ipairs(vars) do
                    local group, key = name:match("^(.*)/([^/]+)$")
                    local rec = { name }
                    local present = groupVars(group)[key]
                    local okV, var = true, nil
                    if present then okV, var = pcall(function() return ss:GetVar(group, key) end) end
                    if not present then
                        table.insert(rec, "NOT REGISTERED (not queried)")
                    elseif not okV then
                        table.insert(rec, "GetVar error=" .. tostring(var))
                    elseif var == nil then
                        table.insert(rec, "GetVar returned nil")
                    else
                        table.insert(rec, "registered")
                        for _, m in ipairs({ "GetType", "GetValue", "GetDefaultValue", "GetIndex", "GetMinValue", "GetMaxValue", "GetStepValue", "GetValues", "IsVisible", "GetUpdatePolicy" }) do
                            local okM, res = pcall(function() return var[m](var) end)
                            if okM then
                                if type(res) == "table" then
                                    local parts = {}
                                    for _, x in ipairs(res) do table.insert(parts, tostring(x)) end
                                    res = "[" .. table.concat(parts, ",") .. "]"
                                end
                                table.insert(rec, m .. "=" .. tostring(res))
                            end
                        end
                    end
                    line(table.concat(rec, " | "))
                end
                if f then f:close() end
                status("probed")
                after(1, function()
                    status("exiting")
                    pcall(function() this:GetSystemRequestsHandler():ExitGame() end)
                end)
            end)
            return
        end

        -- introspect=1 -> default menu types; introspect=TypeA,TypeB -> those types
        if req.introspect and req.introspect ~= "" and req.introspect ~= "0" then
            local types = {}
            if req.introspect == "1" then
                types = { "SingleplayerMenuGameController", "MainMenuGameController",
                          "gameuiMainMenuGameController", "gameuiMenuItemListGameController",
                          "inkMenuScenario", "MenuScenario_BaseMenu", "MenuScenario_SingleplayerMenu",
                          "MenuScenario_PreGameSubMenu", "inkMenuEventDispatcher",
                          "gameuiSettingsMenuGameController" }
            else
                for t in req.introspect:gmatch("[^,%s]+") do table.insert(types, t) end
            end
            local f = io.open("introspect.txt", "w")
            if f then
                local function put(title, fn)
                    local ok, res = pcall(fn)
                    f:write("===== " .. title .. " =====\n" .. tostring(ok and res or ("<error> " .. tostring(res))) .. "\n\n")
                end
                if req.introspect == "1" then
                    put("Dump(main menu controller, detailed)", function() return Dump(this, true) end)
                end
                for _, t in ipairs(types) do
                    put("DumpType(" .. t .. ", detailed)", function() return DumpType(t, true) end)
                end
                f:close()
            end
            status("introspected")
            after(2, function()
                status("exiting")
                local ok, err = pcall(function() this:GetSystemRequestsHandler():ExitGame() end)
                if not ok then status("ERROR", "exit: " .. tostring(err)) end
            end)
            return
        end
        after(tonumber(req.menu_delay or "") or 6, openSettings)
    end)

    -- 2) Settings is up -> start the benchmark
    ObserveAfter("SettingsMainGameController", "OnInitialize", function(this)
        if not AB.armed or AB.stage ~= "opening_settings" then return end
        status("settings")
        after(3, function()
            local possible = true
            pcall(function() possible = this:IsBenchmarkPossible() end)
            if not possible then
                status("ERROR", "benchmark_not_possible")
                return
            end
            -- Mirror the game's own Run Benchmark button (decompiled settingsMain.script):
            --   OnBenchmarkButtonReleased: if IsBenchmarkPossible() { CheckSettings(); RunGraphicsBenchmark(); }
            -- CheckSettings() -> CheckAcceptSettings() saves modified settings (RequestSaveUserSettings).
            -- Skipping it leaves unsaved changes, and the native start then asks
            -- "Run Benchmark - Are you sure? Any unsaved setting changes will be reset."
            local ss = Game.GetSettingsSystem()
            local function state()
                local function ask(m) local okq, r = pcall(function() return ss[m](ss) end); return okq and tostring(r) or "n/a" end
                return "NeedsConfirmation=" .. ask("NeedsConfirmation") ..
                       " WasModifiedSinceLastSave=" .. ask("WasModifiedSinceLastSave") ..
                       " NeedsRestartToApply=" .. ask("NeedsRestartToApply") ..
                       " NeedsLoadLastCheckpoint=" .. ask("NeedsLoadLastCheckpoint")
            end
            note("settings before CheckSettings: " .. state())
            local okC, errC = pcall(function() this:CheckSettings() end)
            note("CheckSettings: " .. (okC and "ok" or tostring(errC)))
            after(2, function()
                note("settings after CheckSettings: " .. state())
                local ok, err = pcall(function() this:RunGraphicsBenchmark() end)
                if not ok then
                    status("ERROR", "run_benchmark: " .. tostring(err))
                    return
                end
                status("benchmark_requested")
                AB.requestedAt = AB.t
                AB.startEvidence = false
                -- The native start always opens a system dialog (UI-Benchmark-RunBenchmarkConfirmation)
                -- rendered by inkGenericSystemNotificationLogicController; its native TriggerProceed()
                -- is what CONFIRM calls. Find it through Codeware's ink system and call it once.
                local tries = 0
                local function scan()
                    if AB.confirmed or AB.stage ~= "benchmark_requested" then return end
                    tries = tries + 1
                    local found = AB.findDialog(tries == 1)
                    if found then
                        AB.confirmed = true
                        local okP, errP = pcall(function() found:TriggerProceed() end)
                        note("system dialog found (scan " .. tries .. "); TriggerProceed: " .. (okP and "ok" or tostring(errP)))
                    elseif tries < 20 then
                        after(0.5, scan)
                    else
                        note("system dialog NOT found after 10 s of scanning (see layers.txt)")
                    end
                end
                after(0.5, scan)
                -- verify it really starts: the Settings menu closes and/or a loading screen appears
                after(20, function()
                    if AB.stage == "benchmark_requested" and not AB.startEvidence then
                        note("no start evidence after 20 s (pipeline fails the run if no results folder appears)")
                    end
                end)
            end)
        end)
    end)

    -- start evidence: the Settings menu tears down and/or the world loading screen appears
    local function evidence(what)
        if AB.stage == "benchmark_requested" then
            AB.startEvidence = true
            status("benchmark_started", "evidence: " .. what)
        end
    end
    pcall(function()
        ObserveAfter("SettingsMainGameController", "OnUninitialize", function() evidence("settings menu closed") end)
    end)
    pcall(function()
        ObserveAfter("InitialLoadingScreenLogicController", "OnInitialize", function() evidence("loading screen shown") end)
    end)
    -- 3) results screen -> quit the game
    ObserveAfter("BenchmarkResultsGameController", "OnInitialize", function(this)
        if not AB.armed or (AB.stage ~= "benchmark_started" and AB.stage ~= "benchmark_requested") then return end
        status("results")
        if req.exit == "0" then return end
        after(AB.exitDelay, function()
            status("exiting")
            local ok, err = pcall(function() this:GetSystemRequestsHandler():ExitGame() end)
            if not ok then status("ERROR", "exit: " .. tostring(err)) end
        end)
    end)
end)

registerForEvent("onUpdate", function(dt)
    if not AB.armed then return end
    AB.t = AB.t + (dt or 0)
    if AB.sweep and dt and dt > 0 and dt < 1 then AB.sweep.onFrame(dt * 1000) end
    if #AB.timers == 0 then return end
    local due = {}
    for i = #AB.timers, 1, -1 do
        if AB.timers[i].at <= AB.t then
            table.insert(due, AB.timers[i].fn)
            table.remove(AB.timers, i)
        end
    end
    for _, fn in ipairs(due) do fn() end
end)
