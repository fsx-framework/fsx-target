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

local function act(o)
    if o.action then return function(data) o.action(data.entity) end end
    if type(o.event) ~= 'string' then return nil end
    local send = SEND[o.type or 'client']
    return send and function(data) send(o, data) end
end

-- Filters this package cannot check. An option with one stays hidden, so
-- that it does not show to everyone.
local UNKNOWN = { 'citizenid', 'jobType', 'excludejobType' }

--- The checks of an old option in one function, or nil without any.
local function check(o, label)
    for _, key in ipairs(UNKNOWN) do
        if o[key] ~= nil then
            print(('[fsx_target] "%s" stays hidden: %s is not known, use canInteract'):format(label, key))
            return function() return false end
        end
    end
    local gang = o.job and o.gang and merged(o.gang) -- both are needed, not one of them
    if not gang and not o.canInteract then return nil end
    return function(entity, far)
        if gang and not TargetFilter.groupsPass(gang, TargetGame.context().grades()) then return false end
        return not o.canInteract or o.canInteract(entity, far, o)
    end
end

--- One old option as a new one.
local function option(o, distance, bones)
    local label = o.label or o.name
    return {
        name = o.name or label, label = label, icon = o.icon, distance = o.distance or distance, bones = bones, order = o.num,
        groups = merged(o.job or o.gang), notGroups = merged(o.excludejob, o.excludegang), items = o.item or o.required_item,
        canInteract = check(o, label),
        onSelect = act(o),
    }
end

local function options(t, bones)
    local out = {}
    for _, o in ipairs(type(t) == 'table' and type(t.options) == 'table' and t.options or {}) do
        out[#out + 1] = option(o, t.distance, bones)
    end
    return out
end

local function add(name, fn) api[name] = fn end

add('AddCircleZone', function(name, centre, radius, more, t)
    more = more or {}
    return api.addSphereZone({ name = name, coords = centre, radius = radius, debug = more.debugPoly == true, options = options(t) })
end)

add('AddBoxZone', function(name, centre, length, width, more, t)
    more = more or {}
    local p = TargetShapes.point(centre)
    if not p then return nil, 'the centre must be a position' end
    local low, high = more.minZ or p.z - 1.0, more.maxZ or p.z + 1.0
    return api.addBoxZone({
        name = name, coords = { x = p.x, y = p.y, z = (low + high) / 2 }, size = { x = width, y = length, z = high - low },
        rotation = more.heading, debug = more.debugPoly == true, options = options(t),
    })
end)

add('AddPolyZone', function(name, points, more, t)
    more = more or {}
    local first = type(points) == 'table' and TargetShapes.point(points[1], true)
    local z = first and first.z or 0.0
    return api.addPolyZone({
        name = name, points = points, minZ = more.minZ or z - 2.0, maxZ = more.maxZ or z + 2.0,
        debug = more.debugPoly == true, options = options(t),
    })
end)

add('RemoveZone', function(name) return api.removeZone(name) end)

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
add('AddEntityZone', function(_, entity, _, t) return addEntity(entity, t) end)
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

add('AllowTargeting', function(on) api.disableTargeting(on == false) end)
add('IsTargetActive', api.isActive)
add('IsTargetSuccess', function() return #TargetEye.rows > 0 end)
