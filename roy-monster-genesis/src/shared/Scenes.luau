--!nonstrict
-- Lobby und die drei Dungeons als Bauteildaten. Alles aus eigenen Grundformen, ohne fremde Assets.
local Spec = require(script.Parent.Spec)
local Creatures = require(script.Parent.Creatures)
local ArenaLayout = require(script.Parent.ArenaLayout)
local Scenes = {}

-- Fixpunkte der Lobby. Der Startplatz blickt nach -Z auf das Glut-Ei.
Scenes.lobby = {
	spawn = { 0, 0, 30 },
	eggs = {
		glut = { x = 0, y = 17, z = -22, w = 19, h = 27, boss = 3.3 },
		frost = { x = -52, y = 13, z = -34, w = 12, h = 17, boss = 1.75 },
		shadow = { x = 52, y = 13, z = -34, w = 12, h = 17, boss = 1.75 },
	},
	nest = { 21, 1.1, 4 },
	forge = { -23, 0, 4 },
	radius = 44,
}

-- Stimmung je Ort: Himmel, Nebel, Licht
Scenes.mood = {
	lobby = { skyTop = "2A2350", skyLow = "F0955A", fog = "8A5A78", fogStart = 130, fogEnd = 520, sun = "FFD9A8", ambient = "8477A8", clock = 17.5 },
	glut = { skyTop = "2A1220", skyLow = "B5452A", fog = "74302A", fogStart = 60, fogEnd = 230, sun = "FFC08A", ambient = "8A6472", clock = 18 },
	frost = { skyTop = "17335A", skyLow = "9ADCF2", fog = "7FB6D6", fogStart = 60, fogEnd = 240, sun = "E6F6FF", ambient = "86A6C6", clock = 9 },
	shadow = { skyTop = "140D33", skyLow = "7A53C4", fog = "4A3488", fogStart = 60, fogEnd = 230, sun = "DCC8FF", ambient = "7E6CB4", clock = 0 },
}

local function rock(b, x, y, z, w, h, d, color, mat)
	b:add("root", "Block", w, h, d, x, y, z, color, mat or "Slate", b:rnd(-7, 7), b:rnd(0, 180), b:rnd(-7, 7))
end

local function island(b, x, z, r, top, layers)
	-- Zwölfeckige Oberfläche aus gedrehten Blöcken
	local side = r * 1.932 * 0.5358 / 0.5358
	for i = 0, 2 do
		b:add("root", "Block", side, 3, side * 0.5359, x, top - 1.5 - i * 0.012, z, "6A5F82", "Slate", 0, i * 60, 0, { col = true })
		b:add("root", "Block", side, 3, side * 0.5359, x, top - 1.5 - 0.04 - i * 0.012, z, "6A5F82", "Slate", 0, 30 + i * 60, 0, { col = true })
		b:add("root", "Block", side * 0.93, 0.5, side * 0.93 * 0.5359, x, top - 0.13 + i * 0.012, z, "5F9079", "Grass", 0, 15 + i * 60, 0)
		b:add("root", "Block", side * 0.93, 0.5, side * 0.93 * 0.5359, x, top - 0.17 + i * 0.012, z, "5F9079", "Grass", 0, 45 + i * 60, 0)
	end
	b:add("root", "Cyl", r * 1.15, 0.5, r * 1.15, x, top - 0.1, z, "6C9E86", "Grass")
	-- Nach unten schmaler werdender Fels mit glühenden Adern
	for l = 1, layers do
		local k = 1 - l / (layers + 1)
		local n = math.max(3, math.floor(9 * k + 2))
		for i = 1, n do
			local a = i / n * math.pi * 2 + l
			local rr = r * k * 0.62
			local h = r * 0.26 + 2
			rock(b, x + math.cos(a) * rr, top - 4.5 - h / 2 - (l - 1) * r * 0.13, z + math.sin(a) * rr, r * 0.55 * k + 3, h, r * 0.48 * k + 3, if (i + l) % 3 == 0 then "3A3349" else (if i % 2 == 0 then "463D58" else "2F2A3E"))
		end
	end
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		b:add("root", "Block", 0.5, r * 0.2, 0.5, x + math.cos(a) * r * 0.83, top - 4 - r * 0.05, z + math.sin(a) * r * 0.83, "FF9A45", "Neon", math.sin(a) * 24, 0, math.cos(a) * 24 + b:rnd(-14, 14))
	end
