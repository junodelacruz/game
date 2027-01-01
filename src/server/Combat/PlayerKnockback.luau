--!strict
-- Tells a player's own client how far a blow pushes them, as their character's movement is theirs. The client stops
-- at walls; see KnockbackView.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Knockback)
local Knockback = require(ReplicatedStorage.Shared.Combat.Knockback)
local Finishing = require(script.Parent.Parent.Finisher.Finishing)

local PlayerKnockback = {}

-- x, z is the way of the push, one long
function PlayerKnockback.push(player: Player, kind: Knockback.Kind?, x: number?, z: number?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not kind or not x or not z or not humanoid or humanoid.Health <= 0 then
		return
	end
	local distance = Config.player[kind]
	if distance <= 0 or Finishing.isActive(player, os.clock()) then
		return
	end
	player:SetAttribute(Config.offsetAttribute, Vector3.new(x, 0, z) * distance)
	player:SetAttribute(Config.timeAttribute, Workspace:GetServerTimeNow())
end

return PlayerKnockback
