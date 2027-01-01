--!strict
-- The cue over an enemy that can be finished, and the key that asks the server for it. FinisherView shows what the
-- server then starts.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Finisher)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.Enemy)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local FinisherRules = require(ReplicatedStorage.Shared.Finisher.FinisherRules)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local Typing = require(script.Parent.Parent.UI.Typing)

local FinisherInput = {}

local player = Players.LocalPlayer
local target: Model? = nil -- the enemy the cue is on

local function color(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

local function canFinish(character: Model): BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if
		not humanoid
		or humanoid.Health <= 0
		or not root
		or not root:IsA("BasePart")
		or not CombatModeClient.isInCombat()
		or character:GetAttribute(SwordConfig.inHandAttribute) ~= true
		or Typing.isTyping()
		or CombatActions.isRolling()
		or CombatActions.isStaggered()
	then
		return nil
	end
	return root
end

-- The nearest open enemy in reach
local function find(): Model?
	local character = player.Character
	local root = character and canFinish(character)
	if not root then
		return nil
	end
	local now = Workspace:GetServerTimeNow()
	local best: Model? = nil
	local nearest = math.huge
	for _, model in CollectionService:GetTagged(EnemyConfig.tag) do
		local untilTime = model:GetAttribute(Config.openAttribute)
		local enemyRoot = model:FindFirstChild("HumanoidRootPart")
		if type(untilTime) ~= "number" or now >= untilTime or not enemyRoot or not enemyRoot:IsA("BasePart") then
			continue
		end
		local offset = enemyRoot.Position - root.Position
		if
			offset.Magnitude < nearest
			and FinisherRules.inReach(offset.X, offset.Y, offset.Z, Config.range, Config.maxHeight)
		then
			best, nearest = model :: Model, offset.Magnitude
		end
	end
	return best
end

-- An inked tag: the key in a red square with the word beside it
local function newCue(): BillboardGui
	local cue = Config.cue
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "FinisherCue"
	billboard.ResetOnSpawn = false
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.fromOffset(cue.size * 4, cue.size)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, cue.height, 0)
	billboard.Enabled = false

	local function label(text: string, x: number, width: number, back: { number }, front: { number })
		local part = Instance.new("TextLabel")
		part.Position = UDim2.fromOffset(x, 0)
		part.Size = UDim2.fromOffset(width, cue.size)
		part.BackgroundColor3 = color(back)
		part.TextColor3 = color(front)
		part.Font = Enum.Font.GothamBlack
		part.TextSize = cue.size * 0.6
		part.Text = text
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = color(cue.ink)
		stroke.Thickness = 3
		stroke.Parent = part
		part.Parent = billboard
	end
	label(Config.key, 0, cue.size, cue.accent, cue.paper)
	label(cue.label, cue.size + 6, cue.size * 3 - 10, cue.paper, cue.ink)
	billboard.Parent = player:WaitForChild("PlayerGui")
	return billboard
end

-- Waits for the server's remote, so start it last
function FinisherInput.start()
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local remote = folder:WaitForChild(Config.remotes.finisher) :: RemoteEvent
	local cue = newCue()

	local context = Instance.new("InputContext")
	context.Name = "FinisherInput"
	local action = Instance.new("InputAction")
	action.Name = "Finisher"
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = (Enum.KeyCode :: any)[Config.key]
	binding.Parent = action
	context.Parent = ReplicatedStorage

	action.Pressed:Connect(function()
		local model = find()
		if model then
			remote:FireServer(model)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local model = find()
		if model ~= target then
			target = model
			cue.Adornee = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
			cue.Enabled = model ~= nil
		end
	end)
end

return FinisherInput
