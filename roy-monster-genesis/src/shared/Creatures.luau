--!nonstrict
-- Eigene Modelle: drei Grundwesen mit Körper- und Herzteilen, Gegner, Kristall, Ei-Schale, Held.
local Spec = require(script.Parent.Spec)
local Shop=require(script.Parent.Shop)
local Creatures = {}

local P = {
	glut = { skin = "C2402F", deep = "6B2530", belly = "F0A04B", horn = "F2C968", glow = "FF7A1E", eye = "FFD34D", claw = "2A1A1E" },
	frost = { skin = "CFE6F5", deep = "7FA8CC", belly = "F6FCFF", horn = "8BE6FF", glow = "5FD8FF", eye = "2FA8FF", claw = "41627F" },
	shadow = { skin = "6A53AE", deep = "40306F", belly = "A48AE0", horn = "EADFB4", glow = "D08BFF", eye = "F6E58C", claw = "161028" },
}
local Catalog = require(script.Parent.Catalog)
for _,id in ipairs(Catalog.eggOrder) do
 local e=Catalog.eggs[id]
 if e.index>3 then
  P[id]={skin=e.skin, deep=e.dark, belly=e.accent, horn=e.accent, glow=e.color, eye="FFEDA4", claw=e.slate}
 end
end
Creatures.palette = P

local function eyes(b, x, y, z, size, p, boss)
	if boss then
		b:pair("head", "Ball", size, size * 0.72, size * 0.5, x, y, z, "1A0F14")
		b:pair("head", "Ball", size * 0.7, size * 0.42, size * 0.4, x, y, z - size * 0.14, p.eye, "Neon", 0, 0, 14)
		b:pair("head", "Wedge", size * 0.5, size * 0.42, size * 1.5, x, y + size * 0.42, z - size * 0.05, p.deep, "Slate", 12, 78, 0)
	else
		b:pair("head", "Ball", size, size * 1.15, size * 0.5, x, y, z, "17121C")
		b:pair("head", "Ball", size * 0.72, size * 0.8, size * 0.42, x, y - size * 0.06, z - size * 0.08, p.eye, "SmoothPlastic")
		b:pair("head", "Ball", size * 0.42, size * 0.55, size * 0.3, x, y - size * 0.04, z - size * 0.2, "17121C")
		b:pair("head", "Ball", size * 0.26, size * 0.26, size * 0.2, x + size * 0.14, y + size * 0.24, z - size * 0.26, "FFFFFF", "Neon")
	end
end

local function legs(b, p, o)
	for _, l in ipairs({ { "legFL", -1, o.zf }, { "legFR", 1, o.zf }, { "legBL", -1, o.zb }, { "legBR", 1, o.zb } }) do
		local j, s = l[1], l[2]
		b:joint(j, "body", s * o.x, o.y, l[3])
		b:add(j, "Ball", o.w * 1.35, o.h * 0.95, o.w * 1.6, 0, -o.h * 0.12, 0, p.skin)
		b:add(j, "Cyl", o.w * 0.78, o.h * 0.62, o.w * 0.78, 0, -o.h * 0.55, 0.02, p.deep)
		b:add(j, "Ball", o.w * 1.2, o.w * 0.7, o.w * 1.5, 0, -o.h * 0.88, -o.w * 0.25, p.skin)
		for t = -1, 1 do
			b:add(j, "Wedge", o.w * 0.24, o.w * 0.26, o.w * 0.42, t * o.w * 0.34, -o.h * 0.92, -o.w * 1.05, p.claw)
		end
	end
end

