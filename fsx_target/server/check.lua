-- SPDX-License-Identifier: Apache-2.0
-- For the server scripts that act on a choice. What a client sends is a
-- request: anyone can send an event at any time, with any entity. These
-- exports say whether the player really stands where it makes sense.
--
--   checkEntity(source, netId, rules?) -> the entity, or false and a code
--   checkPoint(source, coords, distance?, bucket?) -> true, or false and a code

TargetCheck = {}

local DEFAULT_REACH = 10.0 -- the reach of the eye and the size of a car
local TYPES = { ped = 1, player = 1, vehicle = 2, object = 3 }

local function finite(n)
    return type(n) == 'number' and n == n and n > -math.huge and n < math.huge
end

local function pedOf(src)
    src = math.tointeger(tonumber(src))
    local ped = src and src > 0 and GetPlayerPed(src) or 0
    return ped ~= 0 and ped or nil, src
end

local function isPlayer(ped)
    local answer = IsPedAPlayer(ped)
    return answer == true or answer == 1
end

local function within(a, b, reach)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return dx * dx + dy * dy + dz * dz <= reach * reach
end

local function hashOf(model)
    local n = type(model) == 'string' and GetHashKey(model) or math.tointeger(model)
    return n and (n & 0xFFFFFFFF)
end

--- `rules`: `distance` in metres to the middle of the entity (10 without
--- one), `type` ped, player, vehicle or object, `model` a name or a hash.
--- Codes: NO_PLAYER, NO_ENTITY, WRONG_TYPE, WRONG_MODEL, WRONG_BUCKET,
--- TOO_FAR.
function TargetCheck.entity(source, netId, rules)
    rules = type(rules) == 'table' and rules or {}
    local ped, src = pedOf(source)
    if not ped then return false, 'NO_PLAYER' end
    netId = math.tointeger(netId)
    local entity = netId and netId > 0 and netId <= 0xFFFF and NetworkGetEntityFromNetworkId(netId) or 0
    if entity == 0 or not DoesEntityExist(entity) then return false, 'NO_ENTITY' end
    if rules.type and GetEntityType(entity) ~= TYPES[rules.type] then return false, 'WRONG_TYPE' end
    if (rules.type == 'player' or rules.type == 'ped') and isPlayer(entity) ~= (rules.type == 'player') then
        return false, 'WRONG_TYPE'
    end
    if rules.model and hashOf(rules.model) ~= GetEntityModel(entity) & 0xFFFFFFFF then return false, 'WRONG_MODEL' end
    if GetEntityRoutingBucket(entity) ~= GetPlayerRoutingBucket(src) then return false, 'WRONG_BUCKET' end
    local reach = finite(rules.distance) and rules.distance or DEFAULT_REACH
    if not within(GetEntityCoords(ped), GetEntityCoords(entity), reach) then return false, 'TOO_FAR' end
    return entity
end

--- Whether the player is within `distance` metres of `coords`, which must
--- come from the server's own data. Codes: NO_PLAYER, BAD_POINT, TOO_FAR,
--- WRONG_BUCKET.
function TargetCheck.point(source, coords, distance, bucket)
    local ped, src = pedOf(source)
    if not ped then return false, 'NO_PLAYER' end
    local ok, x, y, z = pcall(function() return coords.x, coords.y, coords.z end)
    if not ok or not finite(x) or not finite(y) or not finite(z) then return false, 'BAD_POINT' end
    if bucket and GetPlayerRoutingBucket(src) ~= bucket then return false, 'WRONG_BUCKET' end
    if not within(GetEntityCoords(ped), { x = x, y = y, z = z }, finite(distance) and distance or DEFAULT_REACH) then
        return false, 'TOO_FAR'
    end
    return true
end

exports('checkEntity', TargetCheck.entity)
exports('checkPoint', TargetCheck.point)
