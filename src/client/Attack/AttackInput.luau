--!strict
-- Left click attacks in combat: swings the way the character faces (see Movement/CombatFacing) and asks the server
-- for that step of the combo. The server decides what is hit; see docs/systems/attack.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local ComboRules = require(ReplicatedStorage.Shared.Attack.ComboRules)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local CombatMovement = require(script.Parent.Parent.Movement.CombatMovement)
local Typing = require(script.Parent.Parent.UI.Typing)
local AttackAnimation = require(script.Parent.AttackAnimation)
local AttackLogic = require(script.Parent.AttackLogic)

local AttackInput = {}

local STEP = "AttackSwing"

local player = Players.LocalPlayer
local combo: AttackLogic.State = { buffered = false }
local endSwing: ((fadeTime: number?) -> ())? = nil
local recovered = false -- moving cut the last swing short
local blocked = false -- by a roll
local queued = false -- a click made while blocked
local attackRemote: RemoteEvent? = nil

-- How much of a step fits before a wall or a dummy
local function clearDistance(character: Model, root: BasePart, direction: Vector3, distance: number): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local reach = distance + Config.stepClearance
	local hit = workspace:Blockcast(root.CFrame, root.Size, direction * reach, params)
	return if hit then math.clamp(hit.Distance - Config.stepClearance, 0, distance) else distance
end

local function nextStep(last: AttackLogic.Last?, now: number): number?
	return ComboRules.next(last, now, Config.combo)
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

-- Starts an attack if a click, this one or a waiting one, may have one now
local function attack(remote: RemoteEvent, clicked: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return
	end

	local now = os.clock()
	local last = combo.last
	local state, step =
		AttackLogic.advance(combo, clicked, canAttack(character, humanoid), now, nextStep, #Config.combo.hits)
	combo = state
	if not step then
		return
	end
	-- The last swing is still playing when attacks chain
	if endSwing then
		endSwing()
	end

	local hit = Config.combo.hits[step]
	local moved = 0
	CombatMovement.setLocked(true)
	local fadeInTime = AttackLogic.fadeInTime(
		step,
		-- A character that has moved off is out of the last pose, however soon the click comes
		if recovered then math.huge elseif last then now - last.startedAt else 0,
		if last then Config.combo.hits[last.step] else nil,
		Config.fadeInTime,
		Config.lateFadeInTime
	)
	AttackAnimation.play(character, step, fadeInTime)
	recovered = false

	local function finish(fadeTime: number?)
		endSwing = nil
		RunService:UnbindFromRenderStep(STEP)
		CombatMovement.setLocked(false)
		AttackAnimation.stop(fadeTime)
	end
	endSwing = finish

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value, function()
		-- Sheathing or dying cancels the attack
		local cancelled = humanoid.Health <= 0
			or character:GetAttribute(SwordConfig.drawnAttribute) ~= true
			or not root:IsDescendantOf(workspace)
		if cancelled then
			combo = { last = combo.last, buffered = false }
			finish()
			return
		end

		-- A waiting click goes first: the finisher's can only start on the frame its swing ends
		if combo.buffered then
			attack(remote, false)
			if endSwing ~= finish then
				return
			end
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
		elseif AttackLogic.canRecover(elapsed, hit :: any, CombatMovement.isMoving(), combo.buffered) then
			recovered = true
			finish(Config.recoverFadeTime)
		end
	end)

	remote:FireServer(step)
end

-- Stops the swing under way, and the combo starts again
function AttackInput.cancel()
	if endSwing then
		endSwing()
	end
	combo = { buffered = false }
	recovered = false
end

-- No attack starts while blocked. One click is kept and attacks when that ends.
function AttackInput.setBlocked(value: boolean)
	blocked = value
	if not value and queued and attackRemote then
		queued = false
		attack(attackRemote, true)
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

	attackRemote = remote
	action.Pressed:Connect(function()
		if blocked then
			queued = true
		else
			attack(remote, true)
		end
	end)
end

return AttackInput
