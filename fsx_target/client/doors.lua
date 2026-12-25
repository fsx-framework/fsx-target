-- SPDX-License-Identifier: Apache-2.0
-- The built-in options of vehicles: open or close the door, the hood or
-- the trunk the player looks at. The game lets only the client that owns
-- the vehicle move them, so for another player's the server passes the
-- request on after its own checks (server/doors.lua).

local RES = GetCurrentResourceName()
local EVENT = RES .. ':door'
local yes = TargetGame.yes
local HOOD, TRUNK = 4, 5
local END_SHARE = 0.5 -- of the half length: from there on it is the front or the rear
local LOCKED_FROM = 2 -- lock states from 2 on keep the doors shut

-- `side`: the end of the bone names; `rear`: behind the hinge of the rear door.
local DOORS = {
    {
        name = 'door_front_left', door = 0, icon = 'car-door', side = 'dside', rear = false,
        bones = { 'door_dside_f', 'handle_dside_f', 'seat_dside_f' },
    },
    {
        name = 'door_front_right', door = 1, icon = 'car-door', side = 'pside', rear = false,
        bones = { 'door_pside_f', 'handle_pside_f', 'seat_pside_f' },
    },
    {
        name = 'door_rear_left', door = 2, icon = 'car-door', side = 'dside', rear = true,
        bones = { 'door_dside_r', 'handle_dside_r', 'seat_dside_r' },
    },
    {
        name = 'door_rear_right', door = 3, icon = 'car-door', side = 'pside', rear = true,
        bones = { 'door_pside_r', 'handle_pside_r', 'seat_pside_r' },
    },
    { name = 'hood', door = HOOD, icon = 'hood', bone = 'bonnet' },
    { name = 'trunk', door = TRUNK, icon = 'trunk', bone = 'boot' },
}

local function along(vehicle, p) return GetOffsetFromEntityGivenWorldCoords(vehicle, p.x + 0.0, p.y + 0.0, p.z + 0.0).y end

--- Whether `coords` is behind the hinge of the rear door on that side, or
--- nil without a rear door at the side: on a van the seat is ahead of it.
local function behindHinge(vehicle, coords, side)
    local hinge = TargetGame.bonePosition(vehicle, ('door_%s_r'):format(side))
    local seat = TargetGame.bonePosition(vehicle, ('seat_%s_r'):format(side))
    if not hinge or not seat then return nil end
    local edge = along(vehicle, hinge)
    if along(vehicle, seat) >= edge then return nil end
    return along(vehicle, coords) < edge
end

--- Whether `coords` is at the end of the vehicle where `bone` is: the hood
--- of some cars is at the back.
local function atEnd(vehicle, coords, bone)
    local at = TargetGame.bonePosition(vehicle, bone)
    if not at then return false end
    local low, high = GetModelDimensions(GetEntityModel(vehicle))
    local middle, half = (low.y + high.y) / 2, (high.y - low.y) / 2
    local looked = along(vehicle, coords) - middle
    if math.abs(looked) < half * END_SHARE then return false end
    return (looked > 0) == (along(vehicle, at) > middle)
end

local function canUse(vehicle, coords, d)
    if yes(IsPedInAnyVehicle(PlayerPedId(), false)) then return false end
    if GetVehicleDoorLockStatus(vehicle) >= LOCKED_FROM or Entity(vehicle).state['fsx:locked'] == true then return false end
    if not yes(GetIsDoorValid(vehicle, d.door)) or yes(IsVehicleDoorDamaged(vehicle, d.door)) then return false end
    if d.bone then return atEnd(vehicle, coords, d.bone) end
    local behind = behindHinge(vehicle, coords, d.side)
    return behind == nil or behind == d.rear
end

--- Open a shut door and shut an open one.
local function move(vehicle, door)
    if GetVehicleDoorAngleRatio(vehicle, door) > 0.0 then
        SetVehicleDoorShut(vehicle, door, false)
    else
        SetVehicleDoorOpen(vehicle, door, false, false)
    end
end

local function use(data, door)
    if not data.entity then return end
    if not data.netId or yes(NetworkHasControlOfEntity(data.entity)) then return move(data.entity, door) end
    TriggerServerEvent(EVENT, data.netId, door)
end

-- The server's request to the client that owns the vehicle.
RegisterNetEvent(EVENT, function(netId, door)
    if source == '' or not yes(NetworkDoesNetworkIdExist(netId)) then return end
    local vehicle = NetworkGetEntityFromNetworkId(netId)
    if vehicle ~= 0 and yes(NetworkHasControlOfEntity(vehicle)) then move(vehicle, door) end
end)

local id

local function options()
    local out = {}
    for i, d in ipairs(DOORS) do
        out[i] = {
            name = d.name, label = TargetPage.text('door.' .. d.name), icon = d.icon, distance = Config.doors.distance,
            bones = d.bones, nearest = d.bones ~= nil, order = 50,
            canInteract = function(vehicle, _, coords) return canUse(vehicle, coords, d) end,
            onSelect = function(data) use(data, d.door) end,
        }
    end
    return out
end

local function set()
    if id then TargetEye.registry:remove(id) end
    id = Config.doors.enabled and TargetEye.registry:add('vehicle', nil, options(), RES) or nil
end

set()
FSXOptions.onChange(function(changed)
    if changed['doors.enabled'] or changed['doors.distance'] then set() end
end)
