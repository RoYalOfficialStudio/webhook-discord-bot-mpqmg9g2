--!nonstrict
-- Kleine Bausteine für die Oberfläche. Alle Größen in UI-Pixeln.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Anim = require(Shared.Anim)
local Creatures = require(Shared.Creatures)
local ModelBuilder = require(Shared.ModelBuilder)

local Ui = { textScale = 1 }
Ui.color = {
	ink = Color3.fromHex("2A1B2E"), paper = Color3.fromHex("FFF3DF"), paper2 = Color3.fromHex("F6DFBD"), plum = Color3.fromHex("2B1E38"),
	ember = Color3.fromHex("FF7A1E"), gold = Color3.fromHex("FFD98A"), soft = Color3.fromHex("5D4A5C"), off = Color3.fromHex("D8CBB8"),
	red = Color3.fromHex("E5484D"), sky = Color3.fromHex("8FDCFF"), good = Color3.fromHex("1F6B3A"), bad = Color3.fromHex("A32A16"), dark = Color3.fromHex("1B1124"),
}
local C = Ui.color

function Ui.new(class, props, children)
	local o = Instance.new(class)
	local parent = props.Parent
	for k, v in pairs(props) do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = o
	end
	o.Parent = parent
	return o
end

function Ui.corner(px)
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, px) })
end
function Ui.pad(px)
	local u = UDim.new(0, px)
	return Ui.new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end
function Ui.list(gap, horizontal, align)
	return Ui.new("UIListLayout", {
		Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
	})
end

function Ui.frame(props, children)
	props.BorderSizePixel = 0
	props.BackgroundColor3 = props.BackgroundColor3 or C.paper
	return Ui.new("Frame", props, children)
end

function Ui.text(text, size, props)
	local p = {
		BackgroundTransparency = 1, Text = text, TextSize = math.floor(size * Ui.textScale), Font = Enum.Font.GothamBold, TextColor3 = C.ink,
		TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return Ui.new("TextLabel", p)
end
function Ui.title(text, size, props)
	props = props or {}
	props.Font = Enum.Font.FredokaOne
	return Ui.text(text, size, props)
end

-- Mindestens 52 Pixel hoch und über Activated bedienbar
function Ui.button(text, callback, props, enabled)
	local p = {
		Text = text, Font = Enum.Font.FredokaOne, TextSize = math.floor(18 * Ui.textScale), TextColor3 = C.ink, BackgroundColor3 = C.ember, BorderSizePixel = 0,
		Size = UDim2.fromOffset(160, 52), TextWrapped = true, AutoButtonColor = enabled ~= false,
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	if enabled == false then
		p.BackgroundColor3, p.TextColor3, p.Active = C.off, Color3.fromHex("6D6070"), false
	end
	local b = Ui.new("TextButton", p, { Ui.corner(14) })
	if enabled ~= false and callback ~= nil then
		b.Activated:Connect(callback)
	end
	return b
end

function Ui.meter(value, props)
	local p = { BackgroundColor3 = Color3.fromHex("D9C19C"), Size = UDim2.new(1, 0, 0, 12) }
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return Ui.frame(p, { Ui.corner(6), Ui.frame({ BackgroundColor3 = C.ember, Size = UDim2.fromScale(math.clamp(value, 0, 1), 1) }, { Ui.corner(6) }) })
end

-- Standbild eines Wesens
function Ui.portrait(options, props, dark)
	local spec = Creatures.beast(options)
	local rig = ModelBuilder.rig(spec, { silhouette = if dark then Color3.fromHex("6B5468") else nil })
	rig:apply(CFrame.Angles(0, math.pi + 0.7, 0), Anim.pose(spec, { t = 0.9 }, {}))
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 4.2, 11.5), Vector3.new(0, 2.05, 0))
	local p = { BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 180, 200), LightColor = Color3.fromRGB(255, 240, 220), LightDirection = Vector3.new(-1, -1.4, -1.4), Size = UDim2.fromOffset(110, 100) }
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	local view = Ui.new("ViewportFrame", p, { camera, rig.model })
	view.CurrentCamera = camera
	return view
end

return Ui
