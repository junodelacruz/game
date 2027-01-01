--!strict
-- Takes finisher requests. The client only names the enemy; whether it is allowed, and when the enemy is defeated, is
-- decided here. See docs/systems/finisher.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Finisher)
local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local FinisherRules = require(ReplicatedStorage.Shared.Finisher.FinisherRules)
local AttackService = require(script.Parent.Parent.Attack.AttackService)
local LineOfSight = require(script.Parent.Parent.Combat.LineOfSight)
local DodgeService = require(script.Parent.Parent.Dodge.DodgeService)
local EnemyService = require(script.Parent.Parent.Enemy.EnemyService)
local Stagger = require(script.Parent.Parent.Guard.Stagger)
local SwordService = require(script.Parent.Parent.Sword.SwordService)
local Finishing = require(script.Parent.Finishing)

local FinisherService = {}

-- The root part of a living character, or nil
local function findRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

local function onRequest(player: Player, model: unknown)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local now = os.clock()
	local root = findRoot(player)
	if
		not root
		or player:GetAttribute(CombatModeConfig.combatAttribute) ~= true
		or not SwordService.isReady(player)
		or DodgeService.isRolling(player)
		or Stagger.isStaggered(player)
		or Stagger.isRecovering(player)
		or Finishing.isActive(player, now)
	then
		return
	end
	local position = EnemyService.finishablePosition(model, now)
	if not position then
		return
	end
	local offset = position - root.Position
	local reach = Config.range + Config.rangeSlack
	if
		not FinisherRules.inReach(offset.X, offset.Y, offset.Z, reach, Config.maxHeight)
		or not LineOfSight.isClear(root.Position, position)
	then
		return
	end

	Finishing.set(player, now, Config.duration)
	AttackService.stagger(player) -- a swing under way does not land
	EnemyService.beginFinisher(model, player, root.Position)

	local character = player.Character
	task.delay(Config.defeatTime, function()
		-- An attacker who left or died did not finish it, and it recovers by itself
		if player.Parent and player.Character == character and findRoot(player) then
			EnemyService.completeFinisher(model)
		end
	end)
end

function FinisherService.start()
	local folder = Instance.new("Folder")
	folder.Name = Config.remotes.folder
	local remote = Instance.new("RemoteEvent")
	remote.Name = Config.remotes.finisher
	remote.Parent = folder
	remote.OnServerEvent:Connect(onRequest)
	folder.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(Finishing.clear)
end

return FinisherService
