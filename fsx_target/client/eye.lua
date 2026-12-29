-- SPDX-License-Identifier: Apache-2.0
-- The eye. Its key opens it; while it is open a ray from the camera finds
-- what the player looks at every aim.interval ms, and the options of that
-- show in a list. A click puts the cursor in the list, or with
-- choose.mode "direct" picks the marked row.
--
-- While the eye is closed nothing runs: no thread, no timer. While it is
-- open, one thread looks at the interval and one runs each frame to hold
-- off attacks and to draw the marks.
--
-- Messages to the page:
--   eye { on }                       opened or closed
--   options { token, rows, focus }   what the eye sees now
--   cursor { on, release }           the cursor is in the list; the key whose
--                                    release closes the eye, if one does
--   focus { index }                  the marked row, without a cursor
--   fill { index, ms }               a row that is being held, 0 for none
--   picked                           a choice went through
-- The page answers with the callbacks `select` { token, index }, `back`,
-- `blur` (the cursor leaves the list) and `close`.

local RES = GetCurrentResourceName()
local ROOT = TargetOptions.ROOT
local MAX_ROWS = 40
local yes, vec = TargetGame.yes, TargetGame.vec

TargetEye = {
    registry = TargetRegistry.new({ hash = GetHashKey }),
    held = false,   -- the eye is open
    cursor = false, -- the cursor is in the list
    off = {},       -- resource -> true, from disableTargeting(true)
    run = 0,        -- one number per opening; old loops see it change
    token = 0,      -- one number per list sent to the page
    sent = '',      -- what the page shows, as one string
    target = nil,   -- what the ray hit: { entity?, netId?, model?, type?, coords, distance }
    judged = {},    -- every option that shows for it, of all its menus
    rows = {},      -- those of the open menu
    menu = ROOT,
    trail = {},     -- the menus before this one
    index = 0,      -- the marked row, without a cursor; 0 before there is one
}
local eye = TargetEye
local registry = eye.registry
local send = TargetPage.send

-- ------------------------------------------------------------ the list

local function rowText(e)
    local o = e.option
    return ('%d:%s:%s:%s:%s:%s'):format(e.id or 0, o.label, o.icon or '', e.state, e.reason or e.say or '', e.wait or '')
end

--- One row as the page draws it.
local function rowOf(e)
    local o = e.option
    local why
    if e.state == 'locked' then
        why = e.say or TargetPage.text('locked.' .. (e.reason or 'other')):gsub('{seconds}', tostring(e.wait or 0))
    end
    return {
        label = o.label, description = o.description, icon = o.icon, colour = o.iconColour,
        hold = o.hold, menu = o.openMenu ~= nil and not e.back or nil, back = e.back, reason = why,
    }
end

--- The first row the player can choose, not the one that leads back.
local function firstUsable()
    for i, e in ipairs(eye.rows) do
        if e.state == 'ok' and not e.back then return i end
    end
    return 1
end

--- Where `row` is in the list now, or nil once it is gone.
function eye.find(row)
    for i, e in ipairs(eye.rows) do
        if row and (e.option == row.option and e.id == row.id or e.back and row.back) then return i end
    end
    return nil
end

--- Start over at the top: another target or another menu.
local function restart(menu)
    eye.menu, eye.index, eye.sent = menu, 0, ''
end

--- Send the rows of the open menu when they changed. The mark stays on its
--- row while the list changes around it.
local function show()
    local rows = TargetFilter.menu(eye.judged, eye.menu)
    if #rows == 0 and eye.menu ~= ROOT then
        eye.trail = {}
        restart(ROOT)
        rows = TargetFilter.menu(eye.judged, ROOT)
    end
    if eye.menu ~= ROOT then
        table.insert(rows, 1, { back = true, state = 'ok', option = { label = TargetPage.text('menu.back'), icon = 'back' } })
    end
    for i = #rows, MAX_ROWS + 1, -1 do rows[i] = nil end
    local marked = eye.rows[eye.index]
    eye.rows = rows
    local parts, out = { eye.menu }, {}
    for i, e in ipairs(rows) do parts[i + 1], out[i] = rowText(e), rowOf(e) end
    local key = table.concat(parts, '|')
    if key == eye.sent then return end
    eye.sent, eye.token = key, eye.token + 1
    local at = eye.find(marked)
    eye.index = at and rows[at].state == 'ok' and at or firstUsable()
    send('options', { token = eye.token, rows = out, focus = eye.index })
end

