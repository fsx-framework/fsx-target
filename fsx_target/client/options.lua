-- SPDX-License-Identifier: Apache-2.0
-- One option of a target: which fields it may have, and a checked copy of
-- them. Pure. docs/scripting.md lists every field.

TargetOptions = {}

local MAX_OPTIONS = 32 -- per add
local ACTIONS = { 'onSelect', 'export', 'event', 'serverEvent', 'command' }
TargetOptions.ACTIONS = ACTIONS

--- The menu every target starts in, and the name `openMenu` returns to.
TargetOptions.ROOT = ''
local HOME = 'home'

--- Whether `v` can be called: a function, or a function reference that
--- crossed an export (a table with __call).
local function callable(v)
    if type(v) == 'function' then return true end
    local mt = type(v) == 'table' and getmetatable(v)
    return type(mt) == 'table' and mt.__call ~= nil
end
TargetOptions.callable = callable

local function text(v, max)
    return type(v) == 'string' and #v >= 1 and #v <= max and v or nil
end

local function finite(n)
    return type(n) == 'number' and n == n and n > -math.huge and n < math.huge
end

--- `x`, `{ x, y }` or `{ x = n, y = n }` as a map of name -> integer, or
--- nil and why. `min` is the least integer a value may be; a listed name
--- takes `default`.
local function nameMap(v, what, default, min)
    if type(v) == 'string' then v = { v } end
    if type(v) ~= 'table' then return nil, what .. ' must be a name, a list or a map' end
    local out, count = {}, 0
    for k, n in pairs(v) do
        local name, value
        if math.type(k) == 'integer' then
            name, value = n, default
        else
            name, value = k, math.tointeger(n)
            if value == nil or value < min then
                return nil, ('%s.%s must be an integer of at least %d'):format(what, tostring(k), min)
            end
        end
        if not text(name, 64) then return nil, what .. ' names must be strings of 1 to 64 characters' end
        out[name] = value
        count = count + 1
    end
    if count == 0 then return nil, what .. ' must not be empty' end
    return out
end

local function boneSet(v)
    if type(v) == 'string' then v = { v } end
    if type(v) ~= 'table' or #v == 0 then return nil, 'bones must be a bone name or a list of them' end
    local out = {}
    for _, name in ipairs(v) do
        if not text(name, 64) then return nil, 'bones must be strings of 1 to 64 characters' end
        out[name] = true
    end
    return out
end

--- `offset` is a share of the model's size (0 to 1 on each axis);
--- `offsetAbsolute`, or `offset` with `absoluteOffset = true`, is metres
--- from the middle of the entity. Returns { x, y, z, metres, size }.
local function offset(o)
    local metres = o.offsetAbsolute ~= nil or o.absoluteOffset == true or type(o.absoluteOffset) == 'table'
        or type(o.absoluteOffset) == 'vector3'
    local at = o.offsetAbsolute or (o.absoluteOffset ~= true and o.absoluteOffset) or o.offset
    if at == nil or at == false then return nil end
    local p = TargetShapes.point(at)
    if not p then return nil, 'offset must be a position' end
    local size = o.offsetSize == nil and 1.0 or o.offsetSize
    if not finite(size) or size <= 0 or size > 50 then return nil, 'offsetSize must be a positive number of metres' end
    return { x = p.x, y = p.y, z = p.z, metres = metres, size = size + 0.0 }
end

