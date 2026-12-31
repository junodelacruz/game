--!strict
-- Left click attacks in combat: swings the way the character faces (see Movement/CombatFacing) and asks the server
-- for that step of the combo. The server decides what is hit; see docs/systems/attack.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local ActionState = require(ReplicatedStorage.Shared.Combat.ActionState)
local ComboRules = require(ReplicatedStorage.Shared.Attack.ComboRules)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local CombatMovement = require(script.Parent.Parent.Movement.CombatMovement)
local Typing = require(script.Parent.Parent.UI.Typing)
local AttackAnimation = require(script.Parent.AttackAnimation)
local AttackLogic = require(script.Parent.AttackLogic)

local AttackInput = {}

local STEP = "AttackSwing"

local player = Players.LocalPlayer
local last: AttackLogic.Last? = nil -- the latest attack of the combo
local endSwing: ((fadeTime: number?) -> ())? = nil
local recovered = false -- moving cut the last swing short

-- How much of a step fits before a wall or a dummy
local function clearDistance(character: Model, root: BasePart, direction: Vector3, distance: number): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local reach = distance + Config.stepClearance
	local hit = workspace:Blockcast(root.CFrame, root.Size, direction * reach, params)
	return if hit then math.clamp(hit.Distance - Config.stepClearance, 0, distance) else distance
end

local function nextStep(latest: AttackLogic.Last?, now: number): number?
	return ComboRules.next(latest, now, Config.combo)
end

local function canAttack(character: Model, humanoid: Humanoid): boolean
	return AttackLogic.canAttack({
		mouseLocked = CombatCamera.isMouseLocked(),
		inHand = character:GetAttribute(SwordConfig.inHandAttribute),
		drawn = character:GetAttribute(SwordConfig.drawnAttribute),
		alive = humanoid.Health > 0,
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		typing = Typing.isTyping(),
	})
end

-- Starts the next attack of the combo, if the character may
local function attack(remote: RemoteEvent): ActionState.Verdict
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return "drop"
	end

	local now = os.clock()
	local previous = last
	local verdict, step =
		AttackLogic.decide(canAttack(character, humanoid), previous, now, nextStep, #Config.combo.hits)
	if not step then
		return verdict
	end
	last = { step = step, startedAt = now }
	-- The last swing is still playing when attacks chain
	if endSwing then
		endSwing()
	end

	local hit = Config.combo.hits[step]
	local moved = 0
	CombatActions.startAttack(hit, now)
	local fadeInTime = AttackLogic.fadeInTime(
		step,
		-- A character that has moved off is out of the last pose, however soon the click comes
		if recovered then math.huge elseif previous then now - previous.startedAt else 0,
		if previous then Config.combo.hits[previous.step] else nil,
		Config.fadeInTime,
		Config.lateFadeInTime
	)
	AttackAnimation.play(character, step, fadeInTime)
	recovered = false

	local function finish(fadeTime: number?)
		endSwing = nil
		RunService:UnbindFromRenderStep(STEP)
		CombatActions.finish(now)
		AttackAnimation.stop(fadeTime)
	end
	endSwing = finish

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value, function()
		-- Sheathing or dying cancels the attack
		local cancelled = humanoid.Health <= 0
			or character:GetAttribute(SwordConfig.drawnAttribute) ~= true
			or not root:IsDescendantOf(workspace)
		if cancelled then
			CombatActions.forget()
			finish()
			return
		end

		local elapsed = os.clock() - now
		local distance = AttackLogic.stepDistance(hit.step, elapsed) - moved
		moved += distance
		local look = root.CFrame.LookVector
		local x, z = AimMath.horizontal(look.X, look.Z)
		if distance > 0 and x and z then
			local forward = Vector3.new(x, 0, z)
			root.CFrame += forward * clearDistance(character, root, forward, distance)
		end

		if elapsed >= hit.duration then
			finish()
		-- Not while a click is waiting, because the swing is what it chains from
		elseif CombatMovement.isMoving() and CombatActions.allows("move") and not CombatActions.isWaiting("attack") then
			recovered = true
			finish(Config.recoverFadeTime)
		end
	end)

	remote:FireServer(step)
	return "start"
end

-- Stops the swing under way for a roll. The combo carries on; see ComboRules.afterRoll.
function AttackInput.roll(duration: number)
	if endSwing then
		endSwing()
	end
	last = ComboRules.afterRoll(last, os.clock(), Config.combo, duration)
	-- The character has rolled out of the last pose
	recovered = true
end

-- Stops the swing's return to the idle for a guard. The combo carries on.
function AttackInput.interrupt()
	if endSwing then
		endSwing()
		recovered = true
	end
end

-- Waits for the server's remote, so start it last
function AttackInput.start()
	AttackAnimation.start()
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local remote = folder:WaitForChild(Config.remotes.attack) :: RemoteEvent

	local context = Instance.new("InputContext")
	context.Name = "AttackInput"
	local action = Instance.new("InputAction")
	action.Name = "Attack"
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = Enum.KeyCode.MouseLeftButton
	binding.Parent = action
	context.Parent = ReplicatedStorage

	CombatActions.register("attack", function()
		return attack(remote)
	end)
	action.Pressed:Connect(function()
		CombatActions.press("attack")
	end)
end

return AttackInput
