--!strict
-- Puts the game's own animations into the local character's Animate script.
-- Roblox can overwrite those ids after spawn (avatar settings), so changes are watched too.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Animation)
local AnimationLogic = require(script.Parent.AnimationLogic)

local CustomAnimations = {}

-- Animate keeps playing what it already loaded, so restart it to pick up the new ids
local function restart(character: Model, animate: LocalScript)
	animate.Enabled = false
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			track:Stop(0)
		end
	end
	animate.Enabled = true
end

local function watchCharacter(character: Model)
	local restartQueued = false

	local function apply(slot: Animation, id: string)
		if not AnimationLogic.apply(slot, id) then
			return
		end
		local animate = slot:FindFirstAncestor("Animate")
		if not animate or not animate:IsA("LocalScript") or restartQueued then
			return
		end
		-- The slots change in the same frame; restart once for all of them
		restartQueued = true
		task.defer(function()
			restartQueued = false
			restart(character, animate)
		end)
	end

	local function watch(instance: Instance)
		local folder = instance.Parent
		local owner = folder and folder.Parent
		if not folder or not owner or not instance:IsA("Animation") then
			return
		end
		local id = AnimationLogic.wantedId(Config.slots, instance.ClassName, folder.Name, owner.Name)
		if not id then
			return
		end
		instance:GetPropertyChangedSignal("AnimationId"):Connect(function()
			apply(instance, id)
		end)
		apply(instance, id)
	end

	character.DescendantAdded:Connect(watch)
	for _, instance in character:GetDescendants() do
		watch(instance)
	end
end

function CustomAnimations.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

return CustomAnimations
