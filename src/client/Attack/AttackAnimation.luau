--!strict
-- The local character's attack clips, one for each step of the combo. Roblox shows it to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Attack)

local AttackAnimation = {}

local tracks: { AnimationTrack } = {} -- by combo step
local playing: AnimationTrack? = nil
local owner: Model? = nil -- the character the tracks belong to

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	-- Loaded now, not at the first attack: an asset takes a moment to download and the swing would be late
	local byClip: { [string]: AnimationTrack } = {}
	local loaded: { AnimationTrack } = {}
	for step, hit in Config.combo.hits do
		local track = byClip[hit.clip]
		if not track then
			local animation = Instance.new("Animation")
			animation.AnimationId = hit.clip
			track = animator:LoadAnimation(animation)
			track.Priority = (Enum.AnimationPriority :: any)[Config.clipPriority]
			track.Looped = false
			byClip[hit.clip] = track
		end
		loaded[step] = track
	end
	tracks, playing, owner = loaded, nil, character
end

function AttackAnimation.stop(fadeTime: number?)
	if playing and playing.IsPlaying then
		playing:Stop(fadeTime or Config.fadeOutTime)
	end
end

-- Plays a step's clip from its start, also while the last attack is still showing
function AttackAnimation.play(character: Model, step: number, fadeInTime: number)
	local track = tracks[step]
	if character ~= owner or not track then
		return
	end
	playing = track
	track:Play(fadeInTime)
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
