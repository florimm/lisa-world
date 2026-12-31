--!strict
-- Small helpers for building things out of plain parts, so the game needs no uploaded assets.
local Kit = {}

export type Look = {
	material: Enum.Material?,
	transparency: number?,
	collide: boolean?,
	shadow: boolean?,
}

local function finish(part: BasePart, parent: Instance, size: Vector3, cf: CFrame, color: Color3, look: Look?)
	local l: Look = look or {}
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = l.material or Enum.Material.SmoothPlastic
	part.Transparency = l.transparency or 0
	part.CanCollide = l.collide == true
	part.CanTouch = false
	part.CastShadow = l.shadow ~= false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

function Kit.block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, look: Look?): Part
	local part = Instance.new("Part")
	finish(part, parent, size, cf, color, look)
	return part
end

function Kit.ball(parent: Instance, diameter: number, cf: CFrame, color: Color3, look: Look?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	finish(part, parent, Vector3.new(diameter, diameter, diameter), cf, color, look)
	return part
end

-- An upright cylinder. Roblox cylinders lie along X, so this stands them up.
function Kit.cylinder(parent: Instance, diameter: number, height: number, cf: CFrame, color: Color3, look: Look?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	finish(part, parent, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.pi / 2), color, look)
	return part
end

-- The slope rises from the front (-Z) to the back (+Z).
function Kit.wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, look: Look?): WedgePart
	local part = Instance.new("WedgePart")
	finish(part, parent, size, cf, color, look)
	return part
end

-- A stack of shrinking discs, which reads as a cone.
function Kit.cone(parent: Instance, diameter: number, height: number, steps: number, cf: CFrame, color: Color3, look: Look?)
	for step = 1, steps do
		local width = diameter * (1 - (step - 1) / steps)
		local y = height * (step - 0.5) / steps
		Kit.cylinder(parent, width, height / steps, cf * CFrame.new(0, y, 0), color, look)
	end
end

function Kit.model(parent: Instance, name: string, cf: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	model.WorldPivot = cf
	model.Parent = parent
	return model
end

function Kit.text(parent: Instance, text: string, color: Color3, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = parent
	return label
end

-- A floating label that stays readable from far away.
function Kit.label(adornee: BasePart, text: string, color: Color3, height: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(170, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 400
	gui.Parent = adornee
	local label = Kit.text(gui, text, color, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	label.TextStrokeTransparency = 0.2
	return gui
end

return Kit