end

local function lantern(b, x, y, z)
	b:add("root", "Cyl", 1.5, 0.5, 1.5, x, y + 0.25, z, "332C42", "Slate")
	b:add("root", "Cyl", 0.42, 4, 0.42, x, y + 2.2, z, "332C42", "Metal")
	b:add("root", "Block", 1.3, 0.25, 1.3, x, y + 4.2, z, "D9A441", "Metal", 0, 45, 0)
	b:add("root", "Block", 0.8, 1.1, 0.8, x, y + 4.9, z, "FFC56B", "Neon", 0, 45, 0, { light = 1 })
	b:shard("root", 1.1, 1, x, y + 5.5, z, "D9A441", "Metal", 0, 45, 0)
end

local function tree(b, x, y, z, s, flip)
	local d = if flip then -1 else 1
	b:add("root", "Cyl", 1.1 * s, 6 * s, 1.1 * s, x, y + d * 3 * s, z, if flip then "46356F" else "6B4A5C", "Wood", b:rnd(-5, 5), 0, b:rnd(-5, 5))
	local colors = if flip then { "6A3AB0", "8B50D6", "4C2D86" } else { "C75B3A", "E58A3C", "A8433B" }
	for i = 1, 4 do
		local w = (5.2 - i * 0.75) * s
		b:add("root", "Ball", w, w * 0.72, w, x + b:rnd(-1.1, 1.1) * s, y + d * (5 + i * 1.25) * s, z + b:rnd(-1.1, 1.1) * s, colors[(i - 1) % 3 + 1], if flip then "SmoothPlastic" else "Grass")
	end
end

local function pedestal(b, x, z, r, color)
	b:add("root", "Cyl", r * 2, 1, r * 2, x, 0.4, z, "3A3349", "Slate", 0, 0, 0, { col = true })
	b:add("root", "Cyl", r * 1.72, 0.6, r * 1.72, x, 1.05, z, "544A68", "Slate")
	b:add("root", "Cyl", r * 1.4, 0.2, r * 1.4, x, 1.32, z, color, "Neon")
	b:add("root", "Cyl", r * 1.25, 0.24, r * 1.25, x, 1.34, z, "2A2436", "Slate")
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.39
		b:shard("root", r * 0.16, r * (0.5 + (i % 2) * 0.22), x + math.cos(a) * r * 0.96, 0.8, z + math.sin(a) * r * 0.96, if i % 2 == 0 then "D9A441" else "3A3349", if i % 2 == 0 then "Metal" else "Slate", math.sin(a) * 16, 0, -math.cos(a) * -16)
	end
end