local function dragon(b, boss)
	local p = P[b.variant]
	b:joint("body", "root", 0, 1.62, 0)
	b:add("body", "Ball", 1.55, 1.42, 2.4, 0, 0, 0.1, p.skin)
	b:add("body", "Ball", 1.42, 1.5, 1.35, 0, 0.12, -0.72, p.skin)
	b:add("body", "Ball", 1.14, 1.2, 2.25, 0, -0.2, -0.12, p.belly)
	-- Erkennungsmerkmal: glühender Riss am Brustbein
	b:add("body", "Block", 0.13, 0.42, 0.14, 0.07, 0.42, -1.33, p.glow, "Neon", 12, 0, 24, { glow = true })
	b:add("body", "Block", 0.15, 0.4, 0.14, -0.05, 0.13, -1.4, p.glow, "Neon", -4, 0, -26, { glow = true })
	b:add("body", "Block", 0.12, 0.36, 0.14, 0.05, -0.16, -1.34, p.glow, "Neon", -22, 0, 22, { glow = true })
	for i = 0, 3 do
		b:add("body", "Wedge", 0.16, 0.42 - i * 0.03, 0.5, 0, 0.82 - i * i * 0.03, -0.55 + i * 0.5, p.horn, "SmoothPlastic")
	end
	b:joint("neck", "body", 0, 0.5, -0.85)
	b:add("neck", "Ball", 0.95, 1.1, 0.95, 0, 0.18, -0.08, p.skin)
	b:joint("head", "neck", 0, 0.72, -0.32)
	b:add("head", "Ball", 1.38, 1.2, 1.32, 0, 0.12, 0, p.skin)
	b:add("head", "Ball", 0.92, 0.62, 0.98, 0, -0.08, -0.68, p.skin)
	b:add("head", "Ball", 0.66, 0.24, 0.6, 0, 0.13, -0.82, p.deep)
	b:pair("head", "Ball", 0.13, 0.11, 0.1, 0.17, 0.14, -1.09, p.glow, "Neon")
	b:pair("head", "Wedge", 0.12, 0.5, 0.62, 0.62, 0, 0.42, p.glow, "SmoothPlastic", 0, 24, -20)
	eyes(b, 0.46, 0.22, -0.5, 0.36, p, boss)
	b:joint("jaw", "head", 0, -0.24, -0.35)
	b:add("jaw", "Ball", 0.76, 0.28, 0.86, 0, -0.06, -0.3, p.belly)
	b:pair("jaw", "Wedge", 0.09, 0.17, 0.1, 0.26, 0.12, -0.55, "FFF6E0")
	-- Erkennungsmerkmal: zwei gebogene Hörner
	b:pair("head", "Cyl", 0.36, 0.5, 0.36, 0.46, 0.74, 0.18, p.horn, "SmoothPlastic", 26, 0, -24)
	b:pair("head", "Cyl", 0.27, 0.48, 0.27, 0.62, 1.12, 0.36, p.horn, "SmoothPlastic", 18, 0, -8)
	b:pair("head", "Cyl", 0.18, 0.42, 0.18, 0.61, 1.5, 0.38, p.horn, "SmoothPlastic", -12, 0, 16)
	b:pair("head", "Cyl", 0.09, 0.3, 0.09, 0.51, 1.8, 0.28, p.glow, "Neon", -26, 0, 26)
	legs(b, p, { x = 0.6, y = -0.3, zf = -0.72, zb = 0.78, w = 0.44, h = 1.3 })
	local parent, size, z = "body", 0.95, 1.05
	for i = 1, 4 do
		local j = b:joint("tail" .. i, parent, 0, if i == 1 then 0.02 else 0, z, if i == 1 then 14 else -7)
		b:add(j, "Ball", size, size * 0.92, 0.95, 0, 0, 0.32, p.skin)
		b:add(j, "Wedge", 0.12, 0.28, 0.36, 0, size * 0.52, 0.34, p.horn)
		parent, size, z = j, size * 0.76, 0.6
	end
	b:pair("tail4", "Wedge", 0.12, 0.46, 0.62, 0.2, 0, 0.82, p.glow, "Neon", 0, 180, 90, { glow = true })
end

local function wolf(b, boss)
	local p = P[b.variant]
	b:joint("body", "root", 0, 1.85, 0)
	b:add("body", "Ball", 1.2, 1.2, 2.5, 0, 0, 0.12, p.skin)
	b:add("body", "Ball", 1.42, 1.55, 1.35, 0, 0.1, -0.72, p.belly)
	b:add("body", "Ball", 0.95, 0.5, 2.2, 0, 0.42, 0.2, p.deep)
	for i = -2, 2 do
		b:add("body", "Wedge", 0.34, 0.85, 0.5, i * 0.27, -0.12 - (2 - math.abs(i)) * 0.16, -1.18 + math.abs(i) * 0.14, if i % 2 == 0 then p.belly else p.skin, "SmoothPlastic", 196, 0, i * 12)
	end
	b:joint("neck", "body", 0, 0.5, -0.95)
	b:add("neck", "Ball", 1.15, 1.2, 1, 0, 0.16, 0, p.belly)
	b:pair("neck", "Wedge", 0.3, 0.9, 0.6, 0.55, 0.05, 0.12, p.skin, "SmoothPlastic", 190, 20, 26)
	b:joint("head", "neck", 0, 0.72, -0.35)
	b:add("head", "Ball", 1.24, 1.08, 1.18, 0, 0.12, 0, p.skin)
	b:pair("head", "Ball", 0.52, 0.5, 0.6, 0.42, -0.12, -0.2, p.belly)
	b:add("head", "Ball", 0.56, 0.48, 1, 0, -0.08, -0.72, p.belly)
	b:add("head", "Ball", 0.4, 0.2, 0.7, 0, 0.12, -0.74, p.deep)
	b:add("head", "Ball", 0.24, 0.2, 0.18, 0, 0.08, -1.2, "20303F")
	eyes(b, 0.38, 0.22, -0.47, 0.32, p, boss)
	b:pair("head", "Wedge", 0.42, 0.72, 0.3, 0.42, 0.78, 0.14, p.skin, "SmoothPlastic", 0, 180, 12)
	b:pair("head", "Wedge", 0.22, 0.46, 0.12, 0.42, 0.72, -0.02, p.glow, "SmoothPlastic", 0, 180, 12)
	b:joint("jaw", "head", 0, -0.26, -0.4)
	b:add("jaw", "Ball", 0.44, 0.2, 0.74, 0, -0.03, -0.26, p.skin)
	b:pair("jaw", "Wedge", 0.07, 0.16, 0.08, 0.14, 0.12, -0.52, "FFFFFF")
	-- Erkennungsmerkmal: Krone aus drei Eiskristallen
	b:shard("head", 0.24, 1.05, 0, 0.55, -0.16, p.glow, "Neon", 10, 45, 0, { glow = true })
	b:shard("head", 0.18, 0.72, 0.24, 0.56, -0.12, p.horn, "Neon", 10, 0, -24, { glow = true })
	b:shard("head", 0.18, 0.72, -0.24, 0.56, -0.12, p.horn, "Neon", 10, 0, 24, { glow = true })
	legs(b, p, { x = 0.45, y = -0.3, zf = -0.75, zb = 0.88, w = 0.36, h = 1.62 })
	local parent, size, z = "body", 0.55, 1.2
	for i = 1, 3 do
		local j = b:joint("tail" .. i, parent, 0, if i == 1 then 0.2 else 0, z, if i == 1 then 34 else -12)
		b:add(j, "Ball", size, size, 0.95, 0, 0, 0.34, if i == 2 then p.belly else p.skin)
		parent, size, z = j, if i == 1 then 0.78 else 0.6, 0.62
	end
	b:shard("tail3", 0.26, 0.85, 0, 0, 0.5, p.glow, "Neon", 90, 0, 0, { glow = true })
	b:pair("tail2", "Wedge", 0.2, 0.7, 0.4, 0.3, 0.05, 0.4, p.belly, "SmoothPlastic", 100, 0, 30)
