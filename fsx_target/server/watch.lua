-- SPDX-License-Identifier: Apache-2.0
-- Tells a client when an entity it has options for is gone, so that they
-- do not show on the next entity with the same network ID.

local RES = GetCurrentResourceName()
local BATCH = 128
local MAX_PER_PLAYER = 2048

local watchers = {} -- netId -> source -> true
local counts = {}   -- source -> how many it watches

RegisterNetEvent(RES .. ':watch', function(netIds)
    local src = source
    if type(netIds) ~= 'table' then return end
    for i = 1, math.min(#netIds, BATCH) do
        local netId = math.tointeger(netIds[i])
        if (counts[src] or 0) >= MAX_PER_PLAYER then return end
        if netId and netId > 0 and netId <= 0xFFFF and not (watchers[netId] and watchers[netId][src]) then
            watchers[netId] = watchers[netId] or {}
            watchers[netId][src] = true
            counts[src] = (counts[src] or 0) + 1
        end
    end
end)

AddEventHandler('entityRemoved', function(entity)
    local netId = NetworkGetNetworkIdFromEntity(entity)
    local list = watchers[netId]
    if not list then return end
    watchers[netId] = nil
    for src in pairs(list) do
        counts[src] = counts[src] - 1
        TriggerClientEvent(RES .. ':gone', src, netId)
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    counts[src] = nil
    for netId, list in pairs(watchers) do
        list[src] = nil
        if next(list) == nil then watchers[netId] = nil end
    end
end)
