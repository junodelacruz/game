--!strict
-- Which players are stunned, by a broken guard, a parried blow or a heavy hit. A module of its own, so that the services GuardService itself uses can
-- ask without a circle of requires.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Stun)

local Stagger = {}

local untils: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

-- at is in os.clock time; nil ends it
function Stagger.set(player: Player, at: number?)
	untils[player] = at :: any
	-- For the stars every client draws over the character
	local character = player.Character
	if character then
		local untilTime = if at then Workspace:GetServerTimeNow() + at - os.clock() else nil
		character:SetAttribute(Config.untilAttribute, untilTime)
	end
end

-- When the latest stun ends, also one that is over; the immunity counts from it
function Stagger.endsAt(player: Player): number?
	return untils[player]
end

function Stagger.isStaggered(player: Player): boolean
	local at = untils[player]
	return at ~= nil and os.clock() < at
end

return Stagger
