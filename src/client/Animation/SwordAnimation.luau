--!strict
-- Plays the sword idle or the sword run on the local character while the sword is drawn.
-- Their own tracks, over Animate's. Roblox shows them to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Animation)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local SwordAnimationLogic = require(script.Parent.SwordAnimationLogic)

local SwordAnimation = {}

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

	local function update()
		local wanted = SwordAnimationLogic.pick(
			character:GetAttribute(SwordConfig.drawnAttribute),
			humanoid:GetState().Name,
			speed,
			humanoid.Health,
			Config.swordMovingSpeed
		)
		if wanted ~= playing then
			if playing then
				tracks[playing]:Stop(settingsFor(playing).fadeTime)
			end
			playing = wanted
			if wanted then
				tracks[wanted]:Play(settingsFor(wanted).fadeTime)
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

	character:GetAttributeChangedSignal(SwordConfig.drawnAttribute):Connect(update)
	humanoid.Running:Connect(function(newSpeed)
		speed = newSpeed
		update()
	end)
	humanoid.StateChanged:Connect(update)
	humanoid.Died:Connect(update)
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
