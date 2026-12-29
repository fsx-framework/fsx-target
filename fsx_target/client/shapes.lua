-- SPDX-License-Identifier: Apache-2.0
-- Zone shapes for fsx_target: checked definitions, point-in-shape tests
-- and outlines for debug drawing. Pure maths on plain { x, y, z } tables;
-- no natives.
--
--   sphere  { coords, radius? }  radius 2 m without one
--   box     { coords, size? = { x, y, z }, rotation? }  2 m each way without
--           a size; rotation in degrees about the vertical axis, as a heading
--   poly    { points, minZ?, maxZ?, thickness? }  points in order around
--           the outline (3 to 64); without minZ and maxZ the prism spans
--           `thickness` (default 4 m) around the points' mean height
--
-- With `anyHeight = true` a zone has no top and no bottom: only the place on
-- the ground counts, and `minZ` or `maxZ` alone may limit one side. Its
-- middle and outline then lie at the height that is known, or 0.

TargetShapes = {}

local MAX_POINTS = 64
local MAX_EXTENT = 500.0 -- metres; a zone is a place, not a region
local DEFAULT_LENGTH = 2.0
local RING = 16          -- segments per circle of a sphere's outline

local function finite(n)
    return type(n) == 'number' and n == n and n > -math.huge and n < math.huge
end

--- A position as { x, y, z } from a table or a vector (x, y and z, or 1, 2
--- and 3), or nil. `z` may be absent when `flat` is set.
local function point(v, flat)
    local kind = type(v)
    if kind ~= 'table' and kind ~= 'vector2' and kind ~= 'vector3' and kind ~= 'vector4' then
        return nil
    end
    local ok, x, y, z = pcall(function()
        if kind == 'table' then
            return v.x or v[1], v.y or v[2], v.z or v[3]
        end
        if kind == 'vector2' then
            return v.x, v.y, nil
        end
        return v.x, v.y, v.z
    end)
    if not ok or not finite(x) or not finite(y) then
        return nil
    end
    if z == nil and flat then
        return { x = x + 0.0, y = y + 0.0 }
    end
    if not finite(z) then
        return nil
    end
    return { x = x + 0.0, y = y + 0.0, z = z + 0.0 }
end
TargetShapes.point = point

local function positive(n, limit)
    return finite(n) and n > 0 and n <= limit
end

local function sphere(def)
    local c = point(def.coords)
    if not c then return nil, 'coords must be a position' end
    local radius = def.radius == nil and DEFAULT_LENGTH or def.radius
    if not positive(radius, MAX_EXTENT) then return nil, 'radius must be a positive number of metres' end
    return { kind = 'sphere', center = c, radius = radius + 0.0, bound = radius + 0.0 }
end

local function box(def)
    local c = point(def.coords)
    if not c then return nil, 'coords must be a position' end
    local size = def.size == nil and { x = DEFAULT_LENGTH, y = DEFAULT_LENGTH, z = DEFAULT_LENGTH } or point(def.size)
    if not size or not positive(size.x, MAX_EXTENT) or not positive(size.y, MAX_EXTENT) or not positive(size.z, MAX_EXTENT) then
        return nil, 'size must be three positive lengths in metres'
    end
    local rotation = def.rotation == nil and 0.0 or def.rotation
    if not finite(rotation) then return nil, 'rotation must be a number of degrees' end
    local rad = math.rad(rotation)
    local half = { x = size.x / 2, y = size.y / 2, z = size.z / 2 }
    return {
        kind = 'box', center = c, half = half, rotation = rotation + 0.0,
        cos = math.cos(rad), sin = math.sin(rad),
        bound = math.sqrt(half.x * half.x + half.y * half.y + half.z * half.z),
    }
end

local function poly(def)
    if type(def.points) ~= 'table' then return nil, 'points must be a list of positions' end
    local n = #def.points
    if n < 3 or n > MAX_POINTS then return nil, ('points must hold 3 to %d positions'):format(MAX_POINTS) end
    local pts, cx, cy, zsum, zcount = {}, 0.0, 0.0, 0.0, 0
    for i = 1, n do
        local p = point(def.points[i], true)
        if not p then return nil, ('point %d must be a position'):format(i) end
        pts[i] = p
        cx, cy = cx + p.x, cy + p.y
        if p.z then zsum, zcount = zsum + p.z, zcount + 1 end
    end
    cx, cy = cx / n, cy / n
    local minZ, maxZ = def.minZ, def.maxZ
    if minZ ~= nil or maxZ ~= nil then
        if not finite(minZ) or not finite(maxZ) or maxZ < minZ then
            return nil, 'minZ and maxZ must both be numbers, minZ <= maxZ'
        end
    else
        if zcount == 0 then return nil, 'give the points a height, or minZ and maxZ' end
        local thickness = def.thickness == nil and 4.0 or def.thickness
        if not positive(thickness, MAX_EXTENT) then return nil, 'thickness must be a positive number of metres' end
        local mid = zsum / zcount
        minZ, maxZ = mid - thickness / 2, mid + thickness / 2
    end
    local reach = 0.0
    for _, p in ipairs(pts) do
        local dx, dy = p.x - cx, p.y - cy
        reach = math.max(reach, math.sqrt(dx * dx + dy * dy))
    end
    if reach > MAX_EXTENT then return nil, 'the polygon is too large' end
    local mz, hz = (minZ + maxZ) / 2, (maxZ - minZ) / 2
    return {
        kind = 'poly', points = pts, minZ = minZ + 0.0, maxZ = maxZ + 0.0,
        center = { x = cx, y = cy, z = mz }, bound = math.sqrt(reach * reach + hz * hz),
    }
end

