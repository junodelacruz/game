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

local CombatMovement = {}

local enabled = false
local moveAction: InputAction? = nil
local rollDirection: Vector3? = nil -- a roll moves the character this way, whatever is pressed

local function getHumanoid(): Humanoid?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function update()
	local humanoid = getHumanoid()
	if not enabled or not moveAction or not humanoid then
		return
	end
	if rollDirection then
		humanoid:Move(rollDirection)
		return
	end
	-- A guard holds the character still, and so does an attack, though its own step still moves it
	local input = if CombatActions.isAttacking()
			or CombatActions.isGuarding()
			or CombatActions.isStaggered()
		then Vector2.zero
		else moveAction:GetState() :: Vector2
	local x, z = CombatMoveLogic.direction(input.X, input.Y, CombatCamera.getYaw())
	local scale = 1
	if CombatFacing.isFacing() then
		local speeds = Config.combatSpeed
		scale = CombatMoveLogic.speedScale(input.X, input.Y, speeds.sideways, speeds.backward)
	end
	-- A shorter vector moves slower than WalkSpeed
	humanoid:Move(Vector3.new(x, 0, z) * scale)
end

function CombatMovement.setEnabled(value: boolean)
	if value == enabled then
		return
	end
	enabled = value
	local humanoid = getHumanoid()
	if not value and humanoid then
		-- Otherwise the character keeps walking the last way it was told
		humanoid:Move(Vector3.zero)
	end
end

-- Whether a movement key is held, also during an attack
function CombatMovement.isMoving(): boolean
	return moveAction ~= nil and (moveAction:GetState() :: Vector2).Magnitude > 0
end

-- Whether the keys say straight forward: W, with no other direction
function CombatMovement.isForward(): boolean
	local input = if moveAction then moveAction:GetState() :: Vector2 else Vector2.zero
	return input.Y > 0 and input.X == 0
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
