--!strict
-- WASD movement relative to the combat camera. PlayModeController turns it on and off.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Movement)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local CombatFacing = require(script.Parent.CombatFacing)
local CombatMoveLogic = require(script.Parent.CombatMoveLogic)
local MomentumLogic = require(script.Parent.MomentumLogic)

local CombatMovement = {}

local enabled = false
local moveAction: InputAction? = nil
local rollDirection: Vector3? = nil -- a roll moves the character this way, whatever is pressed
local momentum: MomentumLogic.State = MomentumLogic.still
local transition: MomentumLogic.Event? = nil -- the latest, until RunTransition takes it

local function getHumanoid(): Humanoid?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- The way the keys point, shorter where the character is slower, and whether the run start and stop clips fit it
local function getWanted(): (number, number, boolean)
	local input = if moveAction then moveAction:GetState() :: Vector2 else Vector2.zero
	local x, z = CombatMoveLogic.direction(input.X, input.Y, CombatCamera.getYaw())
	if not CombatFacing.isFacing() then
		return x, z, true -- the character turns to run the way it goes
	end
	local speeds = Config.combatSpeed
	local scale = CombatMoveLogic.speedScale(input.X, input.Y, speeds.sideways, speeds.backward)
	return x * scale, z * scale, input.X == 0 and input.Y > 0
end

local function update(deltaTime: number)
	local humanoid = getHumanoid()
	if not enabled or not moveAction or not humanoid then
		return
	end
	if rollDirection then
		humanoid:Move(rollDirection)
		-- With a key held, it runs on out of the roll at full speed
		local x, z = getWanted()
		momentum, transition = MomentumLogic.held(x, z, 1), "cancel"
		return
	end
	-- A guard holds the character still at once, and so does an attack, though its own step still moves it
	if CombatActions.isAttacking() or CombatActions.isGuarding() or CombatActions.isStaggered() then
		local x, z = getWanted()
		momentum, transition = MomentumLogic.held(x, z, 0), "cancel"
		humanoid:Move(Vector3.zero)
		return
	end
	local x, z, forward = getWanted()
	local event
	momentum, event = MomentumLogic.step(momentum, x, z, forward, deltaTime, Config.combatMomentum, Config.transition)
	transition = event or transition
	-- A shorter vector moves slower than WalkSpeed
	humanoid:Move(Vector3.new(momentum.x, 0, momentum.z) * momentum.share)
end

function CombatMovement.setEnabled(value: boolean)
	if value == enabled then
		return
	end
	enabled = value
	local humanoid = getHumanoid()
	local root = humanoid and humanoid.RootPart
	momentum, transition = MomentumLogic.still, nil
	if value and humanoid and root then
		-- A fight that begins during a run does not start it over
		local velocity = root.AssemblyLinearVelocity
		momentum = MomentumLogic.carry(velocity.X, velocity.Z, humanoid.WalkSpeed)
	end
	if not value and humanoid then
		-- Otherwise the character keeps walking the last way it was told
		humanoid:Move(Vector3.zero)
	end
end

-- Whether WASD moves the character now
function CombatMovement.isEnabled(): boolean
	return enabled
end

-- What the run start and stop clips should do, once, and the share of full speed reached
function CombatMovement.takeTransition(): (MomentumLogic.Event?, number)
	local event = transition
	transition = nil
	return event, momentum.share
end

-- Whether a movement key is held, also during an attack
function CombatMovement.isMoving(): boolean
	return moveAction ~= nil and (moveAction:GetState() :: Vector2).Magnitude > 0
end

-- Whether the keys say forwards: W, alone or with A or D
function CombatMovement.isForward(): boolean
	local input = if moveAction then moveAction:GetState() :: Vector2 else Vector2.zero
	return CombatMoveLogic.isForward(input.Y)
end

-- World x and z the movement keys point to, also during an attack; zero with none held
function CombatMovement.getDirection(): (number, number)
	local input = if moveAction then moveAction:GetState() :: Vector2 else Vector2.zero
	return CombatMoveLogic.direction(input.X, input.Y, CombatCamera.getYaw())
end

-- Nil gives movement back to the keys
function CombatMovement.setRoll(direction: Vector3?)
	rollDirection = direction
end

function CombatMovement.start()
	local context = Instance.new("InputContext")
	context.Name = "CombatMovement"
	local action = Instance.new("InputAction")
	action.Name = "Move"
	action.Type = Enum.InputActionType.Direction2D
	action.Parent = context
	local binding = Instance.new("InputBinding")
	for direction, key in Config.combatKeys do
		(binding :: any)[direction] = (Enum.KeyCode :: any)[key]
	end
	binding.Parent = action
	-- Left on all the time, so a key already held when combat starts is picked up
	context.Parent = ReplicatedStorage
	moveAction = action

	RunService:BindToRenderStep("CombatMovement", Enum.RenderPriority.Input.Value + 1, update)
end

return CombatMovement