--- A CSS colour made of nothing but a colour: #hex, a name, or rgb()/hsl().
local function colour(v)
    if type(v) ~= 'string' or #v > 48 then return nil end
    if v:match('^#%x+$') and (#v == 4 or #v == 5 or #v == 7 or #v == 9) then return v end
    if v:match('^%a+$') then return v end
    if v:match('^rgba?%([%d%s.,/%%]+%)$') or v:match('^hsla?%([%d%s.,/%%]+%)$') then return v end
    return nil
end

local function milliseconds(v, max)
    local n = finite(v) and math.floor(v) or nil
    return n and n >= 0 and n <= max and n or nil
end

local TEXTS = { name = 64, icon = 256, description = 160, reason = 160, menuName = 64, openMenu = 64 }
local FLAGS = { 'anyItem', 'onDuty', 'nearest', 'keepOpen' }

--- The plain fields: texts, flags, numbers and the colour.
local function plainFields(o, out)
    for key, max in pairs(TEXTS) do
        if o[key] ~= nil then
            out[key] = text(o[key], max)
            if not out[key] then return ('%s must be a string of 1 to %d characters'):format(key, max) end
        end
    end
    for _, key in ipairs(FLAGS) do out[key] = o[key] == true or nil end
    if o.showUnavailable ~= nil then out.showUnavailable = o.showUnavailable == true end
    local tint = o.iconColour or o.iconColor
    if tint ~= nil then
        out.iconColour = colour(tint)
        if not out.iconColour then return 'iconColour must be a colour such as #cb0219' end
    end
    if o.order ~= nil then
        if not finite(o.order) then return 'order must be a number' end
        out.order = o.order
    end
    for key, max in pairs({ hold = 60000, cooldown = 86400000 }) do
        if o[key] ~= nil then
            out[key] = milliseconds(o[key], max)
            if not out[key] then return ('%s must be 0 to %d milliseconds'):format(key, max) end
        end
    end
    if out.menuName == HOME then out.menuName = nil end
    if out.openMenu == HOME then out.openMenu = TargetOptions.ROOT end
    if o.progress ~= nil then
        if type(o.progress) ~= 'table' then return 'progress must be a table' end
        out.progress = o.progress
    end
    return nil
end

--- Who may use it and where on the entity it shows.
local function conditions(o, out)
    if o.canInteract ~= nil then
        if not callable(o.canInteract) then return 'canInteract must be a function' end
        out.canInteract = o.canInteract
    end
    local problem
    for key, least in pairs({ groups = 0, notGroups = 0, items = 1 }) do
        if o[key] ~= nil then
            out[key], problem = nameMap(o[key], key, least, least)
            if problem then return problem end
        end
    end
    if o.bones ~= nil then
        out.bones, problem = boneSet(o.bones)
        if problem then return problem end
    end
    out.offset, problem = offset(o)
    return problem
end

--- `export` names 'resource.exportName', or an export of the resource that
--- adds the option.
local function exportName(v, owner)
    if type(v) ~= 'string' or #v > 128 then return nil end
    if v:match('^[%w_%-]+%.[%w_]+$') then return v end
    return owner and v:match('^[%w_]+$') and ('%s.%s'):format(owner, v) or nil
end

local function actions(o, out, owner)
    for _, key in ipairs(ACTIONS) do
        local v = o[key]
        if v ~= nil then
            if key == 'onSelect' then
                if not callable(v) then return 'onSelect must be a function' end
            elseif key == 'export' then
                v = exportName(v, owner)
                if not v then return "export must be 'resource.exportName'" end
            elseif not text(v, 128) then
                return key .. ' must be a string of 1 to 128 characters'
            end
            out.action = out.action or key -- the first in ACTIONS order runs
            out[key] = v
        end
    end
    if not out.action and not out.openMenu then
        return 'needs onSelect, export, event, serverEvent, command or openMenu'
    end
    return nil
end

local KNOWN = {}
for name in ([[label name icon iconColour iconColor description reason distance order args groups notGroups onDuty items
    anyItem canInteract showUnavailable bones nearest offset absoluteOffset offsetAbsolute offsetSize menuName openMenu hold
    cooldown progress keepOpen onSelect export event serverEvent command]]):gmatch('%a+') do KNOWN[name] = true end

--- The script's own fields, which its action gets back, or nil.
local function ownFields(o)
    local out
    for key, value in pairs(o) do
        if type(key) == 'string' and not KNOWN[key] then
            out = out or {}
            out[key] = value
        end
    end
    return out
end

--- A checked copy of one option, or nil and why. `owner` is the resource
--- that adds it.
function TargetOptions.check(o, owner)
    if type(o) ~= 'table' then return nil, 'must be a table' end
    local label = text(o.label, 80)
    if not label then return nil, 'label must be a string of 1 to 80 characters' end
    local out = { label = label, args = o.args, own = ownFields(o) }
    if o.distance ~= nil then
        if not finite(o.distance) or o.distance <= 0 then return nil, 'distance must be a positive number of metres' end
        out.distance = o.distance + 0.0
    end
    local problem = plainFields(o, out) or conditions(o, out) or actions(o, out, owner)
    if problem then return nil, problem end
    return out
end

--- One option or a list of them, checked. Returns the list, or nil and why.
function TargetOptions.list(list, owner)
    if type(list) ~= 'table' then return nil, 'options must be an option or a list of options' end
    if list.label ~= nil then list = { list } end
    if #list == 0 or #list > MAX_OPTIONS then
        return nil, ('give 1 to %d options'):format(MAX_OPTIONS)
    end
    local out = {}
    for i, o in ipairs(list) do
        local checked, problem = TargetOptions.check(o, owner)
        if not checked then return nil, ('option %d: %s'):format(i, problem) end
        out[i] = checked
    end
    return out
end

--- What another script may read of an option: no functions.
function TargetOptions.describe(option)
    local out = {}
    for _, fields in ipairs({ option.own or {}, option }) do
        for key, value in pairs(fields) do
            if key ~= 'own' and not callable(value) then out[key] = value end
        end
    end
    return out
end
