-- SPDX-License-Identifier: Apache-2.0
-- The exports older target scripts have, with capital letters and a table
-- { options, distance } per target, turned into this package's own. The
-- list is in docs/migrating.md.

local api = TargetApi

--- Several filters of one kind as one: names, lists and name -> grade maps.
local function merged(...)
    local out, any = {}, false
    for _, v in pairs({ ... }) do
        for k, x in pairs(type(v) == 'table' and v or { v }) do
            any = true
            if math.type(k) == 'integer' then out[x] = 0 else out[k] = x end
        end
    end
    return any and out or nil
end

--- What an old event receives: the option itself with the entity in it.
local function payload(o, data)
    local out = TargetActions.plain(TargetOptions.describe(o)) or {}
    out.entity, out.netId, out.coords, out.distance = data.entity, data.netId, data.coords, data.distance
    return out
end

local SEND = {
    client = function(o, data) TriggerEvent(o.event, payload(o, data)) end,
    server = function(o, data) TriggerServerEvent(o.event, TargetActions.serverPayload(payload(o, data))) end,
    command = function(o) ExecuteCommand(o.event) end,
}

--- What choosing the option does. An unknown `type` is an event of this
--- client.
local function act(o, label)
    if o.action then return function(data) o.action(data.entity) end end
    if type(o.event) ~= 'string' then
        return function() print(('[fsx_target] "%s" has no action and no event'):format(label)) end
    end
    local send = SEND[o.type] or SEND.client
    return function(data) send(o, data) end
end

-- Fields this package cannot check itself. An option with one stays hidden
-- until a script adds a check for it, so that it does not show to everyone.
local UNKNOWN = { 'citizenid', 'jobType', 'excludejobType' }
local checks = {} -- field -> { fn, owner }

--- Say how a field of older options is checked: `fn(value, entity, distance,
--- option)` returns whether the option shows.
function api.addCheck(field, fn)
    if type(field) ~= 'string' or field == '' or not TargetOptions.callable(fn) then
        return nil, 'give the name of a field and a function'
    end
    checks[field] = { fn = fn, owner = GetInvokingResource() or GetCurrentResourceName() }
    return true
end

AddEventHandler('onResourceStop', function(name)
    for field, c in pairs(checks) do
        if c.owner == name then checks[field] = nil end
    end
end)

--- Whether the fields that others check allow it.
local function checked(o, entity, far)
    for _, key in ipairs(UNKNOWN) do
        if o[key] ~= nil and not checks[key] then return false end
    end
    for field, c in pairs(checks) do
        if o[field] ~= nil and not TargetGame.yes(c.fn(o[field], entity, far, o)) then return false end
    end
    return true
end

--- The checks of an old option in one function.
local function check(o, label)
    for _, key in ipairs(UNKNOWN) do
        if o[key] ~= nil and not checks[key] then
            print(('[fsx_target] "%s" stays hidden: %s is not known, use canInteract or addCheck'):format(label, key))
        end
    end
    if o.excludejob == 'all' or o.excludegang == 'all' then return function() return false end end
    -- both are needed, not one of them
    local gang = o.job and o.job ~= 'all' and o.gang and o.gang ~= 'all' and merged(o.gang)
    return function(entity, far)
        if gang and not TargetFilter.groupsPass(gang, TargetGame.context().grades()) then return false end
        if not checked(o, entity, far) then return false end
        return not o.canInteract or o.canInteract(entity, far, o)
    end
end

--- The groups an old option asks for. 'all' asks for none.
local function groups(o)
    if o.job and o.job ~= 'all' then return merged(o.job) end
    return o.gang ~= 'all' and merged(o.gang) or nil
end

--- One old option as a new one. It has to be within its own reach and that
--- of its target.
local function option(o, distance, bones)
    local label = o.label or o.name
    return {
        name = o.name or label, label = label, icon = o.icon, distance = math.min(tonumber(o.distance) or distance, distance),
        bones = bones, order = o.num, groups = groups(o), notGroups = merged(o.excludejob, o.excludegang), items = o.item or o.required_item,
        canInteract = check(o, label),
        onSelect = act(o, label),
    }
end

--- The options of a target: a list, or a map in the order of its names.
local function options(t, bones)
    local list = type(t) == 'table' and type(t.options) == 'table' and t.options or {}
    local keys, out = {}, {}
    for key in pairs(list) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b)
        if math.type(a) == 'integer' and math.type(b) == 'integer' then return a < b end
        return tostring(a) < tostring(b)
    end)
    local distance = type(t) == 'table' and tonumber(t.distance) or Config.aim.distance
    for i, key in ipairs(keys) do out[i] = option(list[key], distance, bones) end
    return out
end

local function add(name, fn) api[name] = fn end

local onEntity = {} -- name of an entity zone -> the ID of its options

--- Remove what has the name: a zone, or the options of an entity zone.
local function removeZone(name)
    local gone = api.removeZone(name)
    if onEntity[name] then
        if api.remove(onEntity[name]) > 0 then gone = gone + 1 end
        onEntity[name] = nil
    end
    return gone
end

--- Add a zone in place of what had its name.
local function addZone(kind, zone)
    local old = TargetEye.registry:findZones(zone.name)
    local id, problem = api['add' .. kind .. 'Zone'](zone)
    if not id then return id, problem end
    for _, other in ipairs(old) do api.remove(other) end
    if onEntity[zone.name] then api.remove(onEntity[zone.name]) end
    onEntity[zone.name or false] = nil
    return id
