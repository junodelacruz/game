--!strict
-- The local player's death: plays the death clip and holds the body on the ground until the respawn. Everybody sees it,
-- because the character's clips are replicated from its own client. The server keeps the joints whole for it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Death)
local DeathRules = require(ReplicatedStorage.Shared.Death.DeathRules)
local keepJoints = require(ReplicatedStorage.Shared.Death.KeepJoints)

local DeathView = {}

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	local animation = Instance.new("Animation")
	animation.AnimationId = Config.clip
	local track = animator:LoadAnimation(animation) -- ahead, so that it does not start late
	track.Priority = (Enum.AnimationPriority :: any)[Config.priority]
	track.Looped = false
	humanoid.Died:Connect(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = true
		end
		for _, other in animator:GetPlayingAnimationTracks() do
			other:Stop(Config.fadeTime)
		end
		keepJoints(character)
		track:Play(Config.fadeTime)
		task.delay(DeathRules.holdAfter(Config.length, 0, Config.fadeTime), function()
			track:AdjustSpeed(0)
		end)
	end)
end

function DeathView.start()
	if not DeathRules.plays(Config.clip) then
		return
	end
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return DeathView
