--!strict
-- The local character's attack clips, one for each step of the combo, the charged slash's and the dash swing's. Roblox shows it to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Attack)

local AttackAnimation = {}

local tracks: { AnimationTrack } = {} -- by combo step
local pose: AnimationTrack? = nil -- held while charging
local releaseTrack: AnimationTrack? = nil -- the charged slash
local dashTrack: AnimationTrack? = nil
local playing: AnimationTrack? = nil
local owner: Model? = nil -- the character the tracks belong to
local freezes = 0 -- counts freezes and attacks, so an old freeze cannot change a newer attack

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	-- Loaded now, not at the first attack: an asset takes a moment to download and the swing would be late
	local function load(clip: string): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = clip
		local track = animator:LoadAnimation(animation)
		track.Priority = (Enum.AnimationPriority :: any)[Config.clipPriority]
		track.Looped = false
		return track
	end
	local byClip: { [string]: AnimationTrack } = {}
	local loaded: { AnimationTrack } = {}
	for step, hit in Config.combo.hits do
		local track = byClip[hit.clip] or load(hit.clip)
		byClip[hit.clip] = track
		loaded[step] = track
	end
	-- The pose is a track of its own, even of a combo clip, so that the slash after it is a new play of its clip,
	-- which is what starts its effects
	local release = Config.charge.release
	pose = load(Config.charge.pose.clip)
	releaseTrack = byClip[release.clip] or load(release.clip)
	dashTrack = byClip[Config.dash.clip] or load(Config.dash.clip)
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
	freezes += 1
	track:Play(fadeInTime, 1, 1)
	track.TimePosition = 0
end

-- Holds the charge pose until it is stopped. Speed 0 also tells AttackVfx that this is not an attack.
function AttackAnimation.charge(character: Model)
	if character ~= owner or not pose then
		return
	end
	playing = pose
	freezes += 1
	pose:Play(Config.charge.pose.fadeTime, 1, 0)
	pose.TimePosition = Config.charge.pose.time
end

function AttackAnimation.release(character: Model)
	local track = releaseTrack
	if character ~= owner or not track then
		return
	end
	playing = track
	freezes += 1
	track:Play(Config.charge.release.fadeTime, 1, 1)
	track.TimePosition = Config.charge.release.startTime
end

function AttackAnimation.dash(character: Model)
	local track = dashTrack
	if character ~= owner or not track then
		return
	end
	playing = track
	freezes += 1
	track:Play(Config.dash.fadeTime, 1, 1)
	track.TimePosition = 0
end

-- Stops the attack in its pose for a moment. It then plays faster for catchUpTime, so that it is back in step with the
-- combo's timing. Other players see it too, because Roblox replicates the speed.
function AttackAnimation.freeze(time: number, catchUpTime: number)
	local track = playing
	if not track or not track.IsPlaying then
		return
	end
	freezes += 1
	local id = freezes
	track:AdjustSpeed(0)
	task.delay(time, function()
		if id ~= freezes then
			return
		end
		track:AdjustSpeed(1 + time / catchUpTime)
		task.wait(catchUpTime)
		if id == freezes then
			track:AdjustSpeed(1)
		end
	end)
end

function AttackAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return AttackAnimation
