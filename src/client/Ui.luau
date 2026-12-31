--!strict
-- Shared look for every panel: rounded dark cards with chunky friendly text.
local Ui = {}

Ui.Dark = Color3.fromRGB(26, 28, 46)
Ui.White = Color3.new(1, 1, 1)
Ui.Muted = Color3.fromRGB(190, 196, 220)
Ui.Gold = Color3.fromRGB(255, 208, 74)
Ui.Good = Color3.fromRGB(120, 232, 140)
Ui.Bad = Color3.fromRGB(255, 142, 130)
Ui.Photo = Color3.fromRGB(140, 214, 255)

function Ui.round(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

function Ui.stroke(parent: GuiObject, color: Color3, thickness: number): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

function Ui.card(parent: Instance, name: string, size: UDim2, position: UDim2, anchor: Vector2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchor
	frame.BackgroundColor3 = Ui.Dark
	frame.BackgroundTransparency = 0.12
	frame.BorderSizePixel = 0
	frame.Parent = parent
	Ui.round(frame, 16)
	return frame
end

function Ui.label(parent: Instance, text: string, textSize: number, color: Color3, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextWrapped = true
	label.Size = size
	label.Position = position
	label.Parent = parent
	return label
end

function Ui.button(parent: Instance, name: string, size: UDim2, position: UDim2, anchor: Vector2, color: Color3): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = true
	button.Size = size
	button.Position = position
	button.AnchorPoint = anchor
	button.BackgroundColor3 = color
	button.BorderSizePixel = 0
	button.Parent = parent
	Ui.round(button, 16)
	return button
end

return Ui
