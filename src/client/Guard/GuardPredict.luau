--!strict
-- Shows the local character's block or parry the moment the blade arrives on this screen, from the swing's times on the
-- enemy and this client's record of its guard. The server's answer comes a wait and two trips later, too late to feel
-- like the blade; it still decides the damage. See docs/systems/guard.md.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Guard)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.Enemy)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local AttackKinds = require(ReplicatedStorage.Shared.Enemy.AttackKinds)
local EnemyRegistry = require(ReplicatedStorage.Shared.Enemy.EnemyRegistry)
local GuardRules = require(ReplicatedStorage.Shared.Guard.GuardRules)
local GuardVfx = require(script.Parent.Parent.Vfx.GuardVfx)
local GuardInput = require(script.Parent.GuardInput)

local GuardPredict = {}

-- Per enemy, the start of the latest swing that is dealt with
local done: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function check(model: Instance, character: Model, root: BasePart, now: number)
	local startedAt = model:GetAttribute(EnemyConfig.swingStartedAtAttribute)
	local windUp = model:GetAttribute(EnemyConfig.swingWindUpAttribute)
	local hold = model:GetAttribute(EnemyConfig.swingHoldAttribute)
	if
		type(startedAt) ~= "number"
		or type(windUp) ~= "number"
		or type(hold) ~= "number"
		or done[model] == startedAt
	then
		return
	end
	local hitAt = startedAt + windUp + hold
	if now < hitAt then
		return
	elseif now > hitAt + Config.parryLate then
		done[model] = startedAt
		return
	end

	local id = model:GetAttribute(EnemyConfig.typeAttribute)
	local index = model:GetAttribute(EnemyConfig.swingAttackAttribute)
	local definition = if type(id) == "string" then EnemyRegistry.get(id) else nil
	local attack = if definition and type(index) == "number" then definition.attacks[index] else nil
	local enemyRoot = (model :: Model).PrimaryPart
	if not attack or not enemyRoot then
		return
	elseif not AttackKinds.canGuard(attack.kind) then
		done[model] = startedAt -- it goes through the guard, so there is nothing to show
		return
	end
	local look, facing = enemyRoot.CFrame.LookVector, root.CFrame.LookVector
	local lookX, lookZ = AimMath.horizontal(look.X, look.Z)
	local defenderX, defenderZ = AimMath.horizontal(facing.X, facing.Z)
	local offset = enemyRoot.Position - root.Position
	local meets = GuardRules.bladeMeets({
		lookX = lookX or 0,
		lookZ = lookZ or -1,
		range = attack.hit.range,
		halfAngle = attack.hit.halfAngle,
		toX = offset.X,
		toZ = offset.Z,
		defenderX = defenderX or 0,
		defenderZ = defenderZ or -1,
	}, Config.halfAngle, Config.predictMargin)
	local outcome = if meets
		then GuardRules.judge(GuardInput.getRecord(), hitAt, Config.parryWindow, Config.parryLate)
		else nil
	-- With no answer yet, a press in the next few frames may still give one
	if outcome then
		done[model] = startedAt
		GuardVfx.predict(character, enemyRoot, outcome)
	end
end

function GuardPredict.start()
	RunService.PreRender:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not root or not root:IsA("BasePart") then
			return
		end
		local now = Workspace:GetServerTimeNow()
		for _, model in CollectionService:GetTagged(EnemyConfig.tag) do
			check(model, character, root, now)
		end
	end)
end

return GuardPredict
