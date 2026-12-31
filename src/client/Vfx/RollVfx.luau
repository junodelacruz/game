--!strict
-- The dust and sound of every player's roll on this client, read from the clip and its markers, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Dodge)
local DustConfig = require(ReplicatedStorage.Shared.Config.Dust)
local AttackSound = require(script.Parent.AttackSound)
local DustVfx = require(script.Parent.DustVfx)

local RollVfx = {}

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", math.huge) :: Humanoid
	local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
	local root = character:WaitForChild("HumanoidRootPart", math.huge) :: BasePart
	-- The same track plays again at every roll, and its markers need connecting once
	local known: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	animator.AnimationPlayed:Connect(function(track)
		local animation = track.Animation
		if not animation or animation.AnimationId ~= Config.clip then
			return
		end
		-- One sound covers the whole roll
		AttackSound.roll(root)
		if known[track] then
			return
		end
		known[track] = true
		for marker, plant in DustConfig.dodge do
			track:GetMarkerReachedSignal(marker):Connect(function()
				DustVfx.burst(root, plant)
			end)
		end
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

function RollVfx.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return RollVfx
