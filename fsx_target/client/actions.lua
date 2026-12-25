-- SPDX-License-Identifier: Apache-2.0
-- What a selected option does. An option names one action, and the first
-- present in this order runs:
--   onSelect(data)            a function of the resource that added it
--   export = 'res.name'       exports.res:name(data)
--   event = 'name'            TriggerEvent(name, data) on this client
--   serverEvent = 'name'      TriggerServerEvent(name, payload): the data
--                             with the network ID as its entity
--   command = 'text'          ExecuteCommand(text)
-- `data` describes the selection: the option's name, label and args, the
-- entity (handle, network ID, model, type), the point looked at and its
-- distance, the zone, and the bone with its door index.
--
-- A server event is a request from a client: its handler finds the actor
-- from `source` and checks reach and rights itself.

TargetActions = {}

local MAX_DEPTH = 6
local PLAIN = { string = true, number = true, boolean = true, vector2 = true, vector3 = true, vector4 = true }

--- A copy of `v` with only strings, numbers, booleans, vectors and tables
--- of them, so it can cross the network as plain data.
local function plain(v, depth)
    if PLAIN[type(v)] then return v end
    if type(v) ~= 'table' or depth > MAX_DEPTH or getmetatable(v) ~= nil then return nil end
    local out = {}
    for k, x in pairs(v) do
        local tk = type(k)
        if tk == 'string' or tk == 'number' then out[k] = plain(x, depth + 1) end
    end
    return out
end
TargetActions.plain = function(v) return plain(v, 1) end

-- What the eye says about a choice; an option cannot say it instead.
local RESERVED = {
    resource = true, entity = true, netId = true, model = true, type = true, coords = true, zone = true, zoneId = true, bone = true,
    door = true,
}

--- The data handlers receive for `entry` ({ option, owner, zone, bone }) chosen
--- on `target` ({ entity?, netId?, model?, type?, coords, distance }).
function TargetActions.data(entry, target)
    local o, zone, c = entry.option, entry.zone, target.coords
    local data = {
        name = o.name,
        label = o.label,
        args = o.args,
        resource = entry.owner,
        entity = target.entity,
        netId = target.netId,
        model = target.model,
        type = target.type,
        coords = vector3(c.x, c.y, c.z),
        distance = target.distance,
        zone = zone and (zone.name or zone.id) or nil,
        zoneId = zone and zone.id or nil,
        bone = entry.bone,
        door = entry.bone and TargetRegistry.DOORS[entry.bone] or nil,
    }
    for key, value in pairs(o.own or {}) do
        if not RESERVED[key] then data[key] = value end
    end
    return data
end

--- The data as a server event carries it: plain values, and as `entity`
--- the network ID (0 without one), because a local handle means nothing
--- on the server.
function TargetActions.serverPayload(data)
    local out = plain(data, 1)
    out.entity = data.netId or 0
    return out
end

local RUN = {
    onSelect = function(o, data) o.onSelect(data) end,
    export = function(o, data)
        local resource, name = o.export:match('^([^.]+)%.(.+)$')
        local proxy = exports[resource]
        proxy[name](proxy, data) -- exports.resource:name(data)
    end,
    event = function(o, data) TriggerEvent(o.event, data) end,
    serverEvent = function(o, data) TriggerServerEvent(o.serverEvent, TargetActions.serverPayload(data)) end,
    command = function(o) ExecuteCommand(o.command) end,
}

--- Run the option's action with `data`. Returns true and the action's
--- kind, or false, the kind and the error.
function TargetActions.run(option, data)
    local kind = option.action
    if not kind then return true end
    local ok, problem = pcall(RUN[kind], option, data)
    if not ok then return false, kind, problem end
    return true, kind
end