function Scenes.buildLobby()
	local b = Spec.new(4711)
	b.kind = "scene"
	b:joint("root", nil, 0, 0, 0)
	local L = Scenes.lobby
	island(b, 0, 0, L.radius, 0, 5)
	for _, egg in ipairs({ "frost", "shadow" }) do
		local e = L.eggs[egg]
		island(b, e.x, e.z, 14, 0, 3)
		local s = if e.x < 0 then -1 else 1
		-- Brücke zur Nebeninsel
		for i = 0, 7 do
			local k = i / 7
			b:add("root", "Block", 4.6, 0.6, 2.2, s * (34 + k * 10), 0.05 + math.sin(k * math.pi) * 0.7, -21 - k * 7.5, if i % 2 == 0 then "7A5638" else "8C6644", "Wood", 0, s * 53 + 90, 0, { col = true })
		end
	end
	-- Goldener Weg vom Start zum Ei
	for i = 0, 7 do
		b:add("root", "Block", 6.2 - (i % 2) * 0.9, 0.3, 4.1, b:rnd(-0.4, 0.4), 0.2, 33 - i * 4.7, if i % 2 == 0 then "8D7F96" else "77698A", "Slate", 0, b:rnd(-6, 6), 0)
		b:pair("root", "Block", 0.5, 0.36, 3.4, 3.7, 0.22, 33 - i * 4.7, "D9A441", "Metal", 0, 0, 0)
	end
	for s = -1, 1, 2 do
		for i = 1, 5 do
			b:add("root", "Block", 2.6, 0.28, 2.2, s * (4 + i * 2.7), 0.2, 6 - i * 0.3, "77698A", "Slate", 0, b:rnd(-14, 14), 0)
		end
	end
	for egg, e in pairs({ glut = L.eggs.glut, frost = L.eggs.frost, shadow = L.eggs.shadow }) do
		local glow = Creatures.palette[egg].glow
		pedestal(b, e.x, e.z, e.w * 0.62, glow)
		b:joint("egg_" .. egg, "root", 0, 0, 0)
		Creatures.shellInto(b, "egg_" .. egg, egg, e.x, e.y, e.z, e.w, e.h, if egg == "glut" then 11 else 8, if egg == "glut" then 18 else 13, 44, 0, 180)
		b:add("egg_" .. egg, "Ball", e.w * 0.86, e.h * 0.4, e.w * 0.7, e.x, e.y - e.h * 0.24, e.z - e.w * 0.08, Creatures.palette[egg].deep, "SmoothPlastic")
		b:add("egg_" .. egg, "Ball", e.w * 0.6, e.h * 0.62, 0.6, e.x, e.y, e.z - e.w * 0.36, glow, "Neon", 0, 0, 0, { light = 2 })
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2 + 0.3
			rock(b, e.x + math.cos(a) * e.w * 0.78, 2.6 + (i % 3) * 1.6, e.z + math.sin(a) * e.w * 0.5, 1.7, 1.1, 1.4, "4A4060")
		end
	end
	-- Nest
	local N = L.nest
	b:add("root", "Cyl", 9.4, 1, 9.4, N[1], 0.35, N[3], "3A3349", "Slate", 0, 0, 0, { col = true })
	b:add("root", "Cyl", 7.2, 0.5, 7.2, N[1], 0.85, N[3], "D8A65A", "Fabric")
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		b:add("root", "Cyl", 0.55, 3.6, 0.55, N[1] + math.cos(a) * 3.9, 1.15 + (i % 3) * 0.35, N[3] + math.sin(a) * 3.9, if i % 3 == 0 then "9A6B3E" elseif i % 3 == 1 then "7A5030" else "B98A4F", "Wood", 90, -math.deg(a) + b:rnd(-22, 22), 0)
	end
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.8
		b:add("root", "Wedge", 0.6, 1.2, 0.3, N[1] + math.cos(a) * 2.6, 1.3, N[3] + math.sin(a) * 2.6, "FFE3A8", "SmoothPlastic", 20, -math.deg(a), 10)
	end
	-- Schmiede
	local F = L.forge
	b:add("root", "Cyl", 12, 0.8, 12, F[1], 0.25, F[3], "3A3349", "Slate", 0, 0, 0, { col = true })
	b:add("root", "Block", 6.4, 5, 3.6, F[1] - 1.2, 2.9, F[3] - 3, "3F3550", "Basalt", 0, 14, 0, { col = true })
	b:add("root", "Block", 3, 2.5, 0.5, F[1] - 0.8, 2.4, F[3] - 1.25, "FF8A35", "Neon", 0, 14, 0, { light = 1 })
	b:add("root", "Block", 3.8, 0.6, 1, F[1] - 0.8, 3.95, F[3] - 1.2, "D9A441", "Metal", 0, 14, 0)
	b:add("root", "Block", 2.4, 6, 2.4, F[1] - 1.8, 7.6, F[3] - 3.4, "332B42", "Basalt", 0, 14, 3)
	b:add("root", "Block", 3, 0.7, 3, F[1] - 1.9, 10.5, F[3] - 3.4, "D9A441", "Metal", 0, 14, 3)
	b:add("root", "Block", 1.5, 1.3, 1.5, F[1] + 2, 1.3, F[3] + 1.6, "2C2638", "Metal", 0, -20, 0)
	b:add("root", "Block", 3.2, 0.8, 1.5, F[1] + 2, 2.3, F[3] + 1.6, "5C5470", "Metal", 0, -20, 0, { col = true })
	b:add("root", "Wedge", 1.4, 0.8, 1.2, F[1] + 4, 2.3, F[3] + 2.35, "5C5470", "Metal", 0, -110, 0)
	for i, c in ipairs({ "FF8A2B", "7FE0FF", "C58BFF" }) do
		b:shard("root", 0.6, 1.7, F[1] - 5 + i * 0.3, 0.7, F[3] + i * 1.5 - 0.5, c, "Neon", b:rnd(-12, 12), i * 25, b:rnd(-12, 12))
	end
	for _, q in ipairs({ { -7, 14 }, { 7, 14 }, { -13, -4 }, { 13, -4 }, { -7, 27 }, { 7, 27 } }) do
		lantern(b, q[1], 0, q[2])
	end
	for _, q in ipairs({ { -33, 10, 1.1 }, { 34, 12, 1.2 }, { -26, 26, 1 }, { 27, 26, 0.9 }, { -20, -30, 1.15 }, { 21, -31, 1.1 }, { -60, -40, 0.8 }, { 59, -42, 0.8 } }) do
		tree(b, q[1], 0, q[2], q[3], false)
	end
	for i = 1, 26 do
		local a = i / 26 * math.pi * 2
		local r = b:rnd(33, 39)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if z < 26 or math.abs(x) > 8 then
			if i % 3 == 0 then
				b:shard("root", b:rnd(0.7, 1.2), b:rnd(2, 4), x, 0, z, if i % 2 == 0 then "FF9A45" else "FFC56B", "Neon", b:rnd(-18, 18), b:rnd(0, 90), b:rnd(-18, 18))
			else
				rock(b, x, 0.4, z, b:rnd(2, 4), b:rnd(1.4, 3), b:rnd(2, 3.4), if i % 2 == 0 then "463D58" else "3A3349")
			end
		end
	end
	-- Schwebende Brocken in der Ferne
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local r = b:rnd(85, 135)
		local y, s = b:rnd(-26, 24), b:rnd(5, 13)
		local x, z = math.cos(a) * r, math.sin(a) * r - 20
		rock(b, x, y, z, s * 1.5, s * 0.8, s * 1.3, "5A4A6C")
		rock(b, x, y - s * 0.6, z, s, s * 0.9, s * 0.9, "463A58")
		b:add("root", "Block", s * 1.35, 0.7, s * 1.15, x, y + s * 0.42, z, "5B7D70", "Grass", 0, a * 60, 0)
	end
	return b
