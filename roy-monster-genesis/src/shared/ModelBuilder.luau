--!nonstrict
-- Setzt Bauteildaten in Roblox-Parts um. Keine fremden Assets, keine Mesh-IDs.
local ModelBuilder = {}
ModelBuilder.__index = ModelBuilder

local function rotation(rx, ry, rz)
	return CFrame.fromOrientation(math.rad(rx), math.rad(ry), math.rad(rz))
end

function ModelBuilder.part(p, scale, o)
	local part
	local size = Vector3.new(p.sx, p.sy, p.sz) * scale
	local turn = CFrame.new()
	if p.s == "Wedge" then
		part = Instance.new("WedgePart")
	else
		part = Instance.new("Part")
		if p.s == "Cyl" then
			part.Shape = Enum.PartType.Cylinder
			size = Vector3.new(size.Y, size.X, size.Z)
			turn = CFrame.fromOrientation(0, 0, math.rad(90))
		elseif p.s == "Ball" then
			if math.abs(p.sx - p.sy) < 0.02 and math.abs(p.sx - p.sz) < 0.02 then
				part.Shape = Enum.PartType.Ball
			else
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
			end
		end
	end
	part.Size = size
	part.Anchored = true
	part.CanCollide = p.col == true and o.collide == true
	part.CanTouch = false
	part.CanQuery = part.CanCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material[p.m]
	part.Color = Color3.fromHex(p.c)
	part.Transparency = p.t or 0
	part.CastShadow = p.m ~= "Neon" and p.m ~= "Glass" and math.max(p.sx, p.sy, p.sz) * scale > 1.2
	if o.silhouette then
		part.Color, part.Material, part.Transparency = o.silhouette, Enum.Material.SmoothPlastic, 0
	elseif o.hologram then
		part.Color, part.Material, part.Transparency, part.CastShadow = o.hologram, Enum.Material.Neon, 0.6, false
	end
	return part, CFrame.new(p.x * scale, p.y * scale, p.z * scale) * rotation(p.rx, p.ry, p.rz) * turn
end

-- Unbewegliche Szene an einem festen Ort
function ModelBuilder.static(spec, origin, name)
	local model = Instance.new("Model")
	model.Name = name
	local gates = { {}, {} }
	for _, p in ipairs(spec.parts) do
		local part, offset = ModelBuilder.part(p, 1, { collide = true })
		part.CFrame = origin * offset
		if p.light then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = part.Color, 14 + p.light * 5, 1.2, false
			light.Parent = part
		end
		if p.gate then
			table.insert(gates[p.gate], part)
		end
		part.Parent = model
	end
	return model, gates
end

-- Bewegliches Modell. Alle Teile sind verankert und werden gesammelt verschoben.
function ModelBuilder.rig(spec, o)
	o = o or {}
	local scale = o.scale or 1
	local self = setmetatable({ spec = spec, scale = scale, parts = {}, frames = {}, joints = {}, items = {}, out = {}, tips = {}, colors = {} }, ModelBuilder)
	self.model = Instance.new("Model")
	self.model.Name = o.name or spec.kind
	local index = { root = 0 }
	for i, name in ipairs(spec.order) do
		local j = spec.joints[name]
		index[name] = i
		self.joints[i] = { name = name, parent = index[j.parent] or 0, rest = CFrame.new(j.x * scale, j.y * scale, j.z * scale) * rotation(j.rx, j.ry, j.rz) }
	end
	for _, p in ipairs(spec.parts) do
		local part, offset = ModelBuilder.part(p, scale, o)
		table.insert(self.parts, part)
		table.insert(self.items, { joint = index[p.j], offset = offset })
		table.insert(self.colors, part.Color)
		if p.tip then
			table.insert(self.tips, part)
		end
		if p.glow and o.lights and not self.light then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = part.Color, 8 * math.sqrt(scale), 1.4, false
			light.Parent = part
			self.light = light
		end
		part.Parent = self.model
	end
	self.world = {}
	return self
end

function ModelBuilder:apply(root, out)
	local world, scale = self.world, self.scale
	world[0] = root
	for i, j in ipairs(self.joints) do
		local cf = world[j.parent] * j.rest
		local v = out[j.name]
		if v ~= nil then
			cf = cf * CFrame.new(v.x * scale, v.y * scale, v.z * scale) * rotation(v.rx, v.ry, v.rz)
		end
		world[i] = cf
	end
	for i, item in ipairs(self.items) do
		self.frames[i] = world[item.joint] * item.offset
	end
	if self.light then
		self.light.Brightness = 1 + (out.glow or 0) + (out.tipGlow or 0) * 4
	end
	if self.model.Parent == nil or self.still then
		for i, part in ipairs(self.parts) do
			part.CFrame = self.frames[i]
		end
	else
		workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function ModelBuilder:flash(k)
	k = math.floor(k * 5 + 0.5) / 5
	if self.flashed == k then
		return
	end
	self.flashed = k
	local white = Color3.new(1, 0.95, 0.85)
	for i, part in ipairs(self.parts) do
		part.Color = self.colors[i]:Lerp(white, k)
	end
end

function ModelBuilder:setVisible(on)
	self.model.Parent = if on then self.home else nil
end

function ModelBuilder:destroy()
	self.model:Destroy()
end

return ModelBuilder
