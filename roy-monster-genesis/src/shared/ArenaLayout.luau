--!strict
-- Grundrisse der drei Dungeons in lokalen Koordinaten. Der Weg führt entlang +Z.
-- Server, Client und Vorschau benutzen dieselben Maße für Wände, Sicht und Bewegung.
local ArenaLayout = {}

ArenaLayout.doorHalf = 7

-- rooms: { halbe Breite, Beginn, Ende }, pillars: { x, z, Radius }
ArenaLayout.byEgg = {
	glut = {
		rooms = { { 22, 0, 46 }, { 25, 46, 104 }, { 32, 104, 172 } },
		pillars = { { -12, 22, 2.6 }, { 13, 30, 2.6 }, { -14, 84, 3 }, { 14, 84, 3 }, { -17, 124, 3 }, { 17, 124, 3 } },
		altars = { { -9, 60 }, { 9, 60 } },
		crystals = { { -23, 144 }, { 23, 144 } },
		boss = { 0, 148 },
	},
	frost = {
		rooms = { { 18, 0, 50 }, { 30, 50, 104 }, { 30, 104, 176 } },
		pillars = { { 0, 27, 3 }, { -20, 78, 3 }, { 20, 78, 3 }, { 0, 90, 2.4 }, { -15, 126, 2.6 }, { 15, 126, 2.6 }, { -15, 160, 2.6 }, { 15, 160, 2.6 } },
		altars = { { -10, 64 }, { 10, 64 } },
		crystals = { { -23, 143 }, { 23, 143 } },
		boss = { 0, 150 },
	},
	shadow = {
		rooms = { { 27, 0, 44 }, { 21, 44, 106 }, { 35, 106, 176 } },
		pillars = { { -15, 16, 2.4 }, { 15, 16, 2.4 }, { 0, 32, 2.4 }, { -11, 80, 2.4 }, { 11, 90, 2.4 }, { -24, 128, 3 }, { 24, 128, 3 }, { 0, 168, 2.4 } },
		altars = { { -9, 58 }, { 9, 58 } },
		crystals = { { -26, 150 }, { 26, 150 } },
		boss = { 0, 150 },
	},
} :: { [string]: any }

local Catalog = require(script.Parent.Catalog)
for _,id in ipairs(Catalog.eggOrder) do
 ArenaLayout.byEgg[id] = ArenaLayout.byEgg[Catalog.eggs[id].family]
end
ArenaLayout.spawn = { 0, 7 }

-- gates[1], gates[2]: true bedeutet offen
function ArenaLayout.isFree(egg: string, x: number, z: number, r: number, gates: { boolean }): boolean
	local L = ArenaLayout.byEgg[egg]
	local inside = false
	for i = 1, 3 do
		local room = L.rooms[i]
		if math.abs(x) <= room[1] - 1 - r and z >= room[2] + 1 + r and z <= room[3] - 1 - r then
			inside = true
			break
		end
		if i < 3 and gates[i] and math.abs(x) <= ArenaLayout.doorHalf - r and math.abs(z - room[3]) <= 1.2 + r then
			inside = true
			break
		end
	end
	if not inside then
		return false
	end
	for _, p in ipairs(L.pillars) do
		local dx, dz, need = x - p[1], z - p[2], p[3] + r
		if dx * dx + dz * dz < need * need then
			return false
		end
	end
	return true
end

-- Bewegt einen Kreis in kleinen Schritten und gleitet an Wänden entlang.
function ArenaLayout.move(egg: string, x: number, z: number, dx: number, dz: number, r: number, gates: { boolean }): (number, number)
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 1e-6 then
		return x, z
	end
	local steps = math.ceil(dist / 0.6)
	local sx, sz = dx / steps, dz / steps
	for _ = 1, steps do
		if ArenaLayout.isFree(egg, x + sx, z + sz, r, gates) then
			x += sx
			z += sz
		else
			-- An Säulen seitlich ausweichen, an Wänden achsenweise gleiten
			local pushed = false
			for _, p in ipairs(ArenaLayout.byEgg[egg].pillars) do
				local ox, oz, need = x + sx - p[1], z + sz - p[2], p[3] + r + 0.02
				local d = math.sqrt(ox * ox + oz * oz)
				if d < need and d > 1e-6 then
					local nx, nz = p[1] + ox / d * need, p[2] + oz / d * need
					if ArenaLayout.isFree(egg, nx, nz, r, gates) then
						x, z = nx, nz
						pushed = true
					end
					break
				end
			end
			if not pushed then
				if ArenaLayout.isFree(egg, x + sx, z, r, gates) then
					x += sx
				elseif ArenaLayout.isFree(egg, x, z + sz, r, gates) then
					z += sz
				else
					break
				end
			end
		end
	end
	return x, z
end

function ArenaLayout.lineOfSight(egg: string, x1: number, z1: number, x2: number, z2: number, gates: { boolean }): boolean
	local dx, dz = x2 - x1, z2 - z1
	local steps = math.ceil(math.sqrt(dx * dx + dz * dz))
	for i = 1, steps - 1 do
		local k = i / steps
		if not ArenaLayout.isFree(egg, x1 + dx * k, z1 + dz * k, 0, gates) then
			return false
		end
	end
	return true
end

function ArenaLayout.roomAt(egg: string, z: number): number
	local rooms = ArenaLayout.byEgg[egg].rooms
	if z < rooms[1][3] then
		return 1
	elseif z < rooms[2][3] then
		return 2
	end
	return 3
end

return ArenaLayout