end

local function manticore(b, boss)
	local p = P[b.variant]
	b:joint("body", "root", 0, 1.7, 0)
	b:add("body", "Ball", 1.36, 1.3, 2.4, 0, 0, 0.1, p.skin)
	b:add("body", "Ball", 1.5, 1.5, 1.3, 0, 0.1, -0.7, p.skin)
	b:add("body", "Ball", 0.98, 0.9, 2, 0, -0.28, 0, p.belly)
	for i = 0, 2 do
		b:pair("body", "Ball", 0.1, 0.3, 0.42, 0.66 - i * 0.04, 0.18, 0.05 + i * 0.42, p.glow, "Neon", 24, 0, 0)
	end
	b:joint("neck", "body", 0, 0.45, -0.9)
	b:add("neck", "Ball", 1.1, 1.15, 0.95, 0, 0.15, 0, p.deep)
	b:joint("head", "neck", 0, 0.66, -0.35)
	-- Mähnenkranz
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local long = if i % 2 == 0 then 1 else 0.78
		b:add("head", "Wedge", 0.4, 0.95 * long, 0.42, math.sin(a) * 0.82, 0.1 + math.cos(a) * 0.82, 0.28, if b.variant == "shadow" then (if i % 2 == 0 then "8F58DC" else "6A3FB4") elseif i % 2 == 0 then p.belly else p.deep, "SmoothPlastic", 0, 0, -math.deg(a))
	end
	b:add("head", "Ball", 1.26, 1.18, 1.1, 0, 0.1, 0, p.skin)
	b:add("head", "Ball", 0.72, 0.54, 0.62, 0, -0.14, -0.56, p.belly)
	b:add("head", "Ball", 0.26, 0.2, 0.2, 0, 0.05, -0.85, p.claw)
	eyes(b, 0.4, 0.2, -0.45, 0.33, p, boss)
	b:pair("head", "Ball", 0.46, 0.5, 0.22, 0.56, 0.72, 0.02, p.skin)
	b:pair("head", "Ball", 0.26, 0.3, 0.14, 0.56, 0.71, -0.08, p.glow)
	b:joint("jaw", "head", 0, -0.32, -0.3)
	b:add("jaw", "Ball", 0.56, 0.24, 0.6, 0, -0.04, -0.2, p.skin)
	b:pair("jaw", "Wedge", 0.09, 0.26, 0.1, 0.18, 0.12, -0.42, "FFF7DC")
	-- Erkennungsmerkmal 1: Mondsichel auf der Stirn
	for i = -2, 2 do
		local a = math.rad(i * 34)
		b:add("head", "Ball", 0.13, 0.17, 0.09, math.sin(a) * 0.2, 0.62 - math.cos(a) * 0.2, -0.42 + (0.62 - math.cos(a) * 0.2 - 0.45) * 0.5, p.horn, "Neon", 0, 0, i * 34 + 90, { glow = true })
	end
	legs(b, p, { x = 0.55, y = -0.3, zf = -0.72, zb = 0.8, w = 0.44, h = 1.42 })
	-- Erkennungsmerkmal 2: Skorpionschweif mit leuchtender Spitze
	local parent, size, z = "body", 0.62, 1.1
	for i = 1, 5 do
		local j = b:joint("tail" .. i, parent, 0, if i == 1 then 0.2 else 0, z, if i == 1 then -38 else -27)
		b:add(j, "Ball", size, size, 0.74, 0, 0, 0.28, if i % 2 == 0 then p.deep else p.skin)
		b:add(j, "Ball", size * 1.12, size * 0.4, 0.2, 0, size * 0.18, 0.05, p.glow)
		parent, size, z = j, size * 0.9, 0.55
	end
	b:joint("tip", "tail5", 0, 0, 0.58, -30)
	b:add("tip", "Ball", 0.66, 0.66, 0.72, 0, 0, 0.18, p.glow, "Neon", 0, 0, 0, { glow = true, tip = true })
	b:add("tip", "Wedge", 0.2, 0.7, 0.28, 0, 0.02, 0.72, p.horn, "Neon", 90, 0, 0, { glow = true, tip = true })
