-- SPDX-License-Identifier: Apache-2.0
-- What the eye reads from the game: the point looked at and the entity
-- there, bones and parts of a model, the player's groups and items, and
-- whether the player may use the eye now.

TargetGame = {}

local WORLD, OBJECTS = 1, 16
local FLAGS = WORLD | 2 | 4 | 8 | OBJECTS -- world, vehicles, peds, ragdolls, objects
local IGNORE = 7                 -- glass, see-through and non-colliding
local SOLID = 4                  -- the same with glass: a screen is glass too
local WIDE_TRIES = 10            -- frames the wide ray may take
local TOUCHING = 0.15            -- metres; what lies on a wall is not behind it
local SUNK, STANDS_OUT = 0.1, 0.3 -- metres an object set into a wall lies behind and before it
local TYPES = { [1] = 'ped', [2] = 'vehicle', [3] = 'object' }

--- A native's BOOL answer: true and 1 mean yes.
local function yes(v) return v == true or v == 1 end
TargetGame.yes = yes

local function vec(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0 }
end
TargetGame.vec = vec

-- ------------------------------------------------------------ the ray

--- The unit vector the camera looks along, from its rotation in degrees.
local function forward(rot)
    local pitch, yaw = math.rad(rot.x), math.rad(rot.z)
    local flat = math.abs(math.cos(pitch))
    return { x = -math.sin(yaw) * flat, y = math.cos(yaw) * flat, z = math.sin(pitch) }
end
TargetGame.forward = forward

--- Where the ray starts and ends for the player at `me`.
local function line(me)
    local from = vec(GetFinalRenderedCamCoord())
    local dir = forward(GetFinalRenderedCamRot(2))
    local reach = TargetFilter.distance(from, me) + Config.aim.distance
    return from, { x = from.x + dir.x * reach, y = from.y + dir.y * reach, z = from.z + dir.z * reach }
end

TargetGame.line = line

--- The object set into the wall that the ray from `a` to `b` met at `wall`,
--- and where. Cash machines are such objects: the wall of some buildings
--- lies just before them, and others are seen through at the screen.
local function setIn(a, b, wall, ped)
    local probe = StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, OBJECTS, ped, SOLID)
    local _, hit, at, _, entity = GetShapeTestResult(probe)
    if not yes(hit) or not TYPES[GetEntityType(entity)] then return nil end
    local behind = TargetFilter.distance(a, at) - TargetFilter.distance(a, wall)
    if behind > SUNK or behind < -STANDS_OUT then return nil end
    return vec(at), entity
end

--- The point the camera looks at and the entity there (0 for none), or nil.
function TargetGame.look(ped, me)
    local a, b = line(me)
    local probe = StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, FLAGS, ped, IGNORE)
    local _, hit, coords, _, entity = GetShapeTestResult(probe)
    if not yes(hit) then return nil end
    if not TYPES[GetEntityType(entity or 0)] then
        local at, object = setIn(a, b, coords, ped)
        if at then return at, object end
    end
    return vec(coords), entity or 0
end

--- The first thing on the ray's way whatever it is made of, or nil. `look`
--- goes through glass, leaves and wire to what is behind them.
function TargetGame.lookAtAll(ped, me)
    local a, b = line(me)
    local probe = StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, FLAGS, ped, SOLID)
    local _, hit, coords, _, entity = GetShapeTestResult(probe)
    if not yes(hit) or not TYPES[GetEntityType(entity or 0)] then return nil end
    return vec(coords), entity
end

--- Whether the world is between the camera at `a` and the point `b`.
local function covered(a, b, ped)
    local probe = StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, WORLD, ped, IGNORE)
    local _, hit, at = GetShapeTestResult(probe)
    return yes(hit) and TargetFilter.distance(at, b) > TOUCHING
end

--- The same with a ray `radius` metres wide, for things that are hard to
--- hit. Nothing behind a wall. Takes a few frames; call it in a thread.
function TargetGame.lookWide(ped, me, radius)
    local a, b = line(me)
    local probe = StartShapeTestCapsule(a.x, a.y, a.z, b.x, b.y, b.z, radius + 0.0, FLAGS & ~WORLD, ped, IGNORE)
    for _ = 1, WIDE_TRIES do
        local status, hit, coords, _, entity = GetShapeTestResult(probe)
        if status ~= 1 then
            if not yes(hit) or covered(a, coords, ped) then return nil end
            return vec(coords), entity or 0
        end
        Wait(0)
    end
    return nil
end

