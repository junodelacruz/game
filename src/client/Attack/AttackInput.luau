--!strict
-- Left click attacks in combat: swings the way the character faces (see Movement/CombatFacing) and asks the server.
-- The server decides what is hit; see docs/systems/attack.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local Typing = require(script.Parent.Parent.UI.Typing)
local AttackAnimation = require(script.Parent.AttackAnimation)
local AttackLogic = require(script.Parent.AttackLogic)

local AttackInput = {}

local STEP = "AttackSwing"

local player = Players.LocalPlayer
local readyAt = 0
local endSwing: (() -> ())? = nil

-- How much of a step fits before a wall or a dummy
local function clearDistance(character: Model, root: BasePart, direction: Vector3, distance: number): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local reach = distance + Config.stepClearance
	local hit = workspace:Blockcast(root.CFrame, root.Size, direction * reach, params)
	return if hit then math.clamp(hit.Distance - Config.stepClearance, 0, distance) else distance
end

local function isMoving(humanoid: Humanoid, root: BasePart): boolean
	local velocity = root.AssemblyLinearVelocity
	return humanoid.MoveDirection.Magnitude > 0
		or Vector3.new(velocity.X, 0, velocity.Z).Magnitude > Config.movingSpeed
		or humanoid.FloorMaterial == Enum.Material.Air
end

-- Plays one swing: the clip and the step
local function swing(character: Model, humanoid: Humanoid, root: BasePart)
	-- The last swing can still be waiting for its final frame
	if endSwing then
		endSwing()
	end

	local elapsed = 0
	local clip = AttackLogic.clip(nil, isMoving(humanoid, root))
	AttackAnimation.play(character, clip, Config.fadeInTime, 0)

	local function finish()
		endSwing = nil
		RunService:UnbindFromRenderStep(STEP)
		AttackAnimation.stop()
	end
	endSwing = finish

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value, function(deltaTime)
		local before = elapsed
		elapsed += deltaTime
		-- Sheathing or dying cancels the attack
		local cancelled = humanoid.Health <= 0 or character:GetAttribute(SwordConfig.drawnAttribute) ~= true
		if cancelled or elapsed >= Config.duration or not root:IsDescendantOf(workspace) then
			finish()
			return
		end

		local wanted = AttackLogic.clip(clip, humanoid.MoveDirection.Magnitude > 0)
		if wanted ~= clip then
			clip = wanted
			AttackAnimation.play(character, clip, Config.switchFadeTime, elapsed)
		end
		if elapsed >= Config.duration - Config.fadeOutTime then
			AttackAnimation.stop()
		end

		if clip ~= "stand" then
			return
		end
		local distance = AttackLogic.stepDistance(Config.step, elapsed) - AttackLogic.stepDistance(Config.step, before)
		local look = root.CFrame.LookVector
		local x, z = AimMath.horizontal(look.X, look.Z)
		if distance > 0 and x and z then
			local forward = Vector3.new(x, 0, z)
			root.CFrame += forward * clearDistance(character, root, forward, distance)
		end
	end)
end

local function attack(remote: RemoteEvent)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return
	end

	local now = os.clock()
	local allowed = AttackLogic.canAttack({
		mouseLocked = CombatCamera.isMouseLocked(),
		inHand = character:GetAttribute(SwordConfig.inHandAttribute),
		drawn = character:GetAttribute(SwordConfig.drawnAttribute),
		alive = humanoid.Health > 0,
		typing = Typing.isTyping(),
		now = now,
		readyAt = readyAt,
	})
	if not allowed then
		return
	end
	readyAt = now + Config.duration

	swing(character, humanoid, root)
	remote:FireServer()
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

	action.Pressed:Connect(function()
		attack(remote)
	end)
end

return AttackInput