end

-- Körperteile. style ist die Spenderart, damit Rezepte Form und Farbe sichtbar ändern.
local function wings(b, style, y, z)
	for s = -1, 1, 2 do
		local j = b:joint(if s < 0 then "wingL" else "wingR", "body", s * 0.45, y, z)
		local k = b:joint(if s < 0 then "wingL2" else "wingR2", j, s * 1.15, 0.72, 0.08)
		if style == "glut" then
			b:add(j, "Cyl", 0.22, 1.42, 0.22, s * 0.57, 0.36, 0, "6B2530", "SmoothPlastic", 0, 0, -s * 57)
			b:add(j, "Block", 1.15, 0.75, 0.07, s * 0.72, 0.02, 0.07, "E0502F", "SmoothPlastic", 0, 0, s * 24)
			for i, f in ipairs({ { 78, 1.9 }, { 48, 2.05 }, { 18, 1.85 }, { -14, 1.45 } }) do
				local a = math.rad(f[1])
				local cx, cy = math.cos(a), math.sin(a)
				b:add(k, "Block", f[2], 0.66, 0.06, s * cx * f[2] * 0.48, cy * f[2] * 0.48 - 0.2, 0.05 + i * 0.03, if i % 2 == 0 then "F27A35" else "E0502F", "SmoothPlastic", 0, 0, s * f[1])
				b:add(k, "Cyl", 0.13, f[2] * 1.08, 0.13, s * cx * f[2] * 0.54, cy * f[2] * 0.54, 0, if i == 1 then "FFB04A" else "6B2530", if i == 1 then "Neon" else "SmoothPlastic", 0, 0, s * (f[1] - 90))
			end
			b:add(k, "Ball", 0.34, 0.34, 0.34, 0, 0, 0, "F2C968")
		elseif style == "frost" then
			b:add(j, "Cyl", 0.2, 1.4, 0.2, s * 0.57, 0.36, 0, "7FA8CC", "SmoothPlastic", 0, 0, -s * 57)
			for i, f in ipairs({ { 86, 2.3 }, { 64, 2.25 }, { 42, 2.05 }, { 20, 1.75 }, { -3, 1.4 }, { -28, 1.05 } }) do
				b:shard(k, 0.3 - i * 0.012, f[2], 0, 0, i * 0.05, if i % 2 == 0 then "BDF1FF" else "6FD9FF", if i % 2 == 0 then "Glass" else "Neon", 0, 0, s * (f[1] - 90), { t = if i % 2 == 0 then 0.25 else 0 })
			end
			b:shard(j, 0.26, 0.9, s * 0.6, 0.4, 0.05, "BDF1FF", "Glass", 0, 0, -s * 150, { t = 0.25 })
		else
			b:add(j, "Cyl", 0.2, 1.4, 0.2, s * 0.57, 0.36, 0, "261C44", "SmoothPlastic", 0, 0, -s * 57)
			for i, f in ipairs({ { 96, 1.7 }, { 66, 2.2 }, { 36, 2.1 }, { 6, 1.7 }, { -26, 1.2 } }) do
				local a = math.rad(f[1])
				b:add(k, "Ball", f[2], 0.74, 0.09, s * math.cos(a) * f[2] * 0.5, math.sin(a) * f[2] * 0.5, 0.03 * i, if i % 2 == 0 then "9A62E6" else "7646BE", "SmoothPlastic", 0, 0, s * f[1])
				b:add(k, "Ball", 0.2, 0.2, 0.16, s * math.cos(a) * f[2] * 0.82, math.sin(a) * f[2] * 0.82, 0.03 * i, "E9C8FF", "Neon")
			end
			b:add(k, "Ball", 0.42, 0.42, 0.2, 0, 0, -0.02, "EADFB4", "Neon")
		end
	end
end

