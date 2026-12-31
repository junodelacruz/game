--!strict
-- Measures how long each player has been running, from the positions the server sees, so a client cannot just claim
-- a dash swing. The rules are in DashRules.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local DashRules = require(ReplicatedStorage.Shared.Attack.DashRules)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)

local RunWatch = {}

local dash = Config.dash
-- The same rules as the client's, a little wider on the angle. The server sees no keys, only the facing.
local rules = table.clone(dash)
rules.forwardHalfAngle += dash.angleSlack
local runs: { [Player]: DashRules.Run } = {}

local function sample()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local position = root.Position
			local look = root.CFrame.LookVector
			local x, z = AimMath.horizontal(look.X, look.Z)
			runs[player] = DashRules.sample(runs[player], position.X, position.Z, now, rules, x or 0, z or 0)
		else
			runs[player] = nil
		end
	end
end

-- With some slack, because the positions arrive a little unevenly
function RunWatch.hasRun(player: Player): boolean
	return DashRules.hasRun(
		runs[player],
		os.clock(),
		dash.runTime - dash.runSlack,
		dash.minDistance - dash.distanceSlack,
		dash
	)
end

-- The next run begins from here, as after an attack
function RunWatch.reset(player: Player)
	runs[player] = nil
end

function RunWatch.start()
	local waited = 0
	RunService.Heartbeat:Connect(function(delta: number)
		waited += delta
		if waited >= dash.sampleTime then
			waited = 0
			sample()
		end
	end)
	Players.PlayerRemoving:Connect(RunWatch.reset)
end

return RunWatch
