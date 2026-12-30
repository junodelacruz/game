--!strict
-- Plays the sword idle or the sword run on the local character while the sword is drawn, and the draw or sheathe clip
-- when that changes. The run is an animation graph that blends clips by direction while facing the camera. These are
-- their own tracks, over Animate's. Roblox shows them to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Animation)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local CombatFacing = require(script.Parent.Parent.Movement.CombatFacing)
local SwordAnimationLogic = require(script.Parent.SwordAnimationLogic)

local SwordAnimation = {}

local SWAP = Config.swordSwap
local MOVE = Config.swordMove
local PHASE_TOLERANCE = 0.03 -- part of a stride; closer than this to Animate's run is close enough
local SHOWING_WEIGHT = 0.1 -- a run weaker than this can change at once without being seen
local CATCH_UP_FRAMES = 4 -- after this the run shows too much to jump along its stride
local STYLE = (SwordConfig.styles :: any)[SwordConfig.style]

-- Animate's run tracks. Its walk slot plays the same clip, so there are two.
local function animateRuns(animator: Animator): { AnimationTrack }
	local found = {}
	for _, track in animator:GetPlayingAnimationTracks() do
		local animation = track.Animation
		if animation and animation.AnimationId == Config.slots.run then
			table.insert(found, track)
		end
	end
	table.sort(found, function(a, b)
		return a.WeightCurrent > b.WeightCurrent
	end)
	return found
