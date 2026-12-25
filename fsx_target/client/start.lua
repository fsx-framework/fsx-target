-- SPDX-License-Identifier: Apache-2.0
-- Loaded last: gives every export its name, and adds the targets of
-- config.lua.

local RES = GetCurrentResourceName()

--- FiveM loses what an export returns after a nil, so a refusal leaves as
--- false and why.
local function answer(first, ...)
    if first == nil and ... ~= nil then return false, ... end
    return first, ...
end

local out = {}
for name, fn in pairs(TargetApi) do
    out[name] = function(...) return answer(fn(...)) end
    exports(name, out[name])
end

-- `names.also`: the same exports under the name of another resource, for
-- scripts that call that one.
local function runs(name)
    -- GetResourceState also says "started" for a name this one provides
    for i = 0, GetNumResources() - 1 do
        if GetResourceByFindIndex(i) == name then return GetResourceState(name) == 'started' end
    end
    return false
end

for other in Config.names.also:gmatch('[%w_%-]+') do
    if other ~= RES and not runs(other) then
        for name, fn in pairs(out) do
            AddEventHandler(('__cfx_export_%s_%s'):format(other, name), function(give) give(fn) end)
        end
    end
end

local ADD = {
    { 'model', TargetApi.addModel }, { 'models', TargetApi.addModel },
    { 'sphere', TargetApi.addSphereZone, true }, { 'box', TargetApi.addBoxZone, true }, { 'poly', TargetApi.addPolyZone, true },
}
local GLOBAL = {
    peds = TargetApi.addGlobalPed, players = TargetApi.addGlobalPlayer, vehicles = TargetApi.addGlobalVehicle,
    objects = TargetApi.addGlobalObject, everywhere = TargetApi.addGlobalOption,
}

local function add(t)
    if type(t.global) == 'string' and GLOBAL[t.global] then return GLOBAL[t.global](t.options) end
    for _, how in ipairs(ADD) do
        local key, fn, zone = how[1], how[2], how[3]
        if t[key] ~= nil and not zone then return fn(t[key], t.options) end
        if type(t[key]) == 'table' then
            local def = { options = t.options }
            for k, v in pairs(t[key]) do def[k] = v end
            return fn(def)
        end
    end
    print('[fsx_target] config.lua: a target without model, models, sphere, box, poly or global')
end

for _, t in ipairs(Config.targets) do add(t) end
