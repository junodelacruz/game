--!strict
-- A health bar over everything attacks can damage, and a floating number when it takes damage. Built in code;
-- it only reads the attributes the server sets. TargetWatch says when targets come and go.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.Damageable)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.Enemy)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)
local TargetHealthLogic = require(script.Parent.TargetHealthLogic)
local TargetWatch = require(script.Parent.TargetWatch)

local TargetHealthView = {}

local DISPLAY = Config.display

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function billboard(root: BasePart, size: UDim2, height: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Adornee = root
	gui.Size = size
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = DISPLAY.maxDistance
	gui.AlwaysOnTop = true
	gui.ResetOnSpawn = false
	gui.Parent = playerGui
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

-- A thin bar under an enemy's health that fills with its stagger meter, while it is not empty
local function addStaggerBar(model: Instance, root: BasePart): () -> ()
	local size = UDim2.fromOffset(DISPLAY.barSize.width, DISPLAY.staggerBarHeight)
	local gui = billboard(root, size, DISPLAY.height - DISPLAY.staggerBarDrop)
	local bar = frame(frame(gui, DISPLAY.backColor), DISPLAY.staggerColor)

	local function draw()
		local share = model:GetAttribute(EnemyConfig.staggerMeterAttribute)
		gui.Enabled = type(share) == "number" and share > 0
		if type(share) == "number" then
			bar.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
		end
	end
	draw()
	local changed = model:GetAttributeChangedSignal(EnemyConfig.staggerMeterAttribute):Connect(draw)

	return function()
		changed:Disconnect()
		gui:Destroy()
	end
end

local function addBar(model: Instance, root: BasePart): TargetWatch.Watcher
	local size = UDim2.fromOffset(DISPLAY.barSize.width, DISPLAY.barSize.height)
	local gui = billboard(root, size, DISPLAY.height)
	local bar = frame(frame(gui, DISPLAY.backColor), DISPLAY.fillColor)

	local function draw()
		local health = model:GetAttribute(Config.healthAttribute)
		local max = model:GetAttribute(Config.maxHealthAttribute)
		bar.Size = UDim2.fromScale(TargetHealthLogic.fill(health, max), 1)
	end
	draw()
	local removeStaggerBar = addStaggerBar(model, root)

	return {
		healthChanged = function(damage)
			if damage > 0 then
				showNumber(root, damage)
			end
			draw()
		end,
		gone = function()
			gui:Destroy()
			removeStaggerBar()
		end,
	}
end

function TargetHealthView.start()
	TargetWatch.observe(addBar)
end

return TargetHealthView
