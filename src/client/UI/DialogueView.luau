--!strict
-- TEMPORARY placeholder for the dialogue box, built in code until there is a real one from Studio.
-- To replace it, keep start, show and hide. It draws what it is given and knows no rules.

local Players = game:GetService("Players")

local InteractionLogic = require(script.Parent.Parent.Interaction.InteractionLogic)

local DialogueView = {}

local TEXT_COLOR = Color3.fromRGB(240, 240, 240)
local BOX_COLOR = Color3.fromRGB(30, 32, 38)
local BUTTON_COLOR = Color3.fromRGB(65, 70, 84)

local gui: ScreenGui? = nil
local titleLabel: TextLabel
local bodyLabel: TextLabel
local primaryButton: TextButton
local secondaryButton: TextButton
local shown: InteractionLogic.Content? = nil

local function newLabel(parent: Instance, y: number, height: number, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(16, y)
	label.Size = UDim2.new(1, -32, 0, height)
	label.Font = font
	label.TextSize = 20
	label.TextColor3 = TEXT_COLOR
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Parent = parent
	return label
end

-- right is the distance from the box's right edge
local function newButton(parent: Instance, right: number): TextButton
	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -right, 1, -12)
	button.Size = UDim2.fromOffset(120, 44)
	button.BackgroundColor3 = BUTTON_COLOR
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 18
	button.TextColor3 = TEXT_COLOR
	button.Parent = parent
	return button
end

function DialogueView.start(onAction: (InteractionLogic.Action) -> ())
	local screen = Instance.new("ScreenGui")
	screen.Name = "DialoguePlaceholder"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 10 -- above the thumbstick
	screen.Enabled = false

	-- A button, so pressing anywhere on it can advance the conversation
	local box = Instance.new("TextButton")
	box.Text = ""
	box.AutoButtonColor = false
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.new(0.5, 0, 1, -24)
	box.Size = UDim2.new(0.9, 0, 0, 180)
	box.BackgroundColor3 = BOX_COLOR
	box.BorderSizePixel = 0
	box.Parent = screen

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(640, math.huge)
	limit.Parent = box

	titleLabel = newLabel(box, 12, 24, Enum.Font.GothamBold)
	bodyLabel = newLabel(box, 42, 74, Enum.Font.Gotham)
	secondaryButton = newButton(box, 16)
	primaryButton = newButton(box, 148)

	box.Activated:Connect(function()
		if shown and shown.boxAction then
			onAction(shown.boxAction)
		end
	end)
	primaryButton.Activated:Connect(function()
		if shown and shown.primary then
			onAction(shown.primary.action)
		end
	end)
	secondaryButton.Activated:Connect(function()
		if shown then
			onAction(shown.secondary.action)
		end
	end)

	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = screen
end

function DialogueView.show(content: InteractionLogic.Content)
	if not gui then
		return
	end
	shown = content
	titleLabel.Text = content.title
	bodyLabel.Text = content.body
	primaryButton.Visible = content.primary ~= nil
	if content.primary then
		primaryButton.Text = content.primary.label
	end
	secondaryButton.Text = content.secondary.label
	gui.Enabled = true
end

function DialogueView.hide()
	shown = nil
	if gui then
		gui.Enabled = false
	end
end

return DialogueView