local BUILD = { sphere = sphere, box = box, poly = poly }

--- `v` with the height `z` when it has none.
local function raised(v, z)
    local p = point(v, true)
    return p and { x = p.x, y = p.y, z = p.z or z } or v
end

--- The shape of a zone with `anyHeight`.
local function tall(fn, def)
    local low, high = def.minZ, def.maxZ
    if (low ~= nil and not finite(low)) or (high ~= nil and not finite(high)) or (low and high and high < low) then
        return nil, 'minZ and maxZ must be numbers, minZ <= maxZ'
    end
    local z = low or high or 0.0
    local copy = { coords = raised(def.coords, z), radius = def.radius, size = def.size, rotation = def.rotation }
    if type(def.points) == 'table' then
        copy.points = {}
        for i, p in ipairs(def.points) do copy.points[i] = raised(p, z) end
    end
    local shape, problem = fn(copy)
    if not shape then return nil, problem end
    shape.tall, shape.low, shape.high = true, low, high
    return shape
end

--- A checked shape of `kind` from a zone definition, or nil and why.
function TargetShapes.build(kind, def)
    local fn = BUILD[kind]
    if not fn then return nil, 'unknown zone kind' end
    if type(def) ~= 'table' then return nil, 'the zone must be a table' end
    if def.anyHeight == true then return tall(fn, def) end
    return fn(def)
end

--- Whether (x, y) lies inside the polygon `pts` (crossing number; a point
--- on an edge may fall either side).
local function insidePolygon(pts, x, y)
    local inside, j = false, #pts
    for i = 1, #pts do
        local a, b = pts[i], pts[j]
        if (a.y > y) ~= (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x then
            inside = not inside
        end
        j = i
    end
    return inside
end
TargetShapes.insidePolygon = insidePolygon

--- Whether point `p` ({ x, y, z }) lies inside `shape` (edges included).
function TargetShapes.contains(shape, p)
    local c = shape.center
    local dx, dy, dz = p.x - c.x, p.y - c.y, p.z - c.z
    if shape.tall then
        if (shape.low and p.z < shape.low) or (shape.high and p.z > shape.high) then return false end
        dz = 0.0
    end
    if dx * dx + dy * dy + dz * dz > shape.bound * shape.bound + 1e-9 then
        return false
    end
    if shape.kind == 'sphere' then
        return true -- the bound is the radius
    elseif shape.kind == 'box' then
        local h = shape.half
        if math.abs(dz) > h.z + 1e-9 then return false end
        -- into the box's own axes: rotate back by its heading
        local lx = dx * shape.cos + dy * shape.sin
        local ly = -dx * shape.sin + dy * shape.cos
        return math.abs(lx) <= h.x + 1e-9 and math.abs(ly) <= h.y + 1e-9
    end
    if not shape.tall and (p.z < shape.minZ or p.z > shape.maxZ) then return false end
    return insidePolygon(shape.points, p.x, p.y)
end

local function at(x, y, z)
    return { x = x, y = y, z = z }
end

--- The point of the line from `a` to `b` that is nearest to the middle of
--- `shape`, when it lies inside.
function TargetShapes.crossed(shape, a, b)
    local c = shape.center
    local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
    local long = dx * dx + dy * dy + dz * dz
    local t = long > 0 and ((c.x - a.x) * dx + (c.y - a.y) * dy + (c.z - a.z) * dz) / long or 0
    t = math.max(0, math.min(1, t))
    local p = at(a.x + dx * t, a.y + dy * t, a.z + dz * t)
    return TargetShapes.contains(shape, p) and p or nil
end

--- The corners of a box: bottom four, then top four, counter-clockwise.
function TargetShapes.corners(shape)
    local c, h, cs, sn = shape.center, shape.half, shape.cos, shape.sin
    local out = {}
    for _, z in ipairs({ -h.z, h.z }) do
        for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
            local lx, ly = q[1] * h.x, q[2] * h.y
            out[#out + 1] = at(c.x + lx * cs - ly * sn, c.y + lx * sn + ly * cs, c.z + z)
        end
    end
    return out
end

--- Line segments that outline `shape`, each { from, to }: a box's twelve
--- edges, a prism's floor, roof and uprights, a sphere's three great
--- circles.
function TargetShapes.outline(shape)
    local lines = {}
    local function line(a, b) lines[#lines + 1] = { a, b } end
    if shape.kind == 'box' then
        local k = TargetShapes.corners(shape)
        for i = 1, 4 do
            local j = i % 4 + 1
            line(k[i], k[j])
            line(k[i + 4], k[j + 4])
            line(k[i], k[i + 4])
        end
    elseif shape.kind == 'poly' then
        local pts, n = shape.points, #shape.points
        for i = 1, n do
            local a, b = pts[i], pts[i % n + 1]
            line(at(a.x, a.y, shape.minZ), at(b.x, b.y, shape.minZ))
            line(at(a.x, a.y, shape.maxZ), at(b.x, b.y, shape.maxZ))
            line(at(a.x, a.y, shape.minZ), at(a.x, a.y, shape.maxZ))
        end
    else
        local c, r = shape.center, shape.radius
        local function ring(f)
            for i = 0, RING - 1 do
                local a0, a1 = 2 * math.pi * i / RING, 2 * math.pi * (i + 1) / RING
                line(f(math.cos(a0) * r, math.sin(a0) * r), f(math.cos(a1) * r, math.sin(a1) * r))
            end
        end
        ring(function(u, v) return at(c.x + u, c.y + v, c.z) end)
        ring(function(u, v) return at(c.x + u, c.y, c.z + v) end)
        ring(function(u, v) return at(c.x, c.y + u, c.z + v) end)
    end
    return lines
end
