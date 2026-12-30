--!strict
-- A health bar over every training dummy, and a floating number when it takes damage. Built in code;
-- it only reads the attributes the server sets.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.TrainingDummy)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local DummyHealthView = {}

local DISPLAY = Config.display

type View = { gui: BillboardGui, connection: RBXScriptConnection? }

local views: { [Instance]: View } = {}

local function billboard(root: BasePart, size: UDim2, height: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Adornee = root
	gui.Size = size
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = DISPLAY.maxDistance
	gui.AlwaysOnTop = true
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

local function frame(parent: Instance, color: Color3): Frame
	local new = Instance.new("Frame")
	new.Size = UDim2.fromScale(1, 1)
	new.BackgroundColor3 = color
	new.BorderSizePixel = 0
	new:SetAttribute(ScreenUI.CLICK_THROUGH, true)
	new.Parent = parent
	return new
end

local function showNumber(root: BasePart, amount: number)
	local size = DISPLAY.numberSize
	local gui = billboard(root, UDim2.fromOffset(size * 3, size), DISPLAY.height + 0.5)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = tostring(amount)
	label.TextColor3 = DISPLAY.numberColor
	label.TextSize = size
	label.TextStrokeTransparency = 0
	label:SetAttribute(ScreenUI.CLICK_THROUGH, true)
	label.Parent = gui

	local info = TweenInfo.new(DISPLAY.numberTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local rise = Vector3.new(0, DISPLAY.numberRise, 0)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + rise }):Play()
	task.delay(DISPLAY.numberTime, function()
		gui:Destroy()
	end)
end

local function remove(model: Instance)
	local view = views[model]
	if view then
		views[model] = nil
		view.gui:Destroy()
		if view.connection then
			view.connection:Disconnect()
		end
	end
end

local function add(model: Instance)
	-- With streaming, the model can arrive before its parts
	local root = model:WaitForChild("HumanoidRootPart", math.huge) :: BasePart
	if views[model] or not CollectionService:HasTag(model, Config.tag) then
		return
	end

	local size = UDim2.fromOffset(DISPLAY.barSize.width, DISPLAY.barSize.height)
	local gui = billboard(root, size, DISPLAY.height)
	local fill = frame(frame(gui, DISPLAY.backColor), DISPLAY.fillColor)

	local function read(): (number, number)
		local health = model:GetAttribute(Config.healthAttribute)
		local max = model:GetAttribute(Config.maxHealthAttribute)
		if type(health) ~= "number" or type(max) ~= "number" or max <= 0 then
			return 0, 1
		end
		return health, max
	end

	local last, max = read()
	fill.Size = UDim2.fromScale(last / max, 1)
	local connection = model:GetAttributeChangedSignal(Config.healthAttribute):Connect(function()
		local health, newMax = read()
		if health < last then
			showNumber(root, last - health)
		end
		last = health
		fill.Size = UDim2.fromScale(health / newMax, 1)
	end)
	views[model] = { gui = gui, connection = connection }
end

function DummyHealthView.start()
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(remove)
	for _, model in CollectionService:GetTagged(Config.tag) do
		task.spawn(add, model)
	end
end

return DummyHealthView
