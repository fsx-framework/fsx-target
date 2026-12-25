-- SPDX-License-Identifier: Apache-2.0
-- Which options a target shows. Every check reads what the client knows,
-- for display only: the player's own groups and items as the FSX client
-- SDK pushed them. A resource that acts on a choice checks again on its
-- server; nothing here authorizes anything.
--
-- judge() gives each entry one of three states:
--   'ok'       can be chosen
--   'hidden'   out of reach, another part of the entity, or canInteract
--              said no
--   'locked'   the player lacks something: `reason` says what, as a key of
--              the texts, or as `say` in the option's own words
--
-- `ctx` supplies what the game knows, each called only when needed:
--   ctx.grades()       group ID -> grade, or nil when unknown
--   ctx.duty()         the group the player is on duty for, or nil
--   ctx.itemCount()    function(itemId) -> count, or nil when unknown
--   ctx.bonePosition(entity, boneName) -> { x, y, z } or nil
--   ctx.offsetPosition(entity, offset) -> { x, y, z } or nil
--   ctx.cooldown(option) -> ms left
--   ctx.warn(option, problem)   for a failing canInteract
--   ctx.boneDistance, ctx.defaultDistance   metres
--   ctx.showUnavailable                     show what the player lacks

TargetFilter = {}

--- Group ID -> grade from the client SDK's `groups` field (a list of
--- { groupId, grade }) and `job` field ({ groupId, grade?, duty }), or nil
--- when neither is known.
function TargetFilter.grades(groups, job)
    if type(groups) ~= 'table' and type(job) ~= 'table' then return nil end
    local out = {}
    for _, m in ipairs(type(groups) == 'table' and groups or {}) do
        if type(m) == 'table' and type(m.groupId) == 'string' and math.tointeger(m.grade) then
            out[m.groupId] = math.tointeger(m.grade)
        end
    end
    if type(job) == 'table' and type(job.groupId) == 'string' and out[job.groupId] == nil then
        out[job.groupId] = math.tointeger(job.grade) or 0
    end
    return out
end

--- A counter over the client's `inventory` field, when it carries item
--- counts: `items` as a map of itemId -> count, or `items` or `stacks` as
--- a list of { itemId, quantity }. Returns function(itemId) -> count, or
--- nil when the field has no counts (the item filter is then skipped).
function TargetFilter.itemCounter(field)
    if type(field) ~= 'table' then return nil end
    local counts, known = {}, false
    local function add(id, n)
        n = math.tointeger(n)
        if type(id) == 'string' and n and n > 0 then counts[id] = (counts[id] or 0) + n end
    end
    for _, key in ipairs({ 'items', 'stacks' }) do
        local list = field[key]
        if type(list) == 'table' then
            known = true
            for k, v in pairs(list) do
                if type(v) == 'table' then
                    add(v.itemId, v.quantity or v.count)
                else
                    add(k, v)
                end
            end
        end
    end
    if not known then return nil end
    return function(id) return counts[id] or 0 end
end

--- Whether the player's `grades` meet `required` (group -> least grade):
--- any one group suffices. Unknown groups (nil) never pass.
function TargetFilter.groupsPass(required, grades)
    if not required then return true end
    if not grades then return false end
    for id, least in pairs(required) do
        local grade = grades[id]
        if grade and grade >= least then return true end
    end
    return false
end

--- Whether the player carries `required` (item -> count): all of them, or
--- any one with `any`. Without a counter the filter is skipped.
function TargetFilter.itemsPass(required, any, count)
    if not required or not count then return true end
    for id, n in pairs(required) do
        local held = count(id) >= n
        if any and held then return true end
        if not any and not held then return false end
    end
    return not any
end