end

--- A circle: a ball with `useZ`, else without a limit up and down.
local function circle(name, centre, radius, more, t)
    return {
        name = name, coords = centre, radius = radius, anyHeight = more.useZ ~= true, debug = more.debugPoly == true, options = options(t),
    }
end

add('AddCircleZone', function(name, centre, radius, more, t)
    return addZone('Sphere', circle(name, centre, radius, more or {}, t))
end)

--- A box or a polygon goes from minZ to maxZ; without one of them there is no
--- limit on that side.
local function box(name, centre, length, width, more, t)
    return {
        name = name, coords = centre, size = { x = width, y = length, z = 2.0 }, rotation = more.heading,
        anyHeight = true, minZ = more.minZ, maxZ = more.maxZ, debug = more.debugPoly == true, options = options(t),
    }
end

local function poly(name, points, more, t)
    return {
        name = name, points = points, anyHeight = true, minZ = more.minZ, maxZ = more.maxZ, debug = more.debugPoly == true,
        options = options(t),
    }
end

add('AddBoxZone', function(name, centre, length, width, more, t)
    return addZone('Box', box(name, centre, length, width, more or {}, t))
end)

add('AddPolyZone', function(name, points, more, t) return addZone('Poly', poly(name, points, more or {}, t)) end)

--- Several zones with the same options. Each is a table with `center` and
--- `radius`, with `center`, `length` and `width`, or with `points`.
add('AddComboZone', function(zones, more, t)
    local name = type(more) == 'table' and more.name or nil
    local old, made = TargetEye.registry:findZones(name), {}
    for _, z in ipairs(type(zones) == 'table' and zones or {}) do
        local id, problem
        if z.radius then
            id, problem = api.addSphereZone(circle(name, z.center, z.radius, z, t))
        elseif z.length then
            local turned = { heading = z.offsetRot or z.heading, minZ = z.minZ, maxZ = z.maxZ, debugPoly = z.debugPoly }
            id, problem = api.addBoxZone(box(name, z.center, z.length, z.width, turned, t))
        else
            id, problem = api.addPolyZone(poly(name, z.points, z, t))
        end
        if not id then
            for _, other in ipairs(made) do api.remove(other) end
            return nil, problem
        end
        made[#made + 1] = id
    end
    if #made == 0 then return nil, 'give a list of zones' end
    for _, other in ipairs(old) do api.remove(other) end
    return made[1]
end)

add('RemoveZone', removeZone)

--- A network ID when the entity has one, so the option outlives streaming.
local function addEntity(entities, t)
    local list = type(entities) == 'table' and entities or { entities }
    local id, problem
    for _, entity in ipairs(list) do
        if TargetGame.yes(DoesEntityExist(entity)) and TargetGame.yes(NetworkGetEntityIsNetworked(entity)) then
            id, problem = api.addEntity(NetworkGetNetworkIdFromEntity(entity), options(t))
        else
            id, problem = api.addLocalEntity(entity, options(t))
        end
    end
    return id, problem
end

local function removeEntity(entities, names)
    local gone = 0
    for _, entity in ipairs(type(entities) == 'table' and entities or { entities }) do
        gone = gone + (api.removeLocalEntity(entity, names) or 0)
        if TargetGame.yes(DoesEntityExist(entity)) and TargetGame.yes(NetworkGetEntityIsNetworked(entity)) then
            gone = gone + (api.removeEntity(NetworkGetNetworkIdFromEntity(entity), names) or 0)
        end
    end
    return gone
end

add('AddTargetEntity', addEntity)
add('RemoveTargetEntity', removeEntity)
add('AddEntityZone', function(name, entity, _, t)
    local id, problem = addEntity(entity, t)
    if not id then return id, problem end
    if name ~= nil then
        removeZone(name)
        onEntity[name] = id
    end
    return id
end)
add('AddTargetModel', function(models, t) return api.addModel(models, options(t)) end)
add('RemoveTargetModel', function(models, names) return api.removeModel(models, names) end)
add('AddTargetBone', function(bones, t) return api.addGlobalVehicle(options(t, bones)) end)
add('RemoveTargetBone', function(bones, names) return TargetEye.registry:removeTargets('vehicle', nil, names, bones) end)

for _, kind in ipairs({ 'Ped', 'Vehicle', 'Object', 'Player' }) do
    local function addAll(t) return api['addGlobal' .. kind](options(t)) end
    local function removeAll(names) return api['removeGlobal' .. kind](names) end
    add(kind, addAll)
    add('AddGlobal' .. kind, addAll)
    add('Remove' .. kind, removeAll)
    add('RemoveGlobal' .. kind, removeAll)
end

local TYPES = { 'Ped', 'Vehicle', 'Object' }

add('AddGlobalType', function(kind, t)
    if not TYPES[kind] then return nil, 'the type is 1, 2 or 3' end
    return api['AddGlobal' .. TYPES[kind]](t)
end)

add('RemoveGlobalType', function(kind, names)
    if not TYPES[kind] then return nil, 'the type is 1, 2 or 3' end
    return api['RemoveGlobal' .. TYPES[kind]](names)
end)

add('DisableTarget', function(on) if on then api.close() end end)
add('AllowTargeting', function(on) api.disableTargeting(on == false) end)
add('IsTargetActive', api.isActive)
add('IsTargetSuccess', function() return #TargetEye.rows > 0 end)
