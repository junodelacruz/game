--!strict
-- Plays each enemy's standing and moving clips on this client, the same as a player with the sword drawn: the sword idle,
-- and the sword movement graph, which blends running forward, back and sideways by the way the enemy moves against the
-- way it faces. Graph parameters are set here, so nothing is sent. Only with Config.Enemy.swordMovement; without it the
-- server plays the plain run. See docs/systems/enemy.md.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimationConfig = require(ReplicatedStorage.Shared.Config.Animation)
local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local SwordAnimationLogic = require(script.Parent.Parent.Animation.SwordAnimationLogic)

local EnemyMoveView = {}

local MOVE = AnimationConfig.swordMove
local IDLE = AnimationConfig.swordIdle
local SMOOTH_TIME = 0.1 -- seconds over which the measured velocity settles; replicated positions arrive unevenly

local watched: { [Instance]: () -> () } = {}

local function load(animator: Animator, id: string, priority: string): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track.Priority = (Enum.AnimationPriority :: any)[priority]
	track.Looped = true
	return track
end

local function follow(humanoid: Humanoid, animator: Animator, root: BasePart): () -> ()
	local idle = load(animator, IDLE.id, IDLE.priority)
	local track = load(animator, MOVE.id, MOVE.priority)

	local last = root.Position
	local velocity = Vector3.zero
	local moveX, moveY = 0, 1
	-- By its change of position, which covers a lunge as well: that moves it without giving it a velocity
	local step = RunService.PreAnimation:Connect(function(deltaTime: number)
		if deltaTime <= 0 then
			return
		end
		local position = root.Position
		local offset = (position - last) * Vector3.new(1, 0, 1)
		last = position
		velocity = velocity:Lerp(offset / deltaTime, math.min(1, deltaTime / SMOOTH_TIME))
		local speed = velocity.Magnitude
		local alive = humanoid.Health > 0
		local moving = alive and speed > Config.clips.movingSpeed
		if alive and not moving and not idle.IsPlaying then
			idle:Play(IDLE.fadeTime)
		elseif (moving or not alive) and idle.IsPlaying then
			idle:Stop(IDLE.fadeTime)
		end
		if not moving then
			if track.IsPlaying then
				track:Stop(MOVE.fadeTime)
			end
			return
		end

		local look = root.CFrame.LookVector
		local x, y = SwordAnimationLogic.direction(velocity.X, velocity.Z, look.X, look.Z)
		if x and y then
			local starting = not track.IsPlaying
			local change = if starting then 2 else deltaTime / MOVE.blendTime
			moveX = SwordAnimationLogic.approach(moveX, x, change)
			moveY = SwordAnimationLogic.approach(moveY, y, change)
		end
		if not track.IsPlaying then
			track:Play(MOVE.fadeTime)
		end
		track:SetParameter("MoveX", moveX)
		track:SetParameter("MoveY", moveY)
		track:SetParameter(
			"Speed",
			SwordAnimationLogic.runRate(
				speed,
				humanoid.HipHeight,
				MOVE.referenceSpeed,
				MOVE.referenceRate,
				MOVE.referenceHipHeight
			)
		)
	end)

	return function()
		step:Disconnect()
		idle:Stop(0)
		track:Stop(0)
	end
end

local function add(model: Instance)
	if watched[model] then
		return
	end
	local stop: (() -> ())? = nil
	-- In a thread of its own, because the parts can arrive after the model
	local waiting = task.spawn(function()
		local humanoid = model:WaitForChild("Humanoid", math.huge) :: Humanoid
		local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
		local root = model:WaitForChild("HumanoidRootPart", math.huge) :: BasePart
		stop = follow(humanoid, animator, root)
	end)
	watched[model] = function()
		if stop then
			stop()
		else
			task.cancel(waiting)
		end
	end
end

local function remove(model: Instance)
	local stop = watched[model]
	if stop then
		watched[model] = nil
		stop()
	end
end

function EnemyMoveView.start()
	if not Config.swordMovement then
		return
	end
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(remove)
	for _, model in CollectionService:GetTagged(Config.tag) do
		add(model)
	end
end

return EnemyMoveView
