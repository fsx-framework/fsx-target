-- SPDX-License-Identifier: Apache-2.0
-- Vehicle doors of the built-in options. The client that owns a vehicle
-- moves its doors, so a player's request is checked here and passed on:
-- the doors are on, the vehicle is near and not locked, and not too often.

local EVENT = GetCurrentResourceName() .. ':door'
local EVERY_MS = 300
local SIZE = 6.0       -- from the middle of a long vehicle to its doors
local LOCKED_FROM = 2
local last = {}        -- source -> when its last request came

RegisterNetEvent(EVENT, function(netId, door)
    local src = source
    local now = GetGameTimer()
    if not Config.doors.enabled or (last[src] and now - last[src] < EVERY_MS) then return end
    last[src] = now
    door = math.tointeger(door)
    if not door or door < 0 or door > 5 then return end
    local vehicle = TargetCheck.entity(src, netId, { type = 'vehicle', distance = Config.doors.distance + SIZE })
    if not vehicle or GetVehicleDoorLockStatus(vehicle) >= LOCKED_FROM or Entity(vehicle).state['fsx:locked'] == true then return end
    local owner = NetworkGetEntityOwner(vehicle)
    if owner and owner > 0 then TriggerClientEvent(EVENT, owner, math.tointeger(netId), door) end
end)

AddEventHandler('playerDropped', function() last[source] = nil end)
