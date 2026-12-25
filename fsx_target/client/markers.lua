-- SPDX-License-Identifier: Apache-2.0
-- Small marks over the world: on zones nearby, and over the person looked
-- at. The outline of the vehicle or object looked at is here too.
--
-- choose() picks the zones, at most every interval of the eye; draw() runs
-- each frame while there is something to draw. With markers.when "always"
-- they also show while the eye is closed: one thread, which looks for
-- zones twice a second and draws only while some are near.

TargetMarkers = { list = {} }

local DICT = 'fsx_target_marks'
local STYLES = { 'dot', 'ring', 'diamond', 'square', 'arrow' }
local LOOK_MS = 500
local HEAD = 31086 -- SKEL_Head
local OVER_HEAD = 0.4
local marks = TargetMarkers
local loaded = false
local plain, bright, arrow = {}, {}, {} -- colours of the marks, the one looked at, the arrow

local function load()
    if loaded then return end
    loaded = true
    local txd = CreateRuntimeTxd(DICT)
    for _, name in ipairs(STYLES) do CreateRuntimeTextureFromImage(txd, name, ('images/%s.png'):format(name)) end
end

--- The numbers of a #rrggbb colour; the accent of the server without one.
local function rgb(hex)
    if hex == '' then
        local ok, theme = pcall(function() return exports.fsx_lib:getTheme() end)
        hex = ok and type(theme) == 'table' and theme.accent or '#cb0219'
    end
    local r, g, b = tostring(hex):match('^#(%x%x)(%x%x)(%x%x)$')
    if not r then return 203, 2, 25 end
    return tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
end
marks.rgb = rgb

--- Whether anyone in the player's groups could use the zone.
local function usable(zone, ctx)
    for _, e in ipairs(TargetEye.registry:lookup('zone', zone.id)) do
        local o = e.option
        if not o.groups or ctx.showUnavailable or TargetFilter.groupsPass(o.groups, ctx.grades()) then return true end
    end
    return false
end

--- Pick the zones to mark around `me`: the nearest, at most markers.max.
--- `at` is the point looked at, if any.
function marks.choose(me, at)
    marks.list = {}
    local m = Config.markers
    if m.style == 'none' then return end
    local ctx, found = TargetGame.context(), {}
    for _, zone in ipairs(TargetEye.registry:zonesNear(me, m.range + 0.0)) do
        if zone.marker and usable(zone, ctx) then
            local c = zone.shape.center
            found[#found + 1] = {
                x = c.x, y = c.y, z = c.z, far = TargetFilter.distance(me, c),
                on = at ~= nil and TargetShapes.contains(zone.shape, at),
            }
        end
    end
    table.sort(found, function(a, b) return a.far < b.far end)
    for i = 1, math.min(#found, m.max) do marks.list[i] = found[i] end
    if #found > 0 then plain, bright = { rgb(m.colour) }, { rgb(m.colourFound) } end
end

local function sprite(name, x, y, z, px, r, g, b, a)
    local high = px / 1080
    SetDrawOrigin(x + 0.0, y + 0.0, z + 0.0, 0)
    DrawSprite(DICT, name, 0.0, 0.0, high / GetAspectRatio(false), high + 0.0, 0.0, r, g, b, a)
    ClearDrawOrigin()
end

--- Draw the chosen zones once.
function marks.draw()
    if #marks.list == 0 then return end
    load()
    local m = Config.markers
    for _, p in ipairs(marks.list) do
        local fade = 1.0 - 0.7 * math.min(1.0, p.far / m.range)
        if p.on then
            sprite(m.style, p.x, p.y, p.z, m.size * 1.25, bright[1], bright[2], bright[3], 255)
        else
            sprite(m.style, p.x, p.y, p.z, m.size, plain[1], plain[2], plain[3], math.floor(220 * fade))
        end
    end
end

-- ------------------------------------------------------------ the entity looked at

local shown -- { entity, person }

--- Highlight `target`'s entity, or nothing without one.
function marks.highlight(target)
    local entity = Config.highlight.enabled and target and target.entity or nil
    if shown and shown.entity == entity then return end
    if shown and not shown.person and TargetGame.yes(DoesEntityExist(shown.entity)) then SetEntityDrawOutline(shown.entity, false) end
    shown = nil
    if not entity then return end
    shown = { entity = entity, person = target.type == 'ped' or target.type == 'player' }
    arrow = { rgb(Config.highlight.colour) }
    if shown.person then return end
    SetEntityDrawOutlineColor(arrow[1], arrow[2], arrow[3], 255)
    SetEntityDrawOutlineShader(1)
    SetEntityDrawOutline(entity, true)
end

--- The game cannot outline people: an arrow over the head, each frame.
function marks.drawHighlight()
    if not shown or not shown.person or not TargetGame.yes(DoesEntityExist(shown.entity)) then return end
    load()
    local at = GetPedBoneCoords(shown.entity, HEAD, 0.0, 0.0, 0.0)
    sprite('arrow', at.x, at.y, at.z + OVER_HEAD, 26, arrow[1], arrow[2], arrow[3], 235)
end

-- ------------------------------------------------------------ while the eye is closed

local running = false

local function wanted()
    return Config.markers.when == 'always' and Config.markers.style ~= 'none' and TargetEye.registry.zoneCount > 0
end

local function loop()
    local nextLook = 0
    while wanted() do
        if TargetEye.held then
            Wait(LOOK_MS) -- the eye draws them itself
        else
            local now = GetGameTimer()
            if now >= nextLook then
                nextLook = now + LOOK_MS
                marks.choose(TargetGame.vec(GetEntityCoords(PlayerPedId())))
            end
            if #marks.list == 0 then
                Wait(LOOK_MS)
            else
                marks.draw()
                Wait(0)
            end
        end
    end
    running = false
end

--- Start the thread when the settings ask for it and there are zones.
function marks.watch()
    if running or not wanted() then return end
    running = true
    CreateThread(loop)
end

FSXOptions.onChange(marks.watch)
