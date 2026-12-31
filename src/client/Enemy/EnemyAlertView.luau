--!strict
-- The detection meter and alert sign over each enemy. Built in code; it only reads the attributes the server sets.
-- See docs/systems/enemy.md.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local DISPLAY = require(ReplicatedStorage.Shared.Config.EnemyAlert)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)
local EnemyAlertLogic = require(script.Parent.EnemyAlertLogic)

local EnemyAlertView = {}

local COLORS: { [EnemyAlertLogic.Kind]: Color3 } = {
	suspicious = DISPLAY.suspiciousColor,
	investigating = DISPLAY.investigatingColor,
	alerted = DISPLAY.alertedColor,
}

type Meter = { gui: BillboardGui, bar: Frame, fill: Frame, sign: TextLabel, alertedAt: number? }

local meters: { [Instance]: Meter } = {}

local function element<T>(instance: T & GuiObject, parent: Instance): T
	instance:SetAttribute(ScreenUI.CLICK_THROUGH, true)
	instance.Parent = parent
	return instance
end

local function create(playerGui: Instance): Meter
	local gui = Instance.new("BillboardGui")
	gui.Name = "EnemyAlert"
	gui.Size = UDim2.fromOffset(DISPLAY.size.width, DISPLAY.size.height + DISPLAY.signSize)
	gui.StudsOffsetWorldSpace = Vector3.new(0, DISPLAY.height, 0)
	gui.MaxDistance = DISPLAY.maxDistance
	gui.AlwaysOnTop = true
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = playerGui

	local sign = element(Instance.new("TextLabel"), gui)
	sign.Size = UDim2.new(1, 0, 0, DISPLAY.signSize)
	sign.BackgroundTransparency = 1
	sign.Font = Enum.Font.GothamBlack
	sign.TextSize = DISPLAY.signSize
	sign.TextStrokeTransparency = 0

	local bar = element(Instance.new("Frame"), gui)
	bar.Position = UDim2.fromOffset(0, DISPLAY.signSize)
	bar.Size = UDim2.new(1, 0, 0, DISPLAY.size.height)
	bar.BackgroundColor3 = DISPLAY.backColor
	bar.BorderSizePixel = 0

	local fill = element(Instance.new("Frame"), bar)
	fill.BorderSizePixel = 0

	return { gui = gui, bar = bar, fill = fill, sign = sign }
end

local function draw(model: Instance, meter: Meter, now: number)
	local awareness = model:GetAttribute(Config.awarenessAttribute)
	if awareness ~= "alerted" then
		meter.alertedAt = nil
	elseif not meter.alertedAt then
		meter.alertedAt = now
	end
	-- With streaming, the root part can arrive after the model and leave before it
	local root = model:FindFirstChild("HumanoidRootPart")
	local look = EnemyAlertLogic.look(
		awareness,
		model:GetAttribute(Config.detectionAttribute),
		now - (meter.alertedAt or now),
		DISPLAY.alertSignTime
	)
	if not look or not root or not root:IsA("BasePart") then
		meter.gui.Enabled = false
		return
	end
	local color = COLORS[look.kind]
	meter.gui.Adornee = root
	meter.gui.Enabled = true
	meter.sign.Text = look.sign
	meter.sign.TextColor3 = color
	meter.fill.BackgroundColor3 = color
	meter.fill.Size = UDim2.fromScale(look.fill, 1)
end

local function remove(model: Instance)
	local meter = meters[model]
	if meter then
		meters[model] = nil
		meter.gui:Destroy()
	end
end

function EnemyAlertView.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function add(model: Instance)
		if not meters[model] then
			meters[model] = create(playerGui)
		end
	end
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(remove)
	for _, model in CollectionService:GetTagged(Config.tag) do
		add(model)
	end
	-- One connection for all of them: the alert sign has to go after a while, with no attribute changing
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for model, meter in meters do
			draw(model, meter, now)
		end
	end)
end

return EnemyAlertView