local function distance(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end
TargetFilter.distance = distance

--- The bone of `entity` nearest `coords` among `names` (a set), within
--- `limit` metres: its name and its distance, or nil.
function TargetFilter.nearestBone(entity, coords, names, ctx)
    local best, bestDistance = nil, ctx.boneDistance or 1.25
    local sorted = {}
    for name in pairs(names) do sorted[#sorted + 1] = name end
    table.sort(sorted) -- ties go the same way every time
    for _, name in ipairs(sorted) do
        local at = ctx.bonePosition(entity, name)
        local d = at and distance(at, coords)
        if d and (best == nil and d <= bestDistance or d < bestDistance) then best, bestDistance = name, d end
    end
    return best, best and bestDistance or nil
end

--- Whether the point looked at is the part of the entity the option names.
--- Returns whether it is, the bone and how far that is.
local function partFits(o, target, ctx)
    if o.offset then
        local at = target.entity and ctx.offsetPosition(target.entity, o.offset)
        if not at or distance(at, target.coords) > o.offset.size then return false end
    end
    if not o.bones then return true end
    if not target.entity then return false end
    local bone, far = TargetFilter.nearestBone(target.entity, target.coords, o.bones, ctx)
    return bone ~= nil, bone, far
end

--- What the player lacks for the option, as a key of the texts, or nil.
local function lacks(o, ctx)
    if o.groups or o.notGroups then
        local grades = ctx.grades()
        if o.groups and not TargetFilter.groupsPass(o.groups, grades) then return 'groups' end
        if o.notGroups and grades and TargetFilter.groupsPass(o.notGroups, grades) then return 'groups' end
    end
    if o.onDuty then
        local duty = ctx.duty()
        if not duty or (o.groups and not o.groups[duty]) then return 'duty' end
    end
    if o.items and not TargetFilter.itemsPass(o.items, o.anyItem, ctx.itemCount()) then return 'items' end
    return nil
end

--- The option's own check: whether it allows, and its reason when it gave
--- one. An error counts as no.
local function interacts(o, target, bone, ctx)
    if not o.canInteract then return true end
    local c = target.coords
    local ok, allowed, why = pcall(o.canInteract, target.entity, target.distance, vector3(c.x, c.y, c.z), o.name, bone)
    if not ok then
        if ctx.warn then ctx.warn(o, allowed) end
        return false
    end
    return allowed ~= nil and allowed ~= false, type(why) == 'string' and why:sub(1, 160) or nil
end

--- The state of one entry for `target` ({ entity?, coords, distance }):
--- { id, option, owner, zone, anywhere, bone, boneFar, state, reason, say, wait }.
function TargetFilter.judge(entry, target, ctx)
    local o = entry.option
    local out = { id = entry.id, option = o, owner = entry.owner, zone = entry.zone, anywhere = entry.anywhere, state = 'hidden' }
    if not entry.anywhere and target.distance > (o.distance or ctx.defaultDistance or 2.0) then return out end
    local fits
    fits, out.bone, out.boneFar = partFits(o, target, ctx)
    if not fits then return out end
    local shows = o.showUnavailable
    if shows == nil then shows = ctx.showUnavailable == true end
    out.reason = lacks(o, ctx)
    if out.reason then
        out.say = o.reason
        out.state = shows and 'locked' or 'hidden'
        return out
    end
    local allowed, why = interacts(o, target, out.bone, ctx)
    if not allowed then
        out.say = why
        out.state = why and o.showUnavailable ~= false and 'locked' or 'hidden'
        return out
    end
    local left = o.cooldown and ctx.cooldown and ctx.cooldown(o) or 0
    if left > 0 then
        out.state, out.reason, out.wait = 'locked', 'cooldown', math.ceil(left / 1000)
        return out
    end
    out.state = 'ok'
    return out
end

--- Options with `nearest` give way to one of the same add whose bone is
--- closer: of a car's doors only the one looked at shows.
local function closestOnly(list)
    local best = {}
    for _, e in ipairs(list) do
        if e.option.nearest and e.boneFar and (not best[e.id] or e.boneFar < best[e.id].boneFar) then best[e.id] = e end
    end
    local out = {}
    for _, e in ipairs(list) do
        if not (e.option.nearest and e.boneFar) or best[e.id] == e then out[#out + 1] = e end
    end
    return out
end

--- The entries that show for `target`, judged: by `order`, then as added.
function TargetFilter.visible(entries, target, ctx)
    local out = {}
    for _, e in ipairs(entries) do
        local judged = TargetFilter.judge(e, target, ctx)
        if judged.state ~= 'hidden' then
            out[#out + 1] = judged
        end
    end
    out = closestOnly(out)
    for i, e in ipairs(out) do e.place = i end
    table.sort(out, function(a, b)
        local x, y = a.option.order or 0, b.option.order or 0
        if x ~= y then return x < y end
        return a.place < b.place
    end)
    return out
end

--- The rows of `menu` out of the judged entries. A row that opens a menu
--- shows only while that menu has something in it.
function TargetFilter.menu(judged, menu)
    local filled, out = { [TargetOptions.ROOT] = true }, {}
    for _, e in ipairs(judged) do filled[e.option.menuName or TargetOptions.ROOT] = true end
    for _, e in ipairs(judged) do
        local opens = e.option.openMenu
        if (e.option.menuName or TargetOptions.ROOT) == menu and (not opens or filled[opens]) then out[#out + 1] = e end
    end
    return out
end
