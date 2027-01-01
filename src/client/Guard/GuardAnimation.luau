--!strict
-- The local character's guard clips: the raise, the held loop, the reactions to a blow and the staggers of a broken
-- guard, of a parried blow and of a heavy hit. Roblox shows them to other players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuardConfig = require(ReplicatedStorage.Shared.Config.Guard)
local Config = GuardConfig.clips
local ReactionConfig = require(ReplicatedStorage.Shared.Config.Reactions)
local Reactions = ReactionConfig.enemy -- the rig is the same

local GuardAnimation = {}

local tracks: { [string]: AnimationTrack } = {}
local owner: Model? = nil -- the character the tracks belong to
local reaction: AnimationTrack? = nil -- the block or parry clip last played

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	local function load(id: string, priority: string, looped: boolean): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = (Enum.AnimationPriority :: any)[priority]
		loaded.Looped = looped
		return loaded
	end

	tracks = {
		raise = load(Config.raise, Config.overPriority, false),
		hold = load(Config.hold, Config.holdPriority, true),
		parry = load(Config.parry, Config.overPriority, false),
		block = load(Config.block, Config.overPriority, false),
		broken = load(Config.broken, Config.overPriority, false),
		parried = load(Reactions.parried, Config.overPriority, false),
		stunned = load(ReactionConfig.player.stagger, Config.overPriority, false),
	}
	owner, reaction = character, nil
end

local function stop(track: AnimationTrack?, fadeTime: number)
	if track and track.IsPlaying then
		track:Stop(fadeTime)
	end
end

-- Takes a block or parry clip away
function GuardAnimation.stopReaction()
	stop(reaction, Config.fadeOutTime)
	reaction = nil
end

function GuardAnimation.raise(character: Model)
	if character ~= owner then
		return
	end
	GuardAnimation.stopReaction()
	-- The loop is under the raise from the start, so there is no gap when the raise runs out
	tracks.hold:Play(Config.fadeInTime)
	tracks.raise:Play(Config.fadeInTime, 1, Config.raiseSpeed)
end

-- The guard comes down. A block or parry clip plays on until stopReaction.
function GuardAnimation.lower()
	stop(tracks.raise, Config.fadeOutTime)
	stop(tracks.hold, Config.fadeOutTime)
end

function GuardAnimation.react(outcome: string)
	local track = tracks[outcome]
	if not track then
		return
	end
	if reaction ~= track then
		GuardAnimation.stopReaction()
	end
	stop(tracks.raise, Config.fadeInTime)
	reaction = track
	track:Play(Config.fadeInTime)
end

local function playStagger(track: AnimationTrack?, elapsed: number, speed: number)
	if not track then
		return
	end
	GuardAnimation.stopReaction()
	GuardAnimation.lower()
	track:Play(Config.fadeInTime, 1, speed)
	track.TimePosition = elapsed * speed
end

-- The stagger of a broken guard, this many seconds after the break
function GuardAnimation.playBroken(elapsed: number)
	stop(tracks.parried, Config.fadeInTime)
	stop(tracks.stunned, Config.fadeInTime)
	playStagger(tracks.broken, elapsed, Config.brokenLength / GuardConfig.stagger.stunTime)
end

-- The player is free to move, roll or guard while recovering from a parry, which ends the clip
function GuardAnimation.stopParried()
	stop(tracks.parried, Config.fadeOutTime)
end

-- The recoil of a blow an enemy parried, slowed to last duration
function GuardAnimation.playParried(elapsed: number, duration: number)
	stop(tracks.broken, Config.fadeInTime)
	stop(tracks.stunned, Config.fadeInTime)
	playStagger(tracks.parried, elapsed, Reactions.parriedLength / duration)
end

-- The stagger of a heavy hit, slowed to last duration
function GuardAnimation.playStunned(elapsed: number, duration: number)
	stop(tracks.broken, Config.fadeInTime)
	stop(tracks.parried, Config.fadeInTime)
	playStagger(tracks.stunned, elapsed, ReactionConfig.staggerLength / duration)
end

function GuardAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return GuardAnimation
