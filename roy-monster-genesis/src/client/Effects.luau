--!nonstrict
-- Warnflächen, Funken und Schadenszahlen aus festen Vorräten. Im Kampf wird nichts neu angelegt.
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TelegraphShape = require(Shared.TelegraphShape)

local Effects = { reduced = false }
local folder
local tiles, free, active = {}, {}, {}
local sparks, sparkAt = {}, 0
local numbers, numberAt = {}, 0
local FAR = CFrame.new(0, -350, 0)
local RED, CREAM = Color3.fromHex("FF3B1F"), Color3.fromHex("FFF0C8")

local function flat(shape)
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.CFrame = Enum.Material.Neon, RED, FAR
	p.Parent = folder
	return p
end

function Effects.init()
	folder = Instance.new("Folder")
	folder.Name = "Effekte"
	folder.Parent = Workspace
	free.block, free.disc = {}, {}
	for _ = 1, 170 do
		table.insert(free.block, flat(Enum.PartType.Block))
	end
	for _ = 1, 24 do
		table.insert(free.disc, flat(Enum.PartType.Cylinder))
	end
	for i = 1, 8 do
		local p = flat(Enum.PartType.Block)
		p.Transparency, p.Size = 1, Vector3.new(1, 1, 1)
		local e = Instance.new("ParticleEmitter")
		e.Enabled, e.Lifetime, e.Speed = false, NumberRange.new(0.35, 0.7), NumberRange.new(8, 18)
		e.SpreadAngle, e.Acceleration, e.LightEmission = Vector2.new(180, 180), Vector3.new(0, -26, 0), 0.8
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		e.Parent = p
		sparks[i] = { part = p, emitter = e }
	end
	for i = 1, 12 do
		local p = flat(Enum.PartType.Block)
		p.Transparency, p.Size = 1, Vector3.new(1, 1, 1)
		local g = Instance.new("BillboardGui")
		g.Size, g.AlwaysOnTop, g.Enabled = UDim2.fromOffset(220, 40), true, false
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Font, t.TextStrokeTransparency = UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne, 0.2
		t.Parent, g.Parent = g, p
		numbers[i] = { part = p, gui = g, label = t, life = 0, at = Vector3.zero }
	end
	table.clear(tiles)
end

function Effects.burst(position, color, amount)
	if Effects.reduced then
		amount = math.ceil(amount / 3)
	end
	sparkAt = sparkAt % #sparks + 1
	local s = sparks[sparkAt]
	s.part.CFrame = CFrame.new(position)
	s.emitter.Color = ColorSequence.new(color)
	s.emitter:Emit(amount)
end

function Effects.number(text, position, color, size)
	numberAt = numberAt % #numbers + 1
	local n = numbers[numberAt]
	n.life, n.at = 0.9, position + Vector3.new(math.random() * 2 - 1, 0, 0)
	n.label.Text, n.label.TextColor3, n.label.TextSize = text, color, size or 26
	n.gui.Enabled = true
end

function Effects.telegraph(e, origin)
	local t = { t = 0, warn = e.warn, parts = {}, shape = e.shape }
	local y = origin.Y + 0.32
	if e.shape == "circle" then
		for i = 1, 3 do
			local p = table.remove(free.disc)
			if p == nil then
				break
			end
			local r = if i == 1 then e.r + 0.3 else e.r
			p.Size = Vector3.new(0.1, r * 2, r * 2)
			p.CFrame = CFrame.new(origin.X + e.x, y + i * 0.05, origin.Z + e.z) * CFrame.Angles(0, 0, math.rad(90))
			p.Color, p.Transparency = if i == 1 then CREAM else RED, if i == 1 then 0.35 elseif i == 2 then 0.45 else 0.1
			table.insert(t.parts, { part = p, kind = "disc", grow = i == 3, r = e.r })
		end
	else
		for _, b in ipairs(TelegraphShape.blocks(e)) do
			local p = table.remove(free.block)
			if p == nil then
				break
			end
			p.Size = Vector3.new(b.sx, 0.1, b.sz)
			p.CFrame = CFrame.new(origin.X + b.x, y, origin.Z + b.z) * CFrame.Angles(0, b.yaw, 0)
			p.Color, p.Transparency = RED, 0.65
			table.insert(t.parts, { part = p, kind = "block" })
		end
	end
	active[e.id] = t
end

function Effects.clear(id)
	for key, t in pairs(active) do
		if id == nil or key == id then
			for _, q in ipairs(t.parts) do
				q.part.CFrame = FAR
				table.insert(free[q.kind], q.part)
			end
			active[key] = nil
		end
	end
end

function Effects.step(dt)
	for _, t in pairs(active) do
		t.t += dt
		local k = math.clamp(t.t / t.warn, 0, 1)
		for _, q in ipairs(t.parts) do
			if q.grow then
				local d = math.max(0.2, q.r * 2 * k)
				q.part.Size = Vector3.new(0.1, d, d)
			elseif q.kind == "block" then
				q.part.Transparency = 0.7 - 0.55 * k
			end
		end
	end
	for _, n in ipairs(numbers) do
		if n.life > 0 then
			n.life -= dt
			n.part.CFrame = CFrame.new(n.at + Vector3.new(0, (0.9 - n.life) * 3.5, 0))
			n.label.TextTransparency = math.clamp(1 - n.life * 3, 0, 1)
			if n.life <= 0 then
				n.gui.Enabled = false
			end
		end
	end
end

return Effects