end

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart

	local idle: AnimationTrack
	local move: AnimationTrack
	local moveX, moveY, moveSpeed = 0, 1, 1 -- the graph's parameters: right, forward and playback speed
	-- The graph's point in its stride, 0 to 1. It cannot be read or set, and stopping does not reset it, so it is
	-- worked out from how far the track has played.
	local phase = 0
	local lastTime = 0
	local catchUpFrames = 0
	local playing: SwordAnimationLogic.Track? = nil
	local speed = 0

	local function load(id: string, priority: string): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = (Enum.AnimationPriority :: any)[priority]
		loaded.Looped = true
		return loaded
	end

	-- Loaded now, not at the first draw: an asset takes a moment to download and the pose would be late.
	-- LoadAnimation needs the character to be in the world.
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end
	idle = load(Config.swordIdle.id, Config.swordIdle.priority)
	move = load(MOVE.id, MOVE.priority)

	local swaps: { [string]: AnimationTrack } = {}
	for _, name in { "draw", "sheathe" } do
		local animation = Instance.new("Animation")
		animation.AnimationId = STYLE[name].id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = (Enum.AnimationPriority :: any)[SWAP.priority]
		loaded.Looped = false
		swaps[name] = loaded
	end

	local swapping: SwordAnimationLogic.Swap? = nil
	local swapStarted = 0
	local swapNumber = 0 -- tells a clip's delayed stop that a newer one has started
	local wasDrawn = character:GetAttribute(SwordConfig.drawnAttribute)

	local function stopSwap()
		if swapping then
			swaps[swapping]:Stop(SWAP.fadeOutTime)
			swapping = nil
		end
		swapNumber += 1
	end

	local function playSwap(name: SwordAnimationLogic.Swap)
		swapping = name
		swapStarted = os.clock()
		swaps[name]:Play(SWAP.fadeInTime)
		local number = swapNumber
		task.delay(STYLE[name].length - SWAP.fadeOutTime, function()
			if swapNumber == number then
				stopSwap()
			end
		end)
	end

	-- Forward when it faces the way it moves. nil when no key is held: slowing down keeps the last direction.
	local function wantedDirection(): (number?, number?)
		if not CombatFacing.isFacing() then
			return 0, 1
		end
		local toward, look = humanoid.MoveDirection, root.CFrame.LookVector
		return SwordAnimationLogic.direction(toward.X, toward.Z, look.X, look.Z)
	end

	local function setDirection(x: number, y: number)
		if x ~= moveX or y ~= moveY then
			moveX, moveY = x, y
			move:SetParameter("MoveX", x)
			move:SetParameter("MoveY", y)
		end
	end

	local function setMoveSpeed(newSpeed: number)
		if newSpeed ~= moveSpeed then
			moveSpeed = newSpeed
			move:SetParameter("Speed", newSpeed)
		end
	end

	local function moveRate(): number
		return SwordAnimationLogic.runRate(
			speed,
			humanoid.HipHeight,
			MOVE.referenceSpeed,
			MOVE.referenceRate,
			MOVE.referenceHipHeight
		)
	end

	local function playMove(fade: number)
		-- Still showing after a pause of a moment, as when changing keys: let step blend it, or the legs would jump
		if move.WeightCurrent < SHOWING_WEIGHT then
			local x, y = wantedDirection()
			setDirection(x or moveX, y or moveY)
			catchUpFrames = CATCH_UP_FRAMES
		end
		setMoveSpeed(moveRate())
		move:Play(fade)
	end

	-- Every frame, just before the animations advance: turning and changing keys change the direction without any event
	local function step(deltaTime: number)
		local strideRate = SwordAnimationLogic.strideRate(moveX, moveY, MOVE.lengths)
		local time = move.TimePosition
		-- Playing again starts the time from 0
		phase = (phase + (if time >= lastTime then time - lastTime else time) * moveSpeed * strideRate) % 1
		lastTime = time
		if playing ~= "run" then
			return
		end

		local x, y = wantedDirection()
		if x and y then
			local change = deltaTime / MOVE.blendTime
			setDirection(SwordAnimationLogic.approach(moveX, x, change), SwordAnimationLogic.approach(moveY, y, change))
		end

		-- While it is still faded out, bring it to the point of the stride where Animate's run is, so the legs do not
		-- cross as one fades into the other
		if catchUpFrames > 0 then
			catchUpFrames -= 1
			local from = animateRuns(animator)[1]
			local catchUp: number? = nil
			if catchUpFrames > 0 and from and from.Length > 0 then
				local wanted = from.TimePosition / from.Length % 1
				catchUp = SwordAnimationLogic.catchUpSpeed(phase, wanted, strideRate, deltaTime, PHASE_TOLERANCE)
			end
			setMoveSpeed(catchUp or moveRate())
		end
	end

	-- fade overrides the tracks' own fade times
	local function update(fade: number?)
		local wanted = SwordAnimationLogic.pick(
			character:GetAttribute(SwordConfig.drawnAttribute),
			humanoid:GetState().Name,
			speed,
			humanoid.Health,
			Config.swordMovingSpeed
		)
		if wanted ~= playing then
			-- The two runs are not the same length, so they drift apart: line Animate's up before it shows
			if playing == "run" and fade then
				for _, track in animateRuns(animator) do
					track.TimePosition = phase * track.Length
				end
			end
			if playing == "run" then
				setMoveSpeed(moveRate()) -- it may be catching up
				move:Stop(fade or MOVE.fadeTime)
			elseif playing == "idle" then
				idle:Stop(fade or Config.swordIdle.fadeTime)
			end
			playing = wanted
			if wanted == "run" then
				playMove(fade or MOVE.fadeTime)
			elseif wanted == "idle" then
				idle:Play(fade or Config.swordIdle.fadeTime)
			end
		end
		if wanted == "run" and catchUpFrames == 0 then
			setMoveSpeed(moveRate())
		end
	end

	character:GetAttributeChangedSignal(SwordConfig.drawnAttribute):Connect(function()
		local drawn = character:GetAttribute(SwordConfig.drawnAttribute)
		local clip = SwordAnimationLogic.transition(
			wasDrawn,
			drawn,
			humanoid.Health,
			swapping,
			os.clock() - swapStarted,
			if swapping then STYLE[swapping].swapTime else 0
		)
		wasDrawn = drawn
		stopSwap()
		if clip then
			playSwap(clip)
		end
		update(SWAP.bodyFadeTime)
	end)
	humanoid.Running:Connect(function(newSpeed)
		speed = newSpeed
		update()
	end)
	humanoid.StateChanged:Connect(function()
		update()
	end)
	humanoid.Died:Connect(function()
		stopSwap()
		update()
	end)
	local stepping = RunService.PreAnimation:Connect(step)
	character.Destroying:Connect(function()
		stepping:Disconnect()
	end)
	update()
end

function SwordAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return SwordAnimation
