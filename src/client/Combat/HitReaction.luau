--!strict
-- The local character's flinch or stagger when the server says a blow got through. Roblox shows it to other players.
-- See docs/systems/hit-reactions.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Reactions)
local CombatActions = require(script.Parent.CombatActions)

local HitReaction = {}

local tracks: { [string]: AnimationTrack } = {}
local playing: AnimationTrack? = nil

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end
	tracks, playing = {}, nil
	for _, name in { "front", "left", "right", "stagger" } do
		local animation = Instance.new("Animation")
		animation.AnimationId = (Config.player :: any)[name]
		local track = animator:LoadAnimation(animation)
		track.Looped = false
		tracks[name] = track
	end
end

local function play(name: unknown)
	local track = if type(name) == "string" then tracks[name] else nil
	-- A broken guard has a stagger of its own
	if not track or CombatActions.isStaggered() then
		return
	end
	if playing and playing ~= track then
		playing:Stop(Config.fadeTime)
	end
	playing = track
	local priority = if CombatActions.isGuarding() then Config.player.guardingPriority else Config.player.priority
	track.Priority = (Enum.AnimationPriority :: any)[priority]
	track:Play(Config.fadeTime)
end

function HitReaction.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
	player:GetAttributeChangedSignal(Config.player.timeAttribute):Connect(function()
		play(player:GetAttribute(Config.player.clipAttribute))
	end)
end

return HitReaction
