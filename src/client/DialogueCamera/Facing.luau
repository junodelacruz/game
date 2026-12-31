--!strict
-- Turns the player and an NPC toward each other, and the NPC back afterwards.
-- NPCs are turned on this client only. The player's own turn is seen by everyone, like all their movement.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.DialogueCamera)
local GlideLogic = require(script.Parent.Parent.Camera.GlideLogic)
local AutoRotate = require(script.Parent.Parent.Movement.AutoRotate)

local Facing = {}

-- An angle on its way to a goal
type Turn = { from: number, delta: number?, elapsed: number }

type PlayerTurn = { root: BasePart, humanoid: Humanoid, turn: Turn }

type NpcTurn = {
	rotation: CFrame, -- how the NPC stood before anyone talked to it
	yaw: number, -- the direction its front had then
	offset: number, -- how far it is turned from that now
	turn: Turn,
	target: BasePart?, -- what it looks at; nil means turning back
}

-- Smaller differences are not worth moving a character for
local MIN_CHANGE = math.rad(0.1)

local playerTurn: PlayerTurn? = nil
-- NPCs stay here until they are fully turned back, so talking again halfway keeps the real original
local npcTurns: { [Model]: NpcTurn } = {}

local function yawOf(direction: Vector3): number
	local yaw = GlideLogic.lookAngles(direction.X, 0, direction.Z)
	return yaw
end

-- Nil if they stand on the same spot, where there is no direction to face
local function yawToward(from: Vector3, to: Vector3): number?
	local offset = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	return if offset.Magnitude > 0.1 then yawOf(offset) else nil
end

local function step(turn: Turn, goal: number, deltaTime: number): number
	turn.elapsed += deltaTime
	local delta = GlideLogic.turnDelta(turn.from, goal, turn.delta)
	turn.delta = delta
	return turn.from + delta * GlideLogic.progress(turn.elapsed, Config.turnTime, Config.turnEasing)
end

local function stepPlayer(current: PlayerTurn, target: Vector3, deltaTime: number)
	local root = current.root
	local goal = yawToward(root.Position, target)
	if not goal or not root:IsDescendantOf(workspace) then
		return
	end
	local yaw = step(current.turn, goal, deltaTime)
	if math.abs(GlideLogic.wrapAngle(yaw - yawOf(root.CFrame.LookVector))) > MIN_CHANGE then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
end

local function setNpcOffset(model: Model, current: NpcTurn, offset: number)
	current.offset = offset
	local pivot = model:GetPivot()
	local rotation = CFrame.Angles(0, offset, 0) * current.rotation
	-- Compared with the real rotation, so an update from the server is corrected too
	local _, difference = pivot.Rotation:ToObjectSpace(rotation):ToAxisAngle()
	if math.abs(difference) > MIN_CHANGE then
		model:PivotTo(CFrame.new(pivot.Position) * rotation)
	end
end

local function restoreNpc(model: Model, current: NpcTurn)
	model:PivotTo(CFrame.new(model:GetPivot().Position) * current.rotation)
	npcTurns[model] = nil
end

local function stepNpc(model: Model, current: NpcTurn, deltaTime: number)
	-- Removed from the world: put it right now, in case the same model comes back
	if not model:IsDescendantOf(workspace) then
		restoreNpc(model, current)
		return
	end

	local target = current.target
	if target then
		local goal = yawToward(model:GetPivot().Position, target.Position)
		if goal then
			setNpcOffset(model, current, step(current.turn, goal - current.yaw, deltaTime))
		end
		return
	end

	setNpcOffset(model, current, step(current.turn, 0, deltaTime))
	if current.turn.elapsed >= Config.turnTime then
		restoreNpc(model, current)
	end
end

-- Start turning both. front is the NPC part whose front is the NPC's front.
function Facing.start(character: Model, root: BasePart, model: Model, front: BasePart)
	Facing.stop()

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		playerTurn = {
			root = root,
			humanoid = humanoid,
			turn = { from = yawOf(root.CFrame.LookVector), elapsed = 0 },
		}
		-- Or the humanoid turns back to where it was going
		AutoRotate.hold(humanoid, "dialogue")
	end

	local current = npcTurns[model]
	if current then
		current.turn = { from = current.offset, elapsed = 0 }
		current.target = root
	else
		npcTurns[model] = {
			rotation = model:GetPivot().Rotation,
			yaw = yawOf(front.CFrame.LookVector),
			offset = 0,
			turn = { from = 0, elapsed = 0 },
			target = root,
		}
	end
end

-- Give the player control again and start turning the NPC back
function Facing.stop()
	local current = playerTurn
	if current then
		playerTurn = nil
		AutoRotate.release(current.humanoid, "dialogue")
	end
	for _, npc in npcTurns do
		if npc.target then
			npc.target = nil
			npc.turn = { from = GlideLogic.wrapAngle(npc.offset), elapsed = 0 }
		end
	end
end

function Facing.step(deltaTime: number)
	local current = playerTurn
	for model, npc in npcTurns do
		if current and npc.target == current.root then
			stepPlayer(current, model:GetPivot().Position, deltaTime)
		end
		stepNpc(model, npc, deltaTime)
	end
end

return Facing
