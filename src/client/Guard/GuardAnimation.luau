--!strict
-- The local character's guard pose: one frame of a clip, held still. Roblox shows it to other players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Guard).pose

local GuardAnimation = {}

local track: AnimationTrack? = nil
local owner: Model? = nil -- the character the track belongs to

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = Config.clip
	local loaded = animator:LoadAnimation(animation)
	loaded.Priority = (Enum.AnimationPriority :: any)[Config.priority]
	loaded.Looped = false
	track, owner = loaded, character
end

function GuardAnimation.play(character: Model)
	if character == owner and track then
		-- Speed 0 holds the frame. It also tells AttackVfx that this is not an attack.
		track:Play(Config.fadeInTime, 1, 0)
		track.TimePosition = Config.time
	end
end

function GuardAnimation.stop()
	if track and track.IsPlaying then
		track:Stop(Config.fadeOutTime)
	end
end

function GuardAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return GuardAnimation
