-- SPDX-License-Identifier: Apache-2.0
-- For owners and developers: outlines of the zones, and with debug.enabled
-- the point looked at and what is there, on the screen.

TargetDebug = {}

local COLOUR = { 203, 2, 25, 200 }
local registry = TargetEye.registry
local drawing, seen, point = false, '', nil

local function near(a, b, range)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return dx * dx + dy * dy + dz * dz <= range * range
end

--- Each frame while a zone is to be outlined (debug.enabled, or a zone
--- added with debug = true): its edges, if its centre is in range.
function TargetDebug.outlines()
    if drawing or #registry:debugZones(Config.debug.enabled) == 0 then return end
    drawing = true
    CreateThread(function()
        local r, g, b, a = table.unpack(COLOUR)
        while true do
            local zones = registry:debugZones(Config.debug.enabled)
            if #zones == 0 then break end
            local me = GetEntityCoords(PlayerPedId())
            for _, zone in ipairs(zones) do
                if near(zone.shape.center, me, Config.debug.range + zone.shape.bound) then
                    zone.lines = zone.lines or TargetShapes.outline(zone.shape)
                    for _, line in ipairs(zone.lines) do
                        local p, q = line[1], line[2]
                        DrawLine(p.x, p.y, p.z, q.x, q.y, q.z, r, g, b, a)
                    end
                end
            end
            Wait(0)
        end
        drawing = false
    end)
end

local function describe(target)
    local c = target.coords
    local lines = { ('vector3(%.2f, %.2f, %.2f)  %.2f m'):format(c.x, c.y, c.z, target.distance) }
    if target.entity then
        lines[2] = ('%s %d  %s  0x%08X'):format(target.type, target.entity, GetEntityArchetypeName(target.entity) or '', target.model)
        lines[3] = ('network ID %s  heading %.1f'):format(target.netId or '-', GetEntityHeading(target.entity))
    end
    for _, zone in ipairs(registry:zonesAt(c)) do
        lines[#lines + 1] = ('zone %d %s (%s)'):format(zone.id, zone.name or '', zone.owner or '')
    end
    return lines
end

--- What the eye found, for the panel in the corner of the page.
function TargetDebug.show(target)
    point = Config.debug.enabled and not target.nothing and target.coords or nil
    local lines = point and describe(target) or {}
    local text = table.concat(lines, '\n')
    if text == seen then return end
    seen = text
    TargetPage.send('debug', { lines = lines })
end

--- One frame of the eye: a ball at the point looked at.
function TargetDebug.draw()
    if not point then return end
    DrawMarker(28, point.x + 0.0, point.y + 0.0, point.z + 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.06, 0.06, 0.06,
        COLOUR[1], COLOUR[2], COLOUR[3], COLOUR[4], false, false, 2, false, nil, nil, false)
end

AddEventHandler('fsx_target:active', function(on)
    if on then return end
    point = nil
    if seen ~= '' then
        seen = ''
        TargetPage.send('debug', { lines = {} })
    end
end)

FSXOptions.onChange(TargetDebug.outlines)
