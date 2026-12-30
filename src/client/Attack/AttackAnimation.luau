--!strict
-- The local character's attack clip. Roblox shows it to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Attack)

local AttackAnimation = {}

local track: AnimationTrack? = nil
local owner: Model? = nil -- the character the track belongs to

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	-- Loaded now, not at the first attack: an asset takes a moment to download and the swing would be late
	local animation = Instance.new("Animation")
	animation.AnimationId = Config.clip
	local loaded = animator:LoadAnimation(animation)
	loaded.Priority = (Enum.AnimationPriority :: any)[Config.clipPriority]
	loaded.Looped = false
	track, owner = loaded, character
end

function AttackAnimation.stop()
	if track and track.IsPlaying then
		track:Stop(Config.fadeOutTime)
	end
end

-- Plays the attack clip from its start, also while the last attack is still showing
function AttackAnimation.play(character: Model)
	if character ~= owner or not track then
		return
	end
	track:Play(Config.fadeInTime)
	track.TimePosition = 0
end

function AttackAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return AttackAnimation