end

local themes = {
	glut = { floor = { "675662", "76636E", "584955" }, mat = "Basalt", wall = { "54434F", "66515C" }, pillar = "5A4854", trim = "D9A441", glow = "FF6A1A", light = "FFB36B" },
	frost = { floor = { "7FA4BF", "90B5CD", "6E93B0" }, mat = "Ice", wall = { "BFDCEC", "9BC2DA" }, pillar = "87AFC9", trim = "C79A4B", glow = "7FE8FF", light = "D8F6FF" },
	shadow = { floor = { "5A4A8E", "6856A0", "4E407E" }, mat = "Grass", wall = { "40316E", "523F88" }, pillar = "3A2B62", trim = "EADFB4", glow = "C48BFF", light = "E9D8FF" },
}
local Catalog=require(script.Parent.Catalog)
for _,id in ipairs(Catalog.eggOrder) do
 local e=Catalog.eggs[id]
 if e.index>3 then
  local m=Scenes.mood[e.family]
  Scenes.mood[id]={skyTop=e.dark,skyLow=e.skin,fog=e.slate,fogStart=65,fogEnd=245,sun=m.sun,ambient=m.ambient,clock=m.clock}
  themes[id]={floor={e.slate,themes[e.family].floor[1],e.slate},wall={e.dark,e.slate},mat=themes[e.family].mat,pillar=e.dark,trim=e.accent,glow=e.color,light=e.accent}
 end
end
Scenes.themes = themes

local function hexColumn(b, x, y, z, r, h, color, mat, o)
	for i = 0, 2 do
		b:add("root", "Block", r * 1.732, h + i * 0.03, r, x, y + h / 2, z, color, mat, 0, i * 60, 0, o)
	end
end

