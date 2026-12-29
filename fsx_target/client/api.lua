-- SPDX-License-Identifier: Apache-2.0
-- The exports for other client scripts, all in docs/scripting.md. Each add
-- returns an ID, or nil and why; other scripts get false and why, see
-- client/start.lua. Each remove returns how many options (removeZone: zones)
-- went. What a resource added goes when it stops.

local eye = TargetEye
local registry = eye.registry
local RES = GetCurrentResourceName()

TargetApi = {}
local api = TargetApi

local function caller() return GetInvokingResource() or RES end

local function warn(what, problem)
    print(('[fsx_target] %s from %s refused: %s'):format(what, caller(), problem))
end

--- Pass an add's answer on, and say in the console why it was refused.
local function result(what, id, problem)
    if not id then warn(what, problem) end
    return id, problem
end

-- ------------------------------------------------------------ targets

local AFTER = { entity = TargetWatch.entities, net = TargetWatch.netIds }

for name, kind in pairs({ LocalEntity = 'entity', Entity = 'net', Model = 'model' }) do
    api['add' .. name] = function(targets, options)
        local id, problem = registry:add(kind, targets, options, caller())
        if id and AFTER[kind] then AFTER[kind](targets) end
        return result('add' .. name, id, problem)
    end
    api['remove' .. name] = function(targets, names) return registry:removeTargets(kind, targets, names) end
end

for name, kind in pairs({ Ped = 'ped', Vehicle = 'vehicle', Object = 'object', Player = 'player', Option = 'any' }) do
    api['addGlobal' .. name] = function(options)
        return result('addGlobal' .. name, registry:add(kind, nil, options, caller()))
    end
    api['removeGlobal' .. name] = function(names) return registry:removeTargets(kind, nil, names) end
end

for name, kind in pairs({ Sphere = 'sphere', Box = 'box', Poly = 'poly' }) do
    api['add' .. name .. 'Zone'] = function(zone)
        local id, problem = registry:addZone(kind, zone, caller())
        if id then
            TargetDebug.outlines()
            TargetMarkers.watch()
        end
        return result('add' .. name .. 'Zone', id, problem)
    end
end

function api.removeZone(which) return registry:removeZone(which) end
function api.zoneExists(which) return #registry:findZones(which) > 0 end
function api.remove(id) return registry:remove(id) end
function api.exists(id) return registry.records[math.tointeger(id) or false] ~= nil end
function api.replace(id, options)
    return result('replace', registry:replace(id, options))
end

-- ------------------------------------------------------------ reading

local function describe(entries)
    local out = {}
    for i, e in ipairs(entries) do
        out[i] = TargetOptions.describe(e.option)
        out[i].id, out[i].resource = e.id, e.owner
    end
    return out
end

--- What scripts added for an entity, by how: `global`, `model`, `entity`
--- (its network ID) and `localEntity`.
function api.getTargetOptions(entity)
    entity = math.tointeger(entity)
    if not entity or not TargetGame.yes(DoesEntityExist(entity)) then return nil, 'the entity does not exist' end
    local me = TargetGame.vec(GetEntityCoords(PlayerPedId()))
    local t = TargetGame.target(TargetGame.vec(GetEntityCoords(entity)), entity, me)
    return {
        global = describe(t.type and registry:lookup(t.type, 'all') or {}),
        model = describe(t.model and registry:lookup('model', t.model) or {}),
        entity = describe(t.netId and registry:lookup('net', t.netId) or {}),
        localEntity = describe(registry:lookup('entity', entity)),
    }
end

--- What the player looks at while the eye is open, or nil.
function api.getTarget()
    local t = eye.target
    if not t or t.nothing then return nil end
    return {
        entity = t.entity, netId = t.netId, model = t.model, type = t.type, distance = t.distance,
        coords = vector3(t.coords.x, t.coords.y, t.coords.z), options = #eye.rows,
    }
end

-- ------------------------------------------------------------ the eye

function api.isActive() return eye.held end
function api.open() return eye.open() end
function api.close() return eye.close() end
--- Put the cursor in the list, or take it out; the eye stays open.
function api.setCursor(on) return (on == true and eye.focus or eye.blur)() end
function api.disableTargeting(on) eye.disable(caller(), on) end
function api.openSettings() return TargetPage.openDrawer() end