--- The target at `coords` with `entity` (0 for none).
function TargetGame.target(coords, entity, me)
    local target = { coords = coords, distance = TargetFilter.distance(me, coords) }
    if entity == 0 or not yes(DoesEntityExist(entity)) then return target end
    local kind = TYPES[GetEntityType(entity)]
    if not kind then return target end
    if kind == 'ped' and yes(IsPedAPlayer(entity)) then kind = 'player' end
    target.entity, target.type = entity, kind
    target.model = GetEntityModel(entity) & 0xFFFFFFFF
    target.at = vec(GetEntityCoords(entity))
    if yes(NetworkGetEntityIsNetworked(entity)) then target.netId = NetworkGetNetworkIdFromEntity(entity) end
    return target
end

--- Bring a target up to date: how far it is now, and the point on an
--- entity that moved. False once the entity is gone.
function TargetGame.follow(target)
    if target.entity then
        if not yes(DoesEntityExist(target.entity)) then return false end
        local at, c = vec(GetEntityCoords(target.entity)), target.coords
        target.coords = { x = c.x + at.x - target.at.x, y = c.y + at.y - target.at.y, z = c.z + at.z - target.at.z }
        target.at = at
    end
    target.distance = TargetFilter.distance(vec(GetEntityCoords(PlayerPedId())), target.coords)
    return true
end

-- ------------------------------------------------------------ parts

local function bonePosition(entity, name)
    local index = GetEntityBoneIndexByName(entity, name)
    if index == nil or index == -1 then return nil end
    return vec(GetWorldPositionOfEntityBone(entity, index))
end
TargetGame.bonePosition = bonePosition

--- Where an option's offset lies on this entity.
local function offsetPosition(entity, o)
    local x, y, z = o.x, o.y, o.z
    if not o.metres then
        local low, high = GetModelDimensions(GetEntityModel(entity))
        x, y, z = low.x + (high.x - low.x) * x, low.y + (high.y - low.y) * y, low.z + (high.z - low.z) * z
    end
    return vec(GetOffsetFromEntityInWorldCoords(entity, x + 0.0, y + 0.0, z + 0.0))
end

-- ------------------------------------------------------------ the player

local known = {} -- what the client SDK said, until it changes

local function field(name)
    if type(FSX) ~= 'table' or type(FSX.client) ~= 'table' or not FSX.client.get then return nil end
    return FSX.client.get(name)
end

local function remember(key, read)
    if known[key] == nil then known[key] = { value = read() } end
    return known[key].value
end

local function forget() known = {} end
if type(FSX) == 'table' and type(FSX.client) == 'table' and FSX.client.on then
    FSX.client.on('changed', forget)
    FSX.client.on('loaded', forget)
    FSX.client.on('unloaded', forget)
end

local cooldowns = FSXKit.cooldowns()
TargetGame.cooldowns = cooldowns

local warned = setmetatable({}, { __mode = 'k' })
local function warn(option, problem)
    if warned[option] then return end
    warned[option] = true
    print(('[fsx_target] canInteract of "%s" failed: %s'):format(option.label, tostring(problem)))
end

--- What TargetFilter needs from the game and the client SDK.
function TargetGame.context()
    return {
        grades = function()
            return remember('grades', function() return TargetFilter.grades(field('groups'), field('job')) end)
        end,
        duty = function()
            return remember('duty', function()
                local job = field('job')
                return type(job) == 'table' and yes(job.duty) and job.groupId or nil
            end)
        end,
        itemCount = function()
            return remember('items', function() return TargetFilter.itemCounter(field('inventory')) end)
        end,
        cooldown = function(option) return cooldowns.left(option) end,
        bonePosition = bonePosition,
        offsetPosition = offsetPosition,
        warn = warn,
        boneDistance = Config.aim.bone,
        defaultDistance = Config.aim.reach,
        showUnavailable = Config.list.unavailable,
    }
end

--- One of the exports in `block.checks` ("resource.export, ...") says yes.
local function otherChecks()
    for resource, name in Config.block.checks:gmatch('([%w_%-]+)%.([%w_]+)') do
        if GetResourceState(resource) == 'started' then
            local ok, answer = pcall(function() return exports[resource][name](exports[resource]) end)
            if ok and yes(answer) then return true end
        end
    end
    return false
end

local function busy()
    local ok, active = pcall(function()
        return yes(exports.fsx_lib:isProgressActive()) or yes(exports.fsx_lib:isSkillCheckActive())
    end)
    return ok and active
end

--- Whether the player cannot use the eye now.
function TargetGame.blocked(ped)
    local block = Config.block
    return yes(IsPauseMenuActive())
        or (block.dead and yes(IsEntityDead(ped)))
        or (block.cuffed and yes(IsPedCuffed(ped)))
        or (block.vehicle and yes(IsPedInAnyVehicle(ped, false)))
        or (block.swimming and yes(IsPedSwimming(ped)))
        or (block.busy and busy())
        or otherChecks()
end