local function pillar(b, egg, T, x, z, r)
	local solid = { col = true }
	if egg == "glut" then
		hexColumn(b, x, 0, z, r, 15, T.pillar, "Basalt", solid)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			hexColumn(b, x + math.cos(a) * r * 0.8, 0, z + math.sin(a) * r * 0.8, r * 0.42, b:rnd(2, 8), if i % 2 == 0 then "6E5A66" else "4C3D48", "Basalt")
		end
		b:add("root", "Block", r * 1.8, 0.4, 0.3, x, 5, z - r * 0.9, T.glow, "Neon", 0, 0, 24)
		b:add("root", "Cyl", r * 2.9, 0.12, r * 2.9, x, 0.08, z, T.glow, "Neon")
	elseif egg == "frost" then
		-- Glockenturm
		b:add("root", "Block", r * 2.1, 1.4, r * 2.1, x, 0.7, z, "5F88A6", "Slate", 0, 0, 0, solid)
		for s = -1, 1, 2 do
			for q = -1, 1, 2 do
				b:add("root", "Block", r * 0.42, 10, r * 0.42, x + s * r * 0.72, 6, z + q * r * 0.72, "A9CDE2", "Ice")
			end
		end
		b:add("root", "Block", r * 2.2, 0.9, r * 2.2, x, 11.3, z, "5F88A6", "Slate")
		b:shard("root", r * 1.7, 6.4, x, 11.6, z, "D9F0FB", "Snow", 0, 0, 0)
		b:add("root", "Cyl", r * 1.05, 0.5, r * 1.05, x, 6.6, z, T.trim, "Metal")
		b:add("root", "Ball", r * 0.92, 2.5, r * 0.92, x, 7.8, z, T.trim, "Metal")
		b:add("root", "Ball", 0.7, 0.8, 0.7, x, 6.2, z, T.glow, "Neon")
		b:add("root", "Cyl", r * 2.9, 0.12, r * 2.9, x, 0.08, z, "E9F7FF", "Snow")
	else
		-- Umgekehrter Baum: Wurzeln unten, Stamm wächst aus der Decke
		b:add("root", "Cyl", r * 1.5, 26, r * 1.5, x, 13, z, "4A387E", "Wood", 0, 0, 0, solid)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			b:add("root", "Wedge", r * 0.5, r * 1.5, r * 1.1, x + math.cos(a) * r * 0.9, r * 0.7, z + math.sin(a) * r * 0.9, "5B4796", "Wood", 0, 90 - math.deg(a) + 180, 0)
			b:add("root", "Ball", 0.5, 0.5, 0.5, x + math.cos(a) * r * 0.78, 3.4 + (i % 3) * 1.8, z + math.sin(a) * r * 0.78, T.glow, "Neon")
		end
		b:add("root", "Cyl", r * 2.9, 0.12, r * 2.9, x, 0.08, z, "8B62D0", "Neon")
	end
end