local function armor(b, style, y, z)
	b:joint("shell", "body", 0, y, z)
	if style == "glut" then
		for i = 0, 2 do
			local w = 1.75 - i * 0.2
			b:add("shell", "Block", w, 0.3, 0.74, 0, 0.18 - i * 0.05, -0.42 + i * 0.72, "4E4150", "Basalt", -8, 0, 0)
			b:pair("shell", "Wedge", 0.74, 0.62, 0.3, w * 0.5 + 0.08, -0.14 - i * 0.04, -0.42 + i * 0.72, "62525F", "Basalt", 0, 90, 0)
			b:add("shell", "Block", w * 0.9, 0.12, 0.1, 0, 0.27 - i * 0.05, -0.05 + i * 0.72, "FF7A1E", "Neon")
			b:shard("shell", 0.34, 0.75 - i * 0.1, 0, 0.26 - i * 0.05, -0.42 + i * 0.72, "E3B04B", "Metal", 14, 45, 0)
		end
		b:pair("shell", "Ball", 0.72, 0.62, 0.86, 0.92, -0.12, -0.62, "4E4150", "Basalt")
		b:pair("shell", "Cyl", 0.18, 0.5, 0.18, 1.22, 0.06, -0.62, "E3B04B", "Metal", 0, 0, -52)
	elseif style == "frost" then
		for i = 0, 3 do
			b:shard("shell", 0.42 - i * 0.04, 1.25 - math.abs(i - 1) * 0.22, 0, 0.02, -0.62 + i * 0.52, if i % 2 == 0 then "6FD9FF" else "BDF1FF", if i % 2 == 0 then "Neon" else "Glass", 16, 45, 0, { t = if i % 2 == 0 then 0 else 0.2 })
			b:shard("shell", 0.32, 0.85, 0.4, -0.02, -0.5 + i * 0.5, "A8E8FF", "Ice", 14, 20, -38)
			b:shard("shell", 0.32, 0.85, -0.4, -0.02, -0.5 + i * 0.5, "A8E8FF", "Ice", 14, -20, 38)
		end
		b:pair("shell", "Block", 0.6, 0.5, 0.8, 0.82, -0.22, -0.55, "D9F6FF", "Ice", 0, 12, -28)
	else
		for i = 0, 2 do
			local w = 1.65 - i * 0.18
			b:add("shell", "Ball", w, 0.5, 0.95, 0, 0.1 - i * 0.04, -0.45 + i * 0.7, if i == 1 then "D8CFA8" else "4A3A80", if i == 1 then "Metal" else "SmoothPlastic")
			b:add("shell", "Ball", w * 1.04, 0.42, 0.16, 0, 0.12 - i * 0.04, -0.02 + i * 0.7, "EADFB4", "Neon")
		end
		b:pair("shell", "Ball", 0.8, 0.6, 0.86, 0.86, -0.12, -0.55, "D8CFA8", "Metal")
		for i = -3, 3 do
			local a = math.rad(i * 34)
			b:add("shell", "Ball", 0.4 - math.abs(i) * 0.07, 0.5, 0.16, math.sin(a) * 0.72, 1 - math.cos(a) * 0.72 + 0.15, 0.25, "F4E9BE", "Neon", 0, 0, i * 34 + 90)
		end
	end
end

local function heart(b, kind, y, z)
	b:joint("heart", "body", 0, y, z)
	if kind == "echo" then
  for i=0,5 do
   local a=math.rad(i*60)
   b:add("heart","Block",0.31,0.31,0.31,math.cos(a)*0.46,math.sin(a)*0.46,0,"7FFFE0","Neon",0,45,i*60)
  end
  b:add("heart","Ball",0.4,0.4,0.4,0,0,0,"FFF1A3","Neon")
 elseif kind == "vital" then
		b:add("heart", "Ball", 0.5, 0.5, 0.5, 0, 0, 0, "FF5C7A", "Neon", 0, 0, 0, { glow = true })
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			b:add("heart", "Ball", 0.18, 0.18, 0.18, math.cos(a) * 0.52, 0, math.sin(a) * 0.52, "FFD9A0", "Neon")
		end
	else
		b:shard("heart", 0.3, 0.62, 0, -0.1, 0, "FFF27A", "Neon", 0, 45, 0, { glow = true })
		b:shard("heart", 0.3, 0.42, 0, 0.1, 0, "FFF27A", "Neon", 180, 45, 0, { glow = true })
		for i = 0, 2 do
			local a = i * 120
			local r = math.rad(a)
			local x, zz = math.cos(r) * 0.62, math.sin(r) * 0.62
			b:add("heart", "Block", 0.09, 0.42, 0.09, x, 0.18, zz, "9FE8FF", "Neon", 0, -a, 28)
			b:add("heart", "Block", 0.09, 0.42, 0.09, x, -0.12, zz, "9FE8FF", "Neon", 0, -a, -28)
		end
	end
end

local builders = { glut = dragon, frost = wolf, shadow = manticore }

