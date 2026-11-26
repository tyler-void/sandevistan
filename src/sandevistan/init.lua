-- sandevistan: in-game switches for our engine fixes (Settings -> Sandevistan), so every fix can be A/B'd while playing.
-- Uses Native Settings UI (GetMod("nativeSettings"), API from its init.lua: addTab / addSubcategory / addSwitch).
-- Each switch calls the fix's runtime native and is remembered in settings.json (this mod's own folder).
--   Autosave fix A / B -> Game.SdvSaveFix("A"|"B", on) from the sdv_savefix RED4ext plugin (0.3+). The plugin must be
--   active (red4ext\plugins\sdv_savefix\savefix.enable present); otherwise the switch shows the plugin as inactive.
local M = { state = { fixA = true, fixB = true }, active = false }

-- print() only reaches the CET console (spdlog.info left sandevistan.log empty on 2026-11-26)
-- the proof we read is our own file (status.txt in this mod's folder), written with io like autobench does
local function log(msg)
    print(msg)
    local f = io.open("status.txt", "a")
    if f then f:write(os.date("%Y-%m-%d %H:%M:%S") .. " " .. msg .. "\n"); f:close() end
end

local function load()
    local f = io.open("settings.json", "r")
    if not f then return end
    local ok, t = pcall(json.decode, f:read("*a"))
    f:close()
    if ok and type(t) == "table" then
        for k, v in pairs(t) do if M.state[k] ~= nil and type(v) == "boolean" then M.state[k] = v end end
    end
end

local function save()
    local f = io.open("settings.json", "w")
    if f then f:write(json.encode(M.state)); f:close() end
end

-- returns true only when the plugin accepted the change
local function apply(name, on)
    local ok, res = pcall(function() return Game.SdvSaveFix(name, on) end)
    return ok and res == true
end

registerForEvent("onInit", function()
    load()
    M.active = apply("A", M.state.fixA) and apply("B", M.state.fixB)
    log(string.format("[sandevistan] autosave fixes: plugin %s, fix A %s, fix B %s", M.active and "active" or "INACTIVE",
        tostring(M.state.fixA), tostring(M.state.fixB)))
    local ns = GetMod("nativeSettings")
    if not ns then log("[sandevistan] Native Settings UI not found: no menu page"); return end
    ns.addTab("/sandevistan", "Sandevistan")
    ns.addSubcategory("/sandevistan/autosave", M.active and "Autosave stutter fixes" or "Autosave stutter fixes (plugin inactive)")
    ns.addSwitch("/sandevistan/autosave", "Crowd records: move instead of copy (fix A)",
        "Community system pre-save shifts its sorted records with one memmove instead of ~1 M deep copies. Saved data is byte-identical. Cuts ~15-19 ms per autosave.",
        M.state.fixA, true, function(v)
            M.state.fixA = v; save()
            if not apply("A", v) then log("[sandevistan] fix A switch refused (plugin inactive?)") end
        end)
    ns.addSwitch("/sandevistan/autosave", "Parallel save compression (fix B)",
        "Each 256 KB save chunk is compressed on 6 worker threads with the game's own LZ4, written in the original order. Cuts ~20-30 ms per autosave.",
        M.state.fixB, true, function(v)
            M.state.fixB = v; save()
            if not apply("B", v) then log("[sandevistan] fix B switch refused (plugin inactive?)") end
        end)
    -- proof for the log: does Native Settings now know the page and its subcategory?
    log(string.format("[sandevistan] menu page: tab %s, subcategory %s", tostring((ns.pathExists("/sandevistan"))), tostring((ns.pathExists("/sandevistan/autosave")))))
end)

return M
