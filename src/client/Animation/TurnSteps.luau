--!strict
-- Steps the legs while a standing character with the sword drawn is turned, so it does not glide round. The clips key
-- only the hips and legs, over the sword idle. The rules are in TurnStepLogic.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Animation)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local TurnStepLogic = require(script.Parent.TurnStepLogic)

local SETTINGS = Config.swordTurn

local TurnSteps = {}

-- Returns what to call every frame, with whether the sword idle is what is playing
function TurnSteps.new(animator: Animator, root: BasePart): (deltaTime: number, idle: boolean) -> ()
	local tracks: { [TurnStepLogic.Way]: AnimationTrack } = {}
	local ids: { [TurnStepLogic.Way]: string } = { left = SETTINGS.left, right = SETTINGS.right }
	for way, id in ids do
		-- Empty until the clip is published
		if id ~= "" then
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			local track = animator:LoadAnimation(animation)
			track.Priority = (Enum.AnimationPriority :: any)[SETTINGS.priority]
			track.Looped = true
			tracks[way] = track
		end
	end

	local function yaw(): number
		local look = root.CFrame.LookVector
		return AimMath.yawOf(look.X, look.Z)
	end

	local last = yaw()
	local rate = 0
	local playing: TurnStepLogic.Way? = nil

	return function(deltaTime: number, idle: boolean)
		local now = yaw()
		rate = TurnStepLogic.rate(rate, last, now, deltaTime, SETTINGS.smoothTime)
		last = now
		-- Attacks, guards and the rest move the legs themselves
		local acting = CombatActions.isAttacking()
			or CombatActions.isCharging()
			or CombatActions.isGuarding()
			or CombatActions.isRolling()
			or CombatActions.isStaggered()
		local wanted = TurnStepLogic.pick(rate, playing, idle and not acting, SETTINGS)
		if wanted ~= playing then
			local old = playing and tracks[playing]
			if old then
				old:Stop(SETTINGS.fadeTime)
			end
			local new = wanted and tracks[wanted]
			if new then
				new:Play(SETTINGS.fadeTime)
			end
			playing = wanted
		end
		local track = playing and tracks[playing]
		if track then
			track:AdjustSpeed(TurnStepLogic.speed(rate, SETTINGS))
		end
	end
end

return TurnSteps
