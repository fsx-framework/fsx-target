-- SPDX-License-Identifier: Apache-2.0
-- What scripts added: checked options by what they target, one ID per add,
-- and removal by ID, by target and option name, or by the resource that
-- added them. No natives: the model hash function comes in `opts`.
--
-- Kinds and their keys:
--   entity   a local entity handle          addLocalEntity
--   net      a network ID                   addEntity
--   model    a model hash (unsigned 32 bit) addModel
--   ped, vehicle, object, player, any       'all'   addGlobal*
--   zone     the zone's own ID              add*Zone
-- Each bucket keeps entries { id, option, owner, zone? } in the order added.

TargetRegistry = {}
TargetRegistry.__index = TargetRegistry

local GLOBAL_KEY = 'all'
local GLOBAL_KINDS = { ped = true, vehicle = true, object = true, player = true, any = true }
local KINDS = { entity = 'entity', net = 'network ID', model = 'model' }
local MAX_KEYS = 256 -- entities or models per add
local CELL = 32.0    -- metres; zones are found through a grid on the ground
local MAX_CELLS = 36 -- a zone over more of them is looked at every time

-- Vehicle door bones and the door index the game gives each.
TargetRegistry.DOORS = {
    door_dside_f = 0, door_pside_f = 1, door_dside_r = 2, door_pside_r = 3, bonnet = 4, boot = 5,
}

--- An unsigned 32-bit model hash from a name or a number, or nil.
local function modelKey(model, hash)
    if type(model) == 'string' and #model > 0 and #model <= 64 then model = hash(model) end
    local n = math.tointeger(model)
    return n and (n & 0xFFFFFFFF) or nil
end

function TargetRegistry.new(opts)
    return setmetatable({
        hash = opts and opts.hash or function() return nil end,
        nextId = 0,
        buckets = {}, -- kind -> key -> { entry, ... }
        records = {}, -- id -> { id, kind, keys, owner, count, zone? }
        zones = {},   -- id -> zone
        grid = {},    -- 'x:y' -> id -> zone
        wide = {},    -- id -> zone, for the largest
        zoneCount = 0,
    }, TargetRegistry)
end

