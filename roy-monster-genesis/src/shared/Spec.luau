--!nonstrict
-- Baukasten für Grafikdaten. Ein Modell besteht aus Gelenken und Teilen, noch ohne Roblox-Instanzen.
-- Vorne ist -Z, oben ist +Y. Drehungen in Grad, Reihenfolge Y, X, Z (CFrame.fromOrientation).
local Spec = {}
Spec.__index = Spec

function Spec.new(seed)
	return setmetatable({ joints = {}, order = {}, parts = {}, seed = seed or 7 }, Spec)
end

function Spec:rnd(a, b)
	self.seed = (self.seed * 16807) % 2147483647
	return a + (b - a) * (self.seed / 2147483647)
end

function Spec:joint(name, parent, x, y, z, rx, ry, rz)
	self.joints[name] = { name = name, parent = parent, x = x, y = y, z = z, rx = rx or 0, ry = ry or 0, rz = rz or 0 }
	table.insert(self.order, name)
	return name
end

-- shape: Block, Ball (Ellipsoid), Cyl (Achse Y), Wedge
function Spec:add(j, shape, sx, sy, sz, x, y, z, color, mat, rx, ry, rz, o)
	local part = { j = j, s = shape, sx = sx, sy = sy, sz = sz, x = x, y = y, z = z, rx = rx or 0, ry = ry or 0, rz = rz or 0, c = color, m = mat or "SmoothPlastic" }
	if o ~= nil then
		for k, v in pairs(o) do
			part[k] = v
		end
	end
	table.insert(self.parts, part)
	return part
end

-- Spiegelbildliches Paar an derselben Verbindung
function Spec:pair(j, shape, sx, sy, sz, x, y, z, color, mat, rx, ry, rz, o)
	self:add(j, shape, sx, sy, sz, x, y, z, color, mat, rx, ry, rz, o)
	self:add(j, shape, sx, sy, sz, -x, y, z, color, mat, rx, -(ry or 0), -(rz or 0), o)
end

-- Kristallsplitter: Schaft mit Dachspitze, Ursprung am Fuß
function Spec:shard(j, w, h, x, y, z, color, mat, rx, ry, rz, o)
	rx, ry, rz = rx or 0, ry or 0, rz or 0
	-- Richtung der lokalen Y-Achse nach Drehung in der Reihenfolge Y, X, Z
	local a, b, c = math.rad(rx), math.rad(ry), math.rad(rz)
	local ux = -math.cos(b) * math.sin(c) + math.sin(b) * math.sin(a) * math.cos(c)
	local uy = math.cos(a) * math.cos(c)
	local uz = math.sin(b) * math.sin(c) + math.cos(b) * math.sin(a) * math.cos(c)
	local body, tip = h * 0.62, h * 0.38
	self:add(j, "Block", w, body, w, x + ux * body / 2, y + uy * body / 2, z + uz * body / 2, color, mat, rx, ry, rz, o)
	local m = body + tip / 2
	-- zwei Keile bilden die Spitze; Versatz entlang der lokalen Z-Achse
	local vx, vy, vz = math.sin(b) * math.cos(a), -math.sin(a), math.cos(b) * math.cos(a)
	for s = -1, 1, 2 do
		local q = s * w / 4
		self:add(j, "Wedge", w, tip, w / 2, x + ux * m + vx * q, y + uy * m + vy * q, z + uz * m + vz * q, color, mat, if s < 0 then rx else -rx, if s < 0 then ry else ry + 180, if s < 0 then rz else -rz, o)
	end
end

return Spec
