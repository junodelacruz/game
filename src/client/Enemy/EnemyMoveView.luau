--!strict
-- Plays each enemy's movement on this client: the sword movement graph the players use, which blends running forward,
-- back and sideways by the way the enemy moves against the way it faces. Graph parameters are set here, so nothing is
-- sent. Only with Config.Enemy.footwork; without it the server plays the plain run. See docs/systems/enemy.md.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimationConfig = require(ReplicatedStorage.Shared.Config.Animation)
local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local SwordAnimationLogic = require(script.Parent.Parent.Animation.SwordAnimationLogic)

local EnemyMoveView = {}

local MOVE = AnimationConfig.swordMove
local SMOOTH_TIME = 0.1 -- seconds over which the measured velocity settles; replicated positions arrive unevenly

local watched: { [Instance]: () -> () } = {}

local function follow(humanoid: Humanoid, animator: Animator, root: BasePart): () -> ()
	local animation = Instance.new("Animation")
	animation.AnimationId = MOVE.id
	local track = animator:LoadAnimation(animation)
	track.Priority = (Enum.AnimationPriority :: any)[MOVE.priority]
	track.Looped = true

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
		if speed <= Config.clips.movingSpeed or humanoid.Health <= 0 then
			if track.IsPlaying then
				track:Stop(Config.clips.fadeTime)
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
			track:Play(Config.clips.fadeTime)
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
	if not Config.footwork then
		return
	end
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(remove)
	for _, model in CollectionService:GetTagged(Config.tag) do
		add(model)
	end
end

return EnemyMoveView
