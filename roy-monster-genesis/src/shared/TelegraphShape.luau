--!nonstrict
-- Zerlegt Warnflächen in flache Blöcke: { x, z, sx, sz, yaw } in Bodenkoordinaten.
local TelegraphShape = {}

local function sector(list, tg, from, to, inner)
	local span = to - from
	local n = math.max(1, math.ceil(span / 13))
	local step = span / n
	local rings = math.max(1, math.ceil((tg.r - inner) / 6.5))
	for i = 1, n do
		local a = math.rad(from + (i - 0.5) * step)
		for k = 1, rings do
			local r0 = inner + (tg.r - inner) * (k - 1) / rings
			local r1 = inner + (tg.r - inner) * k / rings
			local mid = (r0 + r1) / 2
			table.insert(list, {
				x = tg.x + math.cos(a) * mid, z = tg.z + math.sin(a) * mid,
				sx = 2 * mid * math.tan(math.rad(step / 2)), sz = r1 - r0, yaw = math.pi / 2 - a,
			})
		end
	end
end

function TelegraphShape.blocks(tg)
	local list = {}
	if tg.shape == "line" then
		table.insert(list, { x = tg.x + tg.dx * tg.len / 2, z = tg.z + tg.dz * tg.len / 2, sx = tg.half * 2, sz = tg.len, yaw = math.atan2(tg.dx, tg.dz) })
	elseif tg.shape ~= "circle" then
		local a = math.deg(math.atan2(tg.dz, tg.dx))
		if tg.shape == "cone" then
			sector(list, tg, a - tg.half, a + tg.half, 0)
		else
			sector(list, tg, a + tg.half, a + 360 - tg.half, tg.inner)
		end
	end
	return list
end

return TelegraphShape
