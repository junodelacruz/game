--!strict
-- Holding F guards in combat: the character stands in its guard and the server is told when the key went down and
-- up. The server decides what is blocked and parried; see docs/systems/guard.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Guard)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local ActionState = require(ReplicatedStorage.Shared.Combat.ActionState)
local StunConfig = require(ReplicatedStorage.Shared.Config.Stun)
local GuardRules = require(ReplicatedStorage.Shared.Guard.GuardRules)
local GuardVfx = require(script.Parent.Parent.Vfx.GuardVfx)
local AttackInput = require(script.Parent.Parent.Attack.AttackInput)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local DodgeInput = require(script.Parent.Parent.Dodge.DodgeInput)
local NpcInteraction = require(script.Parent.Parent.Interaction.NpcInteraction)
local Typing = require(script.Parent.Parent.UI.Typing)
local GuardAnimation = require(script.Parent.GuardAnimation)
local GuardLogic = require(script.Parent.GuardLogic)

local GuardInput = {}

local STEP = "Guard"

local player = Players.LocalPlayer
local held = false
local fresh = false -- the next raise is from a new press, so it may parry
local raisedAt: number? = nil -- while the guard is up
local recoilUntil: number? = nil -- while the parried clip plays
-- The same record the server keeps, in the server's time, so this screen can tell what its guard did
local record = GuardRules.new()

-- Within the cooldown of the latest break, by the server's clock
local function isBroken(): boolean
	local brokenAt = player:GetAttribute(Config.stagger.brokenAtAttribute)
	return type(brokenAt) == "number" and Workspace:GetServerTimeNow() < brokenAt + Config.stagger.breakCooldown
end

local function canGuard(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return false
	end
	return GuardLogic.canGuard({
		inCombat = CombatModeClient.isInCombat(),
		alive = humanoid.Health > 0,
		drawn = character:GetAttribute(SwordConfig.drawnAttribute),
		inHand = character:GetAttribute(SwordConfig.inHandAttribute),
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		seated = humanoid.Sit,
		typing = Typing.isTyping(),
		talking = NpcInteraction.isTalking(),
		broken = isBroken(),
	})
end

local function raise(remote: RemoteEvent): ActionState.Verdict
	local character = player.Character
	if not character or not canGuard() then
		return "drop"
	end
	local now = os.clock()
	raisedAt = now
	local stamp = Workspace:GetServerTimeNow()
	record = GuardRules.raise(record, stamp, fresh, Config.rearmTime)
	remote:FireServer(true, stamp, fresh)
	fresh = false
	AttackInput.interrupt()
	CombatActions.startGuard(now)
	GuardAnimation.raise(character)
	return "start"
end

local function lower(remote: RemoteEvent)
	local startedAt = raisedAt
	if not startedAt then
		return
	end
	raisedAt = nil
	local stamp = Workspace:GetServerTimeNow()
	-- A swing or a roll cuts the guard at once, as the server does
	record = GuardRules.lower(record, stamp, if CombatActions.isGuarding() then Config.minHold else 0)
	remote:FireServer(false, stamp)
	GuardAnimation.lower()
	CombatActions.finish(startedAt)
end

local function keepsReaction(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local moving = humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0
	return GuardLogic.keepsReaction(CombatActions.isGuarding(), CombatActions.isBusy(), moving)
end

-- The recoil clip keys the whole body, so it gives way to whatever the player does next
local function stopRecoil()
	if not recoilUntil or os.clock() >= recoilUntil then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local moving = humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0
	if moving or CombatActions.isGuarding() or CombatActions.isRolling() then
		GuardAnimation.stopParried()
		recoilUntil = nil
	end
end

local function step(remote: RemoteEvent)
	stopRecoil()
	local startedAt = raisedAt
	if startedAt then
		-- An attack or a roll has taken over, or the key is up
		local elapsed = os.clock() - startedAt
		if not CombatActions.isGuarding() or GuardLogic.shouldLower(held, elapsed, Config.minHold, canGuard()) then
			lower(remote)
		end
	elseif
		held
		and canGuard()
		and CombatActions.allows("guard")
		-- A key held from before does not give up a charge; only a new press does
		and not CombatActions.isCharging()
		and not CombatActions.isWaiting("guard")
		and not CombatActions.isWaiting("attack")
		and not CombatActions.isWaiting("dodge")
	then
		-- A key still held after a swing or a roll raises the guard again, without a parry
		fresh = false
		CombatActions.press("guard")
	end
	if not keepsReaction() then
		GuardAnimation.stopReaction()
	end
end

function GuardInput.getRecord(): GuardRules.State
	return record
end

-- Helpless for duration from the server time in the player's attribute, whenever it is set
local function staggerOn(attribute: string, duration: number, playClip: (elapsed: number) -> ())
	player:GetAttributeChangedSignal(attribute):Connect(function()
		local at = player:GetAttribute(attribute)
		if type(at) ~= "number" then
			return
		end
		local left = at + duration - Workspace:GetServerTimeNow()
		if left > 0 then
			-- First stop what is under way, or it would carry on and take the stagger's place
			CombatActions.forget()
			DodgeInput.stop()
			AttackInput.stagger()
			CombatActions.startStagger(left)
			playClip(math.max(0, duration - left))
		end
	end)
end

-- An enemy parried this character's blow: the swing is lost and no attack starts for a moment. Not a stun, so moving,
-- rolling and guarding stay open.
local function recoverOnParry()
	local attribute, duration = Config.enemyParry.attribute, Config.enemyParry.recovery
	player:GetAttributeChangedSignal(attribute):Connect(function()
		local at = player:GetAttribute(attribute)
		if type(at) ~= "number" or CombatActions.isStaggered() then
			return
		end
		local left = at + duration - Workspace:GetServerTimeNow()
		if left > 0 then
			CombatActions.forget()
			AttackInput.stagger()
			CombatActions.lockAttack(left)
			GuardAnimation.playParried(math.max(0, duration - left), duration)
			recoilUntil = os.clock() + left
		end
	end)
end

-- Waits for the server's remote, so start it last
function GuardInput.start()
	GuardAnimation.start()
	-- A block or parry of this character's, as this screen shows it
	GuardVfx.onDefended(function(outcome)
		if (outcome == "block" or outcome == "parry") and keepsReaction() then
			GuardAnimation.react(outcome)
		end
	end)
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local remote = folder:WaitForChild(Config.remotes.guard) :: RemoteEvent

	local context = Instance.new("InputContext")
	context.Name = "GuardInput"
	local action = Instance.new("InputAction")
	action.Name = "Guard"
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = (Enum.KeyCode :: any)[Config.key]
	binding.Parent = action
	context.Parent = ReplicatedStorage

	CombatActions.register("guard", function()
		return raise(remote)
	end)
	action.Pressed:Connect(function()
		held, fresh = true, true
		CombatActions.press("guard")
	end)
	action.Released:Connect(function()
		held = false
	end)
	player.CharacterAdded:Connect(function()
		lower(remote)
		record = GuardRules.new()
	end)
	staggerOn(Config.stagger.brokenAtAttribute, Config.stagger.stunTime, GuardAnimation.playBroken)
	recoverOnParry()
	staggerOn(StunConfig.attribute, StunConfig.heavyHit, function(elapsed)
		GuardAnimation.playStunned(elapsed, StunConfig.heavyHit)
	end)
	-- After CombatActions, so a swing or a roll that has just started is seen the same frame
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value - 1, function()
		step(remote)
	end)
end

return GuardInput
