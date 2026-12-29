--!strict
-- Plays the sword idle or the sword run on the local character while the sword is drawn, and the draw or sheathe
-- clip when that changes. Their own tracks, over Animate's. Roblox shows them to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Animation)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local SwordAnimationLogic = require(script.Parent.SwordAnimationLogic)

local SwordAnimation = {}

local SWAP = Config.swordSwap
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

-- Puts to at the same point of its stride as from, so the legs do not cross while one fades into the other
local function matchStride(from: AnimationTrack, to: AnimationTrack)
	local time = SwordAnimationLogic.matchedTime(from.TimePosition, from.Length, to.Length)
	if time then
		to.TimePosition = time
	end
end

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator

	local tracks: { [string]: AnimationTrack } = {}
	local playing: SwordAnimationLogic.Track? = nil
	local speed = 0

	local function settingsFor(name: SwordAnimationLogic.Track)
		return if name == "run" then Config.swordRun else Config.swordIdle
	end

	local function load(name: SwordAnimationLogic.Track)
		local settings = settingsFor(name)
		local animation = Instance.new("Animation")
		animation.AnimationId = settings.id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = (Enum.AnimationPriority :: any)[settings.priority]
		loaded.Looped = true
		tracks[name] = loaded
	end

	-- Loaded now, not at the first draw: an asset takes a moment to download and the pose would be late.
	-- LoadAnimation needs the character to be in the world.
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end
	load("idle")
	load("run")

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
					matchStride(tracks.run, track)
				end
			end
			if playing then
				tracks[playing]:Stop(fade or settingsFor(playing).fadeTime)
			end
			playing = wanted
			if wanted then
				tracks[wanted]:Play(fade or settingsFor(wanted).fadeTime)
			end
			local from = if wanted == "run" then animateRuns(animator)[1] else nil
			if from then
				matchStride(from, tracks.run)
			end
		end
		if wanted == "run" then
			local run = Config.swordRun
			tracks.run:AdjustSpeed(
				SwordAnimationLogic.runRate(
					speed,
					humanoid.HipHeight,
					run.referenceSpeed,
					run.referenceRate,
					run.referenceHipHeight
				)
			)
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