local function append(out, list, anywhere)
    for _, e in ipairs(list) do
        out[#out + 1] = anywhere and { id = e.id, option = e.option, owner = e.owner, anywhere = true } or e
    end
end

--- Every option of the target: the entity's own, its network ID's, its
--- model's, its type's and each zone's around the point.
local function offers(target)
    local out = {}
    if target.entity then
        append(out, registry:lookup('entity', target.entity))
        if target.netId then append(out, registry:lookup('net', target.netId)) end
        append(out, registry:lookup('model', target.model))
        append(out, registry:lookup(target.type, 'all'))
    end
    if not target.nothing then
        for _, zone in ipairs(registry:zonesAt(target.coords)) do append(out, registry:lookup('zone', zone.id)) end
    end
    return out
end

--- Those, then the options that show everywhere.
local function candidates(target)
    local out = offers(target)
    append(out, registry:lookup('any', 'all'), true)
    return out
end

--- Work out the options of `target` and show them.
local function judge(target)
    eye.target = target
    eye.judged = TargetFilter.visible(candidates(target), target, TargetGame.context())
    show()
    TargetMarkers.highlight(#eye.judged > 0 and target or nil)
end

--- What a menu belongs to: an entity, or the zones at the point.
local function place(target)
    return target.entity or target.zones
end

--- The target the ray finds now. Looking past everything is a target too,
--- without an entity or a zone.
local function find()
    local ped = PlayerPedId()
    local me = vec(GetEntityCoords(ped))
    local coords, entity = TargetGame.look(ped, me)
    local target = coords and TargetGame.target(coords, entity, me)
    if target and target.distance > Config.aim.distance then target = nil end
    if not (target and target.entity) then
        -- Between the bars of a door: the zone counts, not the wall behind.
        local a, b = TargetGame.line(me)
        local at = registry:crossed(a, coords or b, me, Config.aim.distance)
        if at and #registry:zonesAt(target and target.coords or b) == 0 then target = TargetGame.target(at, 0, me) end
    end
    if not target or #offers(target) == 0 then
        -- a plant or a wire fence before it may have some
        local at, thing = TargetGame.lookAtAll(ped, me)
        local other = at and TargetGame.target(at, thing, me)
        if other and other.distance <= Config.aim.distance and #offers(other) > 0 then return other, me end
    end
    if Config.aim.assist > 0 and not (target and (target.entity or #registry:zonesAt(target.coords) > 0)) then
        local at, wide = TargetGame.lookWide(ped, me, Config.aim.assist)
        local other = at and TargetGame.target(at, wide, me)
        if other and other.entity and other.distance <= Config.aim.distance then target = other end
    end
    return target or { coords = me, distance = 0.0, nothing = true }, me
end

--- Look once and show what is there.
function eye.scan()
    local run = eye.run
    local target, me = find()
    if eye.run ~= run or eye.cursor then return end -- closed, or clicked, meanwhile
    local ids = {}
    if not target.nothing then
        for i, zone in ipairs(registry:zonesAt(target.coords)) do ids[i] = zone.id end
    end
    target.zones = table.concat(ids, ',')
    if not eye.target or place(eye.target) ~= place(target) then
        eye.trail = {}
        restart(ROOT)
    end
    judge(target)
    TargetMarkers.choose(me, not target.nothing and target.coords or nil)
    if TargetDebug then TargetDebug.show(target) end
end

--- While the cursor is in the list the target stays; its options follow
--- how far it is and what the player has.
local function refresh()
    if not eye.target or not TargetGame.follow(eye.target) then return eye.blur() end
    judge(eye.target)
    if #eye.rows == 0 then eye.blur() end
end

-- ------------------------------------------------------------ open and close

--- Take the cursor out of the list; the eye stays open.
function eye.blur()
    if not eye.cursor then return false end
    eye.cursor = false
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    send('cursor', { on = false })
    return true
end

--- Close the eye and the list. Returns whether it was open.
function eye.close()
    if not eye.held then return false end
    eye.held = false
    eye.run = eye.run + 1 -- the loops of this opening end
    eye.blur()
    eye.target, eye.judged, eye.rows, eye.sent = nil, {}, {}, ''
    eye.menu, eye.trail, eye.index = ROOT, {}, 0
    TargetMarkers.highlight(nil)
    TargetMarkers.list = {}
    send('eye', { on = false })
    TriggerEvent('fsx_target:active', false)
    return true
end

--- Put the cursor in the list, while it has rows.
function eye.focus()
    if not eye.held or eye.cursor or #eye.rows == 0 then return false end
    eye.cursor = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true) -- the key's release still reaches the game
    SetCursorLocation(Config.eye.x / 100, Config.eye.y / 100)
    send('cursor', { on = true, release = Config.key.mode == 'hold' and TargetInput.keyName() or nil })
    return true
end

--- Look at the interval while open.
local function looks(run)
    while eye.run == run do
        if TargetGame.blocked(PlayerPedId()) or (not eye.cursor and yes(IsNuiFocused())) then
            eye.close()
            return
        end
        if eye.cursor then refresh() else eye.scan() end
        Wait(Config.aim.interval)
    end
end

--- Open the eye. Returns whether it opened.
function eye.open()
    if eye.held or next(eye.off) or yes(IsNuiFocused()) or TargetGame.blocked(PlayerPedId()) then return false end
    eye.held = true
    eye.run = eye.run + 1
    send('eye', { on = true })
    TriggerEvent('fsx_target:active', true)
    local run = eye.run
    CreateThread(function() looks(run) end)
    CreateThread(function() TargetInput.frames(run) end)
    return true
end

--- `owner` turns the eye off (closing it) until it says false or stops.
function eye.disable(owner, on)
    eye.off[owner] = on == true or nil
    if on == true then eye.close() end
end

-- ------------------------------------------------------------ choosing

local function run(e, data)
    local ok, kind, problem = TargetActions.run(e.option, data)
    if not ok then
        print(('[fsx_target] %s of "%s" failed: %s'):format(kind, e.option.label, tostring(problem)))
    end
end

--- Do what the row says, after its progress bar when it has one.
local function act(e, data)
    TriggerEvent('fsx_target:selected', TargetActions.plain(data))
    CreateThread(function()
        if not e.option.progress then return run(e, data) end
        local ok, started = pcall(function()
            return exports.fsx_lib:progressAsync(e.option.progress, function(done)
                if done then run(e, data) end
            end)
        end)
        if not ok or not started then
            print(('[fsx_target] the progress of "%s" did not start'):format(e.option.label))
        end
    end)
end

function eye.back()
    if eye.menu == ROOT then return false end
    restart(table.remove(eye.trail) or ROOT)
    show()
    return true
end

local function openMenu(name)
    if name == ROOT then
        eye.trail = {}
    else
        eye.trail[#eye.trail + 1] = eye.menu
    end
    restart(name)
    show()
end

--- Choose a row, checked again now: still there, still in reach, still
--- allowed. Returns true, or nil and a code.
function eye.choose(index)
    local row, target = eye.rows[index], eye.target
    if not eye.held or not row or not target then return nil, 'INVALID_ARGUMENT' end
    if row.back then
        send('picked')
        return eye.back()
    end
    if not target.nothing and not TargetGame.follow(target) then return nil, 'GONE' end
    local entry = { id = row.id, option = row.option, owner = row.owner, zone = row.zone, anywhere = row.anywhere }
    local now = TargetFilter.judge(entry, target, TargetGame.context())
    if now.state ~= 'ok' then return nil, 'UNAVAILABLE' end
    local o, data = row.option, TargetActions.data(now, target)
    TargetGame.cooldowns.start(o, o.cooldown)
    send('picked')
    if o.openMenu then
        openMenu(o.openMenu)
    elseif not (o.keepOpen or Config.choose.stay) then
        eye.close()
    end
    if o.action then act(now, data) end
    return true
end

RegisterNUICallback('select', function(data, cb)
    if type(data) ~= 'table' or not eye.cursor or math.tointeger(data.token) ~= eye.token then
        return cb({ ok = false, code = 'STALE' })
    end
    local ok, code = eye.choose(math.tointeger(data.index) or 0)
    if not ok and code == 'GONE' then eye.close() end
    cb({ ok = ok == true, code = code })
end)

local function answer(name, does)
    RegisterNUICallback(name, function(_, cb)
        does()
        cb({ ok = true })
    end)
end

answer('back', eye.back)
answer('blur', eye.blur)
answer('close', eye.close)

AddEventHandler('onResourceStop', function(name)
    if name == RES then
        TargetMarkers.highlight(nil)
        if eye.cursor or TargetPage.drawer then SetNuiFocus(false, false) end
        return
    end
    eye.off[name] = nil
    -- A resource's options go with it: their functions died with it.
    if registry:removeOwner(name) > 0 and eye.held then
        eye.judged = {}
        if eye.cursor then eye.close() else show() end
    end
end)
