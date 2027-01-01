--!strict
-- The local character's roll clip. Roblox shows it to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Dodge)

local DodgeAnimation = {}

local track: AnimationTrack? = nil
local owner: Model? = nil -- the character the track belongs to

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	-- Loaded now, not at the first roll: an asset takes a moment to download and the roll would be bare
	local animation = Instance.new("Animation")
	animation.AnimationId = Config.clip
	local loaded = animator:LoadAnimation(animation)
	loaded.Priority = (Enum.AnimationPriority :: any)[Config.clipPriority]
	loaded.Looped = false
	track, owner = loaded, character
end

function DodgeAnimation.play(character: Model)
	if character == owner and track then
		track:Stop(0) -- a chained roll starts the clip anew, so RollVfx hears of it
		track:Play(Config.fadeInTime, 1, 1)
		track.TimePosition = 0
	end
end

function DodgeAnimation.stop()
	if track and track.IsPlaying then
		track:Stop(Config.fadeOutTime)
	end
end

function DodgeAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return DodgeAnimation