-- o = { egg, body = "wings" | "armor" | nil, style, heart, boss }
function Creatures.beast(o)
	local b = Spec.new()
	b.kind = "beast"
	local e=Catalog.eggs[o.egg]
 b.variant=o.egg
 b.egg=e.family
	b.boss = o.boss == true
	builders[e.family](b, o.boss)
 if e.index>3 then
  local t=e.crest
  if t%3==0 then
   for k=-2,2 do b:shard("head",0.19,0.6+0.07*t-math.abs(k)*0.13,k*0.25,0.46,-0.2,e.accent,"Metal",14,0,-k*12) end
  elseif t%3==1 then
   for sign=-1,1,2 do
    for j=0,2 do b:shard("head",0.16,0.62+0.08*t,sign*0.55,0.15+j*0.15,0.14*j,e.accent,"SmoothPlastic",24+j*12,0,-sign*(72-16*j)) end
   end
  else
   for k=0,7 do
    local a=math.rad(k*45)
    b:add("head","Block",0.36,0.12,0.18,math.sin(a)*0.74,1.08+0.05*t,math.cos(a)*0.74,e.accent,"Neon",0,k*45,0)
   end
  end
  b:pair("head","Wedge",0.29,0.3,0.66,0.51,0.28,-0.46,e.color,"Metal",0,15,12)
 end
 local start=#b.parts+1
	local donor=Catalog.eggs[o.style or o.egg]
 local style=donor.family
	if o.boss then
		wings(b, e.family, 0.55, 0)
		armor(b, e.family, 0.62, 0.15)
	elseif o.body == "wings" then
		wings(b, style, 0.5, -0.1)
	elseif o.body == "armor" then
		armor(b, style, 0.62, 0.1)
	end
	if donor.index>3 then
  for i=start,#b.parts do
   local part=b.parts[i]
   part.c=if part.m=="Neon" then donor.color elseif i%3==1 then donor.accent else donor.skin
  end
 end
 local paint=Shop.items[o.paint or "original"]
 if paint and paint.base and not o.boss then
  for i,part in ipairs(b.parts) do
   if part.c~="1A0F14" and part.c~="FFFFFF" then
    part.c=if part.m=="Neon" then paint.gem elseif i%4==0 or i>=start then paint.trim else paint.base
   end
  end
 end
 if o.heart ~= nil and not o.boss then
		heart(b, o.heart, if o.body == "armor" then 2.05 else 1.45, 0.75)
	end
	return b
end

function Creatures.minion(egg)
	local b = Spec.new()
	b.kind, b.egg = "minion", Catalog.eggs[egg].family
 local p = P[egg]
 egg=b.egg
	if egg == "glut" then
		b:joint("body", "root", 0, 1.55, 0)
		b:add("body", "Ball", 2, 1.9, 1.85, 0, 0, 0, "6B515B", "Basalt")
		b:add("body", "Ball", 1.5, 1.2, 0.5, 0, -0.1, -0.78, "E8622A", "Neon")
		b:pair("body", "Block", 0.12, 0.8, 0.12, 0.95, 0.15, 0, p.glow, "Neon", 0, 0, 18)
		b:pair("body", "Ball", 0.42, 0.5, 0.2, 0.36, 0.22, -0.98, "FFF3B8", "Neon")
		b:pair("body", "Ball", 0.18, 0.26, 0.14, 0.33, 0.2, -1.07, "2A1418")
		b:pair("body", "Wedge", 0.2, 0.16, 0.6, 0.36, 0.52, -0.95, "241A20", "Basalt", 0, 80, 0)
		b:add("body", "Ball", 0.5, 0.16, 0.12, 0, -0.32, -1.02, "2A1418")
		b:joint("tuft", "body", 0, 0.85, 0.05)
		b:shard("tuft", 0.42, 1.25, 0, 0, 0, "FFB233", "Neon", 8, 45, 0)
		b:shard("tuft", 0.32, 0.9, 0.3, -0.05, 0.05, "FF7A1E", "Neon", 6, 20, -26)
		b:shard("tuft", 0.32, 0.9, -0.3, -0.05, 0.05, "FF7A1E", "Neon", 6, -20, 26)
	elseif egg == "frost" then
		b:joint("body", "root", 0, 2.1, 0)
		b:add("body", "Cyl", 2, 0.4, 2, 0, -0.75, 0, "D7A64F", "Metal")
		b:add("body", "Cyl", 1.7, 0.9, 1.7, 0, -0.2, 0, "9FD8F2", "Ice")
		b:add("body", "Ball", 1.62, 1.5, 1.62, 0, 0.3, 0, "9FD8F2", "Ice")
		b:add("body", "Cyl", 0.5, 0.35, 0.5, 0, 1.1, 0, "D7A64F", "Metal")
		b:pair("body", "Ball", 0.36, 0.46, 0.2, 0.36, 0.3, -0.76, "10283F")
		b:pair("body", "Ball", 0.18, 0.2, 0.12, 0.38, 0.38, -0.87, "8BF0FF", "Neon")
		b:add("body", "Ball", 0.34, 0.2, 0.14, 0, -0.06, -0.84, "10283F")
		b:shard("body", 0.26, 0.8, 0, 1.2, 0, p.glow, "Neon", 0, 45, 0)
		b:joint("tuft", "body", 0, -0.8, 0)
		b:add("tuft", "Cyl", 0.16, 0.7, 0.16, 0, -0.3, 0, "8A6A2E", "Metal")
		b:add("tuft", "Ball", 0.5, 0.5, 0.5, 0, -0.7, 0, "6FD9FF", "Neon")
	else
		b:joint("body", "root", 0, 2.3, 0)
		b:add("body", "Ball", 1.7, 2, 1.5, 0, 0, 0, "5E4A9C")
		b:add("body", "Ball", 1.15, 1.3, 0.6, 0, -0.25, -0.52, "9A80DC")
		b:pair("body", "Ball", 0.86, 0.86, 0.3, 0.38, 0.4, -0.66, "7646BE")
		b:pair("body", "Ball", 0.62, 0.62, 0.24, 0.37, 0.4, -0.78, "F4E9BE", "Neon")
		b:pair("body", "Ball", 0.24, 0.32, 0.16, 0.35, 0.38, -0.88, "161028")
		b:add("body", "Wedge", 0.26, 0.26, 0.42, 0, 0.12, -0.9, "EADFB4", "SmoothPlastic", 0, 0, 180)
		b:pair("body", "Wedge", 0.34, 0.75, 0.34, 0.6, 1.05, 0, "5E4A9C", "SmoothPlastic", 0, 180, -22)
		b:pair("body", "Wedge", 0.16, 0.2, 0.36, 0.3, -1.05, -0.15, "EADFB4")
		b:joint("tuft", "body", 0, -0.6, 0.6)
		b:add("tuft", "Ball", 0.7, 0.2, 0.9, 0, 0, 0.3, "7646BE")
	end
	for s = -1, 1, 2 do
		local a = b:joint(if s < 0 then "armL" else "armR", "body", s * 0.95, 0.05, -0.1)
		if egg == "glut" then
			b:add(a, "Ball", 0.5, 0.8, 0.55, s * 0.16, -0.32, 0, "6B515B", "Basalt")
			b:add(a, "Ball", 0.6, 0.55, 0.62, s * 0.22, -0.72, -0.08, "E8622A", "Neon")
			local l = b:joint(if s < 0 then "legL" else "legR", "root", s * 0.48, 0.85, 0)
			b:add(l, "Cyl", 0.5, 0.7, 0.5, 0, -0.3, 0, "4C3A44", "Basalt")
			b:add(l, "Ball", 0.72, 0.42, 0.95, 0, -0.65, -0.12, "6B515B", "Basalt")
		elseif egg == "frost" then
			b:shard(a, 0.26, 0.95, s * 0.05, 0, 0, "BDF1FF", "Ice", -30, 0, -s * 130)
		else
			b:add(a, "Ball", 1.5, 0.75, 0.16, s * 0.65, -0.05, 0.1, "9A62E6", "SmoothPlastic", 0, 0, -s * 24)
			b:add(a, "Ball", 1.1, 0.5, 0.14, s * 0.6, -0.4, 0.16, "7646BE", "SmoothPlastic", 0, 0, -s * 40)
		end
	end
	return b
