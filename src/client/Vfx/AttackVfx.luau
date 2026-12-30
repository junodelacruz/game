--!strict
-- Starts the attack effects of every player's character on this client. Roblox replicates the attack animations, and
-- their markers say when to start, so the server sends nothing for it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AttackConfig = require(ReplicatedStorage.Shared.Config.Attack)
local Config = require(ReplicatedStorage.Shared.Config.AttackVfx)
local SlashView = require(script.Parent.SlashView)

local AttackVfx = {}

local attackOf: { [string]: number } = {} -- the combo step of each clip
for attack, hit in AttackConfig.combo.hits do
	attackOf[hit.clip] = attack
end

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", math.huge) :: Humanoid
	local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
	local root = character:WaitForChild("HumanoidRootPart", math.huge) :: BasePart

	-- The same track plays again at every attack, and its marker needs connecting once
	local known: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	animator.AnimationPlayed:Connect(function(track)
		local animation = track.Animation
		local attack = animation and attackOf[animation.AnimationId]
		if not attack or known[track] then
			return
		end
		known[track] = true
		track:GetMarkerReachedSignal(Config.startMarker):Connect(function()
			local camera = Workspace.CurrentCamera
			if camera and (camera.CFrame.Position - root.Position).Magnitude <= Config.maxDistance then
				SlashView.play(root, attack)
			end
		end)
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

function AttackVfx.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(watchPlayer, player)
	end
end

return AttackVfx