function Scenes.buildArena(egg)
	local id=egg
 local b=Spec.new(Catalog.eggs[id].index*101)
 egg=Catalog.eggs[id].family
	b.kind = "scene"
	b:joint("root", nil, 0, 0, 0)
	local L, T = ArenaLayout.byEgg[id], themes[id]
	local door = ArenaLayout.doorHalf
	for r, room in ipairs(L.rooms) do
		local w, z0, z1 = room[1], room[2], room[3]
		b:add("root", "Block", w * 2 + 4, 3, z1 - z0 + 0.02, 0, -1.5, (z0 + z1) / 2, T.floor[3], T.mat, 0, 0, 0, { col = true })
		-- Lose Bodenplatten
		local n = math.floor(w * (z1 - z0) / 62)
		for i = 1, n do
			local s = b:rnd(3, 6.5)
			b:add("root", "Block", s, 0.16 + b:rnd(0, 0.06), s * b:rnd(0.7, 1), b:rnd(-w + 5, w - 5), 0.02, b:rnd(z0 + 4, z1 - 4), T.floor[i % 2 + 1], T.mat, 0, b:rnd(0, 90), 0)
		end
		-- Bodenschmuck: Lavarisse, Schneewehen, Mondgras
		for i = 1, math.floor((z1 - z0) / 4.5) do
			local x, z = b:rnd(-w + 4, w - 4), b:rnd(z0 + 4, z1 - 4)
			if egg == "glut" then
				local a = b:rnd(0, 180)
				for k = 0, 2 do
					local ra = math.rad(a)
					b:add("root", "Block", 0.28 - k * 0.05, 0.14, 2.3, x, 0.12, z, if i % 3 == 0 then "FFC04A" else T.glow, "Neon", 0, a, 0)
					a += b:rnd(-50, 50)
					x += math.sin(ra) * 1.9
					z += math.cos(ra) * 1.9
				end
			elseif egg == "frost" then
				local q = b:rnd(2, 4.6)
				b:add("root", "Ball", q, 0.5, q * 0.7, x, 0.05, z, "F2FBFF", "Snow", 0, b:rnd(0, 180), 0)
				if i % 3 == 0 then
					b:shard("root", 0.3, b:rnd(0.8, 1.5), x, 0, z, T.glow, "Neon", b:rnd(-20, 20), b:rnd(0, 90), b:rnd(-20, 20))
				end
			else
				for k = -1, 1 do
					b:add("root", "Wedge", 0.22, b:rnd(0.7, 1.4), 0.4, x + k * 0.35, 0.45, z + k * 0.12, if k == 0 then T.glow else "8E74D8", if k == 0 then "Neon" else "SmoothPlastic", 0, k * 50 + i * 40, k * -14)
				end
				if i % 4 == 0 then
					b:add("root", "Cyl", 3.4, 0.1, 2.5, x + 2, 0.1, z + 2, "BBA6FF", "Neon", 0, b:rnd(0, 180), 0)
					b:add("root", "Cyl", 2.7, 0.12, 1.9, x + 2, 0.1, z + 2, "6F5AC8", "SmoothPlastic", 0, b:rnd(0, 180), 0)
				end
			end
		end
		-- Seitenwände
		local len = 7
		local count = math.floor((z1 - z0) / len)
		len = (z1 - z0) / count
		for s = -1, 1, 2 do
			for i = 1, count do
				local z = z0 + (i - 0.5) * len
				local h = b:rnd(4.5, 7.5)
				b:add("root", "Block", 3.4, h, len + 0.8, s * (w + 1.2), h / 2 - 0.2, z, T.wall[i % 2 + 1], if egg == "glut" then "Basalt" elseif egg == "frost" then "Ice" else "Slate", b:rnd(-3, 3), b:rnd(-5, 5), 0)
				if egg == "glut" then
					if i % 2 == 0 then
						hexColumn(b, s * (w + 5 + b:rnd(0, 3)), -2, z, b:rnd(2, 3.4), b:rnd(11, 22), T.wall[i % 4 // 2 + 1], "Basalt")
					else
						b:add("root", "Block", 0.5, 0.4, len * 0.9, s * (w - 0.9), 0.08, z, T.glow, "Neon", 0, b:rnd(-5, 5), 0)
					end
				elseif egg == "frost" then
					if i % 2 == 0 then
						b:shard("root", b:rnd(1.8, 3), b:rnd(8, 16), s * (w + 4), -1, z, if i % 4 == 0 then "BDF1FF" else "8FD6F2", if i % 4 == 0 then "Glass" else "Ice", b:rnd(-10, 10), b:rnd(0, 90), -s * b:rnd(4, 16), { t = if i % 4 == 0 then 0.2 else 0 })
					end
					b:add("root", "Block", 3.9, 0.7, len, s * (w + 1.2), h - 0.1, z, "F2FBFF", "Snow", 0, b:rnd(-5, 5), 0)
				else
					if i % 2 == 0 then
						tree(b, s * (w + b:rnd(4, 9)), 27, z, b:rnd(1.25, 1.7), true)
					elseif i % 3 == 0 then
						local mx = s * (w - 2)
						b:add("root", "Cyl", 0.4, 1.4, 0.4, mx, 0.7, z, "D8CFA8")
						b:add("root", "Ball", 1.7, 0.9, 1.7, mx, 1.5, z, T.glow, "Neon")
					end
				end
			end
		end
	end
	-- Querwände mit Türen
	local function cross(z, w, open)
		for s = -1, 1, 2 do
			local from = if open then door else 0
			local width = w + 2 - from
			b:add("root", "Block", width, 4.6, 2, s * (from + width / 2), 2.2, z, T.wall[1], if egg == "frost" then "Ice" elseif egg == "glut" then "Basalt" else "Slate")
			if open then
				b:add("root", "Block", 2, 8.5, 2.6, s * (door + 0.9), 4.2, z, T.wall[2], "Slate", 0, 0, -s * 4)
				b:shard("root", 1.3, 2.6, s * (door + 0.6), 8.3, z, T.trim, "Metal", 0, 45, 0)
				b:add("root", "Block", 0.4, 4.6, 2.8, s * (door + 0.3), 4, z, T.glow, "Neon", 0, 0, -s * 4)
			end
		end
	end
	cross(0, L.rooms[1][1], false)
	cross(L.rooms[1][3], math.max(L.rooms[1][1], L.rooms[2][1]), true)
	cross(L.rooms[2][3], math.max(L.rooms[2][1], L.rooms[3][1]), true)
	cross(L.rooms[3][3], L.rooms[3][1], false)
	for i = 1, 2 do
		local z = L.rooms[i][3]
		for k = -2, 2 do
			b:add("root", "Block", 2.3, 6.6 - math.abs(k) * 0.7, 0.6, k * 2.75, 3 - math.abs(k) * 0.35, z, if k % 2 == 0 then T.glow else T.light, "Neon", 0, 0, 0, { t = 0.25, gate = i })
		end
	end
	for i, p in ipairs(L.pillars) do
		local first = #b.parts + 1
		pillar(b, egg, T, p[1], p[2], p[3])
		-- Kennzeichnung, damit die Kamera verdeckende Säulen ausblenden kann
		for k = first, #b.parts do
			if b.parts[k].sy > 0.3 then
				b.parts[k].pillar = i
			end
		end
	end
	-- Altäre: links Flügel, rechts Panzer
	for i, a in ipairs(L.altars) do
		local x, z = a[1], a[2]
		b:add("root", "Cyl", 6.4, 0.5, 6.4, x, 0.25, z, T.wall[2], "Slate")
		b:add("root", "Cyl", 5.4, 0.16, 5.4, x, 0.52, z, T.glow, "Neon")
		b:add("root", "Cyl", 4.8, 0.5, 4.8, x, 0.45, z, T.wall[1], "Slate")
		b:add("root", "Block", 2.4, 1.5, 2.4, x, 1.3, z, T.wall[2], "Slate", 0, 45, 0)
		b:add("root", "Block", 3, 0.4, 3, x, 2.2, z, T.trim, "Metal", 0, 45, 0)
		for s = -1, 1, 2 do
			if i == 1 then
				b:add("root", "Wedge", 0.3, 2.6, 1.8, x + s * 2.3, 1.7, z, T.trim, "Metal", 0, if s < 0 then -90 else 90, 0)
			else
				b:add("root", "Block", 1.1, 1.8, 0.7, x + s * 2.3, 1.4, z, T.trim, "Metal", 0, 0, s * 8)
			end
		end
	end
	-- Kern: Ring um den Boss
	local cx, cz = L.boss[1], L.boss[2]
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		b:add("root", "Block", 3.4, 0.24, 0.8, cx + math.cos(a) * 15.5, 0.08, cz + math.sin(a) * 15.5, if i % 2 == 0 then T.trim else T.glow, if i % 2 == 0 then "Metal" else "Neon", 0, 90 - math.deg(a), 0)
	end
	b:add("root", "Cyl", 14, 0.2, 14, cx, 0.06, cz, T.wall[1], "Slate")
	b:add("root", "Cyl", 9, 0.26, 9, cx, 0.06, cz, T.floor[2], T.mat)
	local rear = L.rooms[3]
	for i = -3, 3 do
		b:shard("root", 3 - math.abs(i) * 0.3, 17 - math.abs(i) * 2.6, i * 6.5, -1, rear[3] + 4 + math.abs(i), if i % 2 == 0 then T.glow else T.wall[2], if i % 2 == 0 then "Neon" else "Slate", 6, 45, -i * 4)
	end
	return b
end

return Scenes