end

function Creatures.crystal(egg)
	local b = Spec.new()
	b.kind, b.egg = "crystal", egg
	local p = P[egg]
	b:joint("body", "root", 0, 0, 0)
	b:add("body", "Cyl", 4, 0.8, 4, 0, 0.3, 0, "2B2634", "Slate")
	b:add("body", "Cyl", 3, 0.7, 3, 0, 0.8, 0, "3A3345", "Slate", 0, 30, 0)
	b:joint("core", "body", 0, 1, 0)
	b:shard("core", 1.15, 5.2, 0, 0, 0, "FFF08A", "Neon", 0, 45, 0, { glow = true })
	b:shard("core", 0.8, 3.4, 0.7, 0, 0.2, p.glow, "Glass", 0, 20, -20, { t = 0.15 })
	b:shard("core", 0.8, 3, -0.7, 0, 0.1, p.glow, "Glass", 0, -20, 22, { t = 0.15 })
	b:shard("core", 0.65, 2.4, 0.1, 0, -0.75, p.horn, "Glass", -24, 0, 0, { t = 0.15 })
	return b
end

-- Eierschale aus Platten. groups = Zahl der Bruchstücke (0 = unbeweglich), rift = Öffnung in Grad.
function Creatures.shellInto(b, joint, egg, cx, cy, cz, w, h, rows, cols, rift, groups, facing)
	local colors = { glut = { "6A4A52", "7C5556", "8F6258" }, frost = { "8DB8D6", "B4D8EC", "D9F0FB" }, shadow = { "55429A", "6A52B4", "8268CC" } }
	local p = P[egg]
 local set=colors[egg] or {p.skin,p.deep,p.horn}
	facing = facing or 180
	for i = 1, rows do
		local t0 = -1 + (i - 0.5) / rows * 2
		local ang = t0 * math.pi / 2
		local y = math.sin(ang)
		local r = math.cos(ang) * (1 - 0.16 * y)
		local n = math.max(5, math.floor(cols * (0.35 + 0.65 * math.cos(ang)) + 0.5))
		local tall = h / 2 * math.pi / rows * (0.55 + 0.45 * math.cos(ang)) * 1.16
		for k = 0, n - 1 do
			local a = (k + (i % 2) * 0.5) / n * 360
			local off = (a + 180) % 360 - 180
			local open = rift * (1 - math.abs(t0 + 0.05) * 0.95) + (if i % 2 == 0 then rift * 0.22 else -rift * 0.18)
			if rift == 0 or math.abs(off) > open then
				local ra = math.rad(a + facing)
				local wide = 2 * math.pi * (w / 2) * r / n * 1.1
				local px, pz = -math.sin(ra) * r * w / 2, -math.cos(ra) * r * w / 2
				local j, qx, qy, qz = joint, cx + px, cy + y * h / 2, cz + pz
				if groups > 0 then
					local g = math.floor(a / 360 * groups / 2) + (if t0 > 0 then groups / 2 else 0)
					j = "piece" .. (g + 1)
					qx, qy, qz = px, y * h / 2, pz
				end
				local tilt = math.deg(math.atan2(math.sin(ang) * w / 2, math.cos(ang) * h / 2))
				b:add(j, "Block", math.max(wide, 0.1), tall, w * 0.05, qx, qy, qz, set[math.floor(b:rnd(1, 3.99))], if egg == "frost" then "Ice" else "Slate", tilt, a + facing, b:rnd(-3, 3))
				if rift > 0 and math.abs(off) < open + 360 / n * 1.02 then
					local side = if off > 0 then -1 else 1
					local rb = math.rad(a + facing + side * 180 / n * 1.02)
					b:add(j, "Block", w * 0.028, tall * 1.02, w * 0.07, cx - math.sin(rb) * r * w / 2, cy + y * h / 2, cz - math.cos(rb) * r * w / 2, p.glow, "Neon", tilt, a + facing, b:rnd(-14, 14))
				end
			end
		end
	end