--- The keys of an add or remove for `kind`, or nil and why.
function TargetRegistry:keys(kind, targets)
    if GLOBAL_KINDS[kind] then return { GLOBAL_KEY } end
    if type(targets) ~= 'table' then targets = { targets } end
    if #targets == 0 or #targets > MAX_KEYS then return nil, ('give 1 to %d targets'):format(MAX_KEYS) end
    local out = {}
    for i, t in ipairs(targets) do
        local key
        if kind == 'model' then
            key = modelKey(t, self.hash)
        else
            key = math.tointeger(t)
            if key and key <= 0 then key = nil end
        end
        if not key then return nil, ('target %d is not a valid %s'):format(i, KINDS[kind]) end
        out[#out + 1] = key
    end
    return out
end

-- ------------------------------------------------------------ the grid

local function cells(zone)
    local c, r = zone.shape.center, zone.shape.bound
    local x1, x2 = math.floor((c.x - r) / CELL), math.floor((c.x + r) / CELL)
    local y1, y2 = math.floor((c.y - r) / CELL), math.floor((c.y + r) / CELL)
    if (x2 - x1 + 1) * (y2 - y1 + 1) > MAX_CELLS then return nil end
    local out = {}
    for x = x1, x2 do
        for y = y1, y2 do out[#out + 1] = ('%d:%d'):format(x, y) end
    end
    return out
end

local function place(self, zone)
    zone.cells = cells(zone)
    self.zones[zone.id] = zone
    self.zoneCount = self.zoneCount + 1
    if not zone.cells then
        self.wide[zone.id] = zone
        return
    end
    for _, cell in ipairs(zone.cells) do
        self.grid[cell] = self.grid[cell] or {}
        self.grid[cell][zone.id] = zone
    end
end

local function unplace(self, zone)
    self.zones[zone.id], self.wide[zone.id] = nil, nil
    self.zoneCount = self.zoneCount - 1
    for _, cell in ipairs(zone.cells or {}) do
        self.grid[cell][zone.id] = nil
        if next(self.grid[cell]) == nil then self.grid[cell] = nil end
    end
end

--- Zones whose cells lie within `range` of `p` and that `keep` accepts, by ID.
local function around(self, p, range, keep)
    local seen, out = {}, {}
    local function look(zones)
        for id, zone in pairs(zones or {}) do
            if not seen[id] then
                seen[id] = true
                if keep(zone) then out[#out + 1] = zone end
            end
        end
    end
    look(self.wide)
    for x = math.floor((p.x - range) / CELL), math.floor((p.x + range) / CELL) do
        for y = math.floor((p.y - range) / CELL), math.floor((p.y + range) / CELL) do
            look(self.grid[('%d:%d'):format(x, y)])
        end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

--- Zones that contain point `p`, by ID.
function TargetRegistry:zonesAt(p)
    return around(self, p, 0.0, function(zone) return TargetShapes.contains(zone.shape, p) end)
end

--- Where the line from `a` to `b` crosses the nearest zone with `through`
--- within `range` metres of `me`, or nil.
function TargetRegistry:crossed(a, b, me, range)
    local best, gap
    for _, zone in ipairs(around(self, me, range, function(z) return z.through end)) do
        local p = TargetShapes.crossed(zone.shape, a, b)
        local d = p and TargetFilter.distance(me, p)
        if d and d <= range and (not gap or d < gap) then best, gap = p, d end
    end
    return best
end

--- Zones whose middle is within `range` metres of `p`, by ID.
function TargetRegistry:zonesNear(p, range)
    return around(self, p, range, function(zone)
        local c = zone.shape.center
        local dx, dy, dz = c.x - p.x, c.y - p.y, c.z - p.z
        return dx * dx + dy * dy + dz * dz <= range * range
    end)
end

--- Zones to outline: all with `all`, else those added with debug = true.
function TargetRegistry:debugZones(all)
    local out = {}
    for _, z in pairs(self.zones) do
        if all or z.debug then out[#out + 1] = z end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

-- ------------------------------------------------------------ add

local function insert(self, record, list)
    local buckets = self.buckets[record.kind] or {}
    self.buckets[record.kind] = buckets
    for _, key in ipairs(record.keys) do
        buckets[key] = buckets[key] or {}
        for _, option in ipairs(list) do
            table.insert(buckets[key], { id = record.id, option = option, owner = record.owner, zone = record.zone })
            record.count = record.count + 1
        end
    end
    self.records[record.id] = record
end

--- Whether two options are for the same parts of their target.
local function sameBones(a, b)
    for bone in pairs(a or {}) do if not (b and b[bone]) then return false end end
    for bone in pairs(b or {}) do if not (a and a[bone]) then return false end end
    return true
end

--- A resource that adds an option again under the same name on the same
--- target, and the same part of it, replaces its earlier one.
local function dropNamesakes(self, record, list)
    local named = {}
    for _, option in ipairs(list) do
        if option.name then named[#named + 1] = option end
    end
    if #named == 0 then return end
    local function replaced(old)
        for _, new in ipairs(named) do
            if new.name == old.name and sameBones(new.bones, old.bones) then return true end
        end
        return false
    end
    for _, key in ipairs(record.keys) do
        self:filter(record.kind, key, function(e)
            return e.id == record.id or e.owner ~= record.owner or not replaced(e.option)
        end)
    end
end

function TargetRegistry:allocate()
    self.nextId = self.nextId + 1
    return self.nextId
end

--- Add `list` (one option or a list) for `targets` of `kind`. Returns the
--- new ID, or nil and why.
function TargetRegistry:add(kind, targets, list, owner)
    if not GLOBAL_KINDS[kind] and not KINDS[kind] then return nil, 'unknown target kind' end
    local keys, problem = self:keys(kind, targets)
    if not keys then return nil, problem end
    local checked
    checked, problem = TargetOptions.list(list, owner)
    if not checked then return nil, problem end
    local record = { id = self:allocate(), kind = kind, keys = keys, owner = owner, count = 0 }
    insert(self, record, checked)
    dropNamesakes(self, record, checked)
    return record.id
end

--- Add a zone of shape `kind` (sphere, box, poly) from `def`, whose
--- `options` it carries. Returns the zone's ID, or nil and why.
function TargetRegistry:addZone(kind, def, owner)
    local shape, problem = TargetShapes.build(kind, def)
    if not shape then return nil, problem end
    if def.name ~= nil and (type(def.name) ~= 'string' or #def.name < 1 or #def.name > 64) then
        return nil, 'name must be a string of 1 to 64 characters'
    end
    local checked
    checked, problem = TargetOptions.list(def.options, owner)
    if not checked then return nil, problem end
    local id = self:allocate()
    local zone = {
        id = id, name = def.name, shape = shape, debug = def.debug == true, owner = owner, through = def.through == true,
        marker = def.marker ~= false and def.drawSprite ~= false,
    }
    place(self, zone)
    insert(self, { id = id, kind = 'zone', keys = { id }, owner = owner, count = 0, zone = zone }, checked)
    return id
end

--- Give the add `id` other options; its targets and its ID stay. True, or
--- nil and why.
function TargetRegistry:replace(id, list)
    local record = self.records[math.tointeger(id) or false]
    if not record then return nil, 'there is no such ID' end
    local checked, problem = TargetOptions.list(list, record.owner)
    if not checked then return nil, problem end
    for _, key in ipairs(record.keys) do
        local bucket, kept = self.buckets[record.kind][key] or {}, {}
        for _, e in ipairs(bucket) do
            if e.id ~= record.id then kept[#kept + 1] = e end
        end
        self.buckets[record.kind][key] = kept
    end
    record.count = 0
    insert(self, record, checked)
    return true
end

-- ------------------------------------------------------------ remove

--- Drop the entries of `key` in `kind` that `keep(entry)` refuses.
--- Returns how many went.
function TargetRegistry:filter(kind, key, keep)
    local bucket = self.buckets[kind]
    local list = bucket and bucket[key]
    if not list then return 0 end
    local kept, removed = {}, 0
    for _, e in ipairs(list) do
        if keep(e) then
            kept[#kept + 1] = e
        else
            removed = removed + 1
            local record = self.records[e.id]
            if record then
                record.count = record.count - 1
                if record.count <= 0 then
                    self.records[e.id] = nil
                    if record.zone then unplace(self, record.zone) end
                end
            end
        end
    end
    bucket[key] = #kept > 0 and kept or nil
    return removed
end

--- Remove everything one add made. Returns how many options went.
function TargetRegistry:remove(id)
    local record = self.records[math.tointeger(id) or false]
    if not record then return 0 end
    local removed = 0
    for _, key in ipairs(record.keys) do
        removed = removed + self:filter(record.kind, key, function(e) return e.id ~= record.id end)
    end
    return removed
end

--- A name or a list of them as a set, nil without any.
local function setOf(names)
    if names == nil then return nil end
    local out = {}
    for _, n in ipairs(type(names) == 'table' and names or { names }) do out[n] = true end
    return out
end

--- Remove options of `kind` for `targets`: those named in `names` (a name
--- or a list), or all of them; with `bones` only those of these parts.
--- Returns how many went, or nil and why.
function TargetRegistry:removeTargets(kind, targets, names, bones)
    local keys, problem = self:keys(kind, targets)
    if not keys then return nil, problem end
    local named, parts = setOf(names), setOf(bones)
    local function goes(option)
        if named and not named[option.name] then return false end
        if not parts then return true end
        for bone in pairs(option.bones or {}) do if parts[bone] then return true end end
        return false
    end
    local removed = 0
    for _, key in ipairs(keys) do
        removed = removed + self:filter(kind, key, function(e) return not goes(e.option) end)
    end
    return removed
end

--- The IDs of the zones with this ID or name.
function TargetRegistry:findZones(which)
    local id = math.tointeger(which)
    if id then return self.zones[id] and { id } or {} end
    local ids = {}
    if type(which) == 'string' then
        for zoneId, z in pairs(self.zones) do
            if z.name == which then ids[#ids + 1] = zoneId end
        end
    end
    return ids
end

--- Remove zones by ID or by name. Returns how many zones went.
function TargetRegistry:removeZone(which)
    local ids = self:findZones(which)
    for _, id in ipairs(ids) do self:remove(id) end
    return #ids
end

--- Remove everything resource `owner` added. Returns how many adds went.
function TargetRegistry:removeOwner(owner)
    local ids = {}
    for id, record in pairs(self.records) do
        if record.owner == owner then ids[#ids + 1] = id end
    end
    for _, id in ipairs(ids) do self:remove(id) end
    return #ids
end

-- ------------------------------------------------------------ read

--- The entries for one key of `kind` (a shared list: do not change it).
function TargetRegistry:lookup(kind, key)
    local bucket = self.buckets[kind]
    if kind == 'model' then key = modelKey(key, self.hash) end
    if GLOBAL_KINDS[kind] then key = GLOBAL_KEY end
    return bucket and key ~= nil and bucket[key] or {}
end

--- The keys of `kind` that have options.
function TargetRegistry:targets(kind)
    local out = {}
    for key in pairs(self.buckets[kind] or {}) do out[#out + 1] = key end
    return out
end
