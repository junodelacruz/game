--!strict
-- The dust of every player's skid to a stop on this client, read from the clip's markers, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationConfig = require(ReplicatedStorage.Shared.Config.Animation)
local DustConfig = require(ReplicatedStorage.Shared.Config.Dust)
local DustVfx = require(script.Parent.DustVfx)

local StopVfx = {}

local SKID = DustConfig.skid

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", math.huge) :: Humanoid
	local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
	local root = character:WaitForChild("HumanoidRootPart", math.huge) :: BasePart
	-- The same track plays again at every stop, and its markers need connecting once
	local known: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local skid = 0 -- a newer skid, or its end, stops the older one's puffs

	animator.AnimationPlayed:Connect(function(track)
		local animation = track.Animation
		if
			not animation
			or (animation.AnimationId ~= AnimationConfig.runTransition.stop and animation.AnimationId ~= AnimationConfig.runTransition.stopDrawn)
			or known[track]
		then
			return
		end
		known[track] = true
		track:GetMarkerReachedSignal(SKID.startMarker):Connect(function()
			skid += 1
			local current = skid
			task.spawn(function()
				while skid == current and track.IsPlaying and root.Parent do
					DustVfx.skid(root, SKID)
					task.wait(SKID.interval)
				end
			end)
		end)
		track:GetMarkerReachedSignal(SKID.endMarker):Connect(function()
			skid += 1
		end)
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

function StopVfx.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return StopVfx
