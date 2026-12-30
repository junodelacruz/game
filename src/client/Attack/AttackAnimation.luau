--!strict
-- The local character's attack clips. Roblox shows them to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local AttackLogic = require(script.Parent.AttackLogic)

local AttackAnimation = {}

local tracks: { [string]: AnimationTrack } = {}
local owner: Model? = nil -- the character the tracks belong to
local playing: AttackLogic.Clip? = nil

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	-- Loaded now, not at the first attack: an asset takes a moment to download and the swing would be late
	local loaded = {}
	for name, id in Config.clips :: { [string]: string } do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = animator:LoadAnimation(animation)
		track.Priority = (Enum.AnimationPriority :: any)[Config.clipPriority]
		track.Looped = false
		loaded[name] = track
	end
	tracks, owner, playing = loaded, character, nil
end

function AttackAnimation.stop(fadeTime: number?)
	if playing then
		tracks[playing]:Stop(fadeTime or Config.fadeOutTime)
		playing = nil
	end
end

-- Plays a clip from time, in place of the one playing
function AttackAnimation.play(character: Model, clip: AttackLogic.Clip, fadeTime: number, time: number)
	if character ~= owner then
		return
	end
	AttackAnimation.stop(fadeTime)
	playing = clip
	tracks[clip]:Play(fadeTime)
	tracks[clip].TimePosition = time
end

function AttackAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return AttackAnimation
