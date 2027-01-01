--!strict
-- The dialogue box. It draws what it is given and knows no rules. A box built in Studio is found by its tags
-- (Config/Hud); without one, a TEMPORARY placeholder built in code is shown. See docs/systems/hud.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Hud)

local InteractionLogic = require(script.Parent.Parent.Interaction.InteractionLogic)
local Tagged = require(script.Parent.Tagged)

local DialogueView = {}

local Tags, textTag = Config.dialogue, Config.textTag

local TEXT_COLOR = Color3.fromRGB(240, 240, 240)
local BOX_COLOR = Color3.fromRGB(30, 32, 38)
local BUTTON_COLOR = Color3.fromRGB(65, 70, 84)

local gui: ScreenGui? = nil
local titleLabel: TextLabel
local bodyLabel: TextLabel
local primaryButton: TextButton
local secondaryButton: TextButton
local shown: InteractionLogic.Content? = nil
-- The elements built in Studio whose presses are already listened to
local listening: { [GuiButton]: boolean } = setmetatable({}, { __mode = "k" }) :: any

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

local function listen(
	object: GuiObject,
	action: () -> InteractionLogic.Action?,
	onAction: (InteractionLogic.Action) -> ()
)
	if not object:IsA("GuiButton") or listening[object] then
		return
	end
	listening[object] = true
	object.Activated:Connect(function()
		local chosen = action()
		if chosen then
			onAction(chosen)
		end
	end)
end

local function boxAction(): InteractionLogic.Action?
	return shown and shown.boxAction
end

local function primaryAction(): InteractionLogic.Action?
	local primary = shown and shown.primary
	return primary and primary.action
end

local function secondaryAction(): InteractionLogic.Action?
	return shown and shown.secondary.action
end

-- A button's words go on it, or on the HudText element inside it
local function setButton(button: GuiObject, text: string)
	Tagged.setText(button, text)
	for _, label in Tagged.within(button, textTag) do
		Tagged.setText(label, text)
	end
end

local function drawStyled(box: GuiObject, onAction: (InteractionLogic.Action) -> ())
	box.Visible = shown ~= nil
	listen(box, boxAction, onAction)
	local content = shown
	if not content then
		return
	end
	for _, label in Tagged.within(box, Tags.title) do
		Tagged.setText(label, content.title)
	end
	for _, label in Tagged.within(box, Tags.body) do
		Tagged.setText(label, content.body)
	end
	for _, button in Tagged.within(box, Tags.primary) do
		listen(button, primaryAction, onAction)
		button.Visible = content.primary ~= nil
		if content.primary then
			setButton(button, content.primary.label)
		end
	end
	for _, button in Tagged.within(box, Tags.secondary) do
		listen(button, secondaryAction, onAction)
		setButton(button, content.secondary.label)
	end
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

	-- Every frame, so that a Studio box that is copied in again on a respawn is hidden and listened to
	RunService.RenderStepped:Connect(function()
		local styled = Tagged.onScreen(Tags.box)
		screen.Enabled = shown ~= nil and #styled == 0
		for _, found in styled do
			drawStyled(found, onAction)
		end
	end)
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
end

function DialogueView.hide()
	shown = nil
end

return DialogueView