end

function Creatures.hatchEgg(egg)
	local b = Spec.new(11)
	b.kind, b.egg = "shell", egg
	b:joint("body", "root", 0, 2.6, 0)
	for i = 1, 8 do
		b:joint("piece" .. i, "body", 0, 0, 0)
	end
	Creatures.shellInto(b, "body", egg, 0, 0, 0, 3.9, 5.2, 6, 11, 0, 8)
	b:joint("core", "body", 0, 0, 0)
	b:add("core", "Ball", 3.5, 4.8, 3.5, 0, 0, 0, P[egg].glow, "Neon")
	return b
end

function Creatures.hero()
	local b = Spec.new()
	b.kind = "hero"
	local cloth, dark, skin, gold = "2F6F8F", "22303F", "E8B48C", "E3B04B"
	b:joint("body", "root", 0, 2.75, 0)
	b:add("body", "Block", 1.5, 1.35, 0.85, 0, 0.35, 0, cloth)
	b:add("body", "Block", 1.35, 0.5, 0.8, 0, -0.45, 0, dark)
	b:add("body", "Block", 1.56, 0.2, 0.92, 0, -0.22, 0, "7A4B2A")
	b:add("body", "Block", 0.34, 0.28, 0.1, 0, -0.22, -0.48, gold, "Metal")
	b:add("body", "Block", 0.24, 1.5, 0.92, 0.1, 0.35, 0, "7A4B2A", "SmoothPlastic", 0, 0, 34)
	b:pair("body", "Ball", 0.78, 0.55, 0.9, 0.86, 0.9, 0, gold, "Metal")
	b:joint("scarf", "body", 0, 0.98, 0.3)
	b:add("scarf", "Cyl", 1.15, 0.34, 1.1, 0, 0.06, -0.3, "E0532F")
	b:add("scarf", "Block", 0.46, 1.5, 0.12, 0.22, -0.55, 0.3, "E0532F", "SmoothPlastic", -18, 0, 6)
	b:joint("head", "body", 0, 1.2, 0)
	b:add("head", "Ball", 1.25, 1.3, 1.2, 0, 0.5, 0, skin)
	b:add("head", "Ball", 1.42, 1.15, 1.36, 0, 0.78, 0.12, "5A3422")
	b:add("head", "Wedge", 0.9, 0.5, 0.7, 0, 1.22, -0.28, "5A3422", "SmoothPlastic", 0, 0, 0)
	b:pair("head", "Ball", 0.18, 0.28, 0.1, 0.25, 0.48, -0.58, "20161A")
	b:joint("armL", "body", -0.98, 0.8, 0)
	b:joint("armR", "body", 0.98, 0.8, 0)
	for _, j in ipairs({ "armL", "armR" }) do
		b:add(j, "Block", 0.5, 0.95, 0.55, 0, -0.45, 0, cloth)
		b:add(j, "Block", 0.52, 0.55, 0.57, 0, -1.1, 0, "7A4B2A")
		b:add(j, "Ball", 0.46, 0.42, 0.46, 0, -1.46, 0, skin)
	end
	b:joint("blade", "armR", 0, -1.45, -0.1)
	b:add("blade", "Cyl", 0.17, 0.6, 0.17, 0, 0, 0, "4A2E20", "SmoothPlastic", 90, 0, 0)
	b:add("blade", "Block", 0.75, 0.16, 0.16, 0, 0, -0.34, gold, "Metal")
	b:shard("blade", 0.3, 2.7, 0, 0, -0.4, "FFD08A", "Neon", -90, 0, 0)
	for s = -1, 1, 2 do
		local j = b:joint(if s < 0 then "legL" else "legR", "root", s * 0.4, 2.1, 0)
		b:add(j, "Block", 0.6, 1.1, 0.66, 0, -0.5, 0, dark)
		b:add(j, "Block", 0.66, 0.9, 0.76, 0, -1.5, -0.03, "7A4B2A")
		b:add(j, "Block", 0.66, 0.28, 1, 0, -1.96, -0.14, "4A2E20")
	end
	return b
end

return Creatures
