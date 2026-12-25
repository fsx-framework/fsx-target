-- SPDX-License-Identifier: Apache-2.0
-- Options of entities that are gone go too, because the game gives their
-- numbers to new ones. Local entities are looked at once a minute, while
-- there are any. For network IDs the server tells: a client does not know
-- about entities far away.

TargetWatch = {}

local RES = GetCurrentResourceName()
local LOOK_MS = 60000
local SEND_MS = 500
local BATCH = 128
local registry = TargetEye.registry

local looking = false

local function look()
    for _, entity in ipairs(registry:targets('entity')) do
        if not TargetGame.yes(DoesEntityExist(entity)) then registry:removeTargets('entity', entity) end
    end
    looking = #registry:targets('entity') > 0
    if looking then SetTimeout(LOOK_MS, look) end
end

--- After options for local entities were added.
function TargetWatch.entities()
    if looking then return end
    looking = true
    SetTimeout(LOOK_MS, look)
end

local told, waiting = {}, nil

--- After options for `netIds` were added: ask the server to say when they
--- are gone, many at a time.
function TargetWatch.netIds(netIds)
    if type(netIds) ~= 'table' then netIds = { netIds } end
    for _, netId in ipairs(netIds) do
        netId = math.tointeger(netId)
        if netId and not told[netId] then
            told[netId] = true
            if not waiting then
                waiting = {}
                SetTimeout(SEND_MS, function()
                    local all = waiting
                    waiting = nil
                    for i = 1, #all, BATCH do
                        TriggerServerEvent(RES .. ':watch', table.move(all, i, math.min(i + BATCH - 1, #all), 1, {}))
                    end
                end)
            end
            waiting[#waiting + 1] = netId
        end
    end
end

RegisterNetEvent(RES .. ':gone', function(netId)
    if source == '' then return end
    told[netId] = nil
    registry:removeTargets('net', netId)
end)
