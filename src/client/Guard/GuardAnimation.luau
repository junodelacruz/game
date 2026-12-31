--!strict
-- The local character's guard clips: the raise, the held loop, the reactions to a blow and the stagger of a broken
-- guard. Roblox shows them to other players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Guard).clips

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
	tracks.raise:Play(Config.fadeInTime)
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

-- The stagger of a broken guard, this many seconds after the break
function GuardAnimation.playBroken(elapsed: number)
	local track = tracks.broken
	if not track then
		return
	end
	GuardAnimation.stopReaction()
	GuardAnimation.lower()
	track:Play(Config.fadeInTime)
	track.TimePosition = elapsed
end

function GuardAnimation.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return GuardAnimation
