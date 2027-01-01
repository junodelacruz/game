--!strict
local FinisherRules = require("./FinisherRules")

local RULES = { lowHealthShare = 0.25 }

local function target(changes: { [string]: any }): FinisherRules.Target
	local result: any = { mode = "flinch", health = 80, maxHealth = 100 }
	for key, value in changes do
		result[key] = value
	end
	return result
end

return {
	["only low health opens it, at the share and below"] = function()
		assert(FinisherRules.openUntil(target({ health = 25 }), RULES) == math.huge, "closed at the share")
		assert(FinisherRules.openUntil(target({ health = 26 }), RULES) == nil, "open above the share")
		assert(FinisherRules.openUntil(target({ health = 25 }), { lowHealthShare = 0 }) == nil, "not turned off")
	end,
	["a broken guard or full stagger meter does not open it"] = function()
		assert(FinisherRules.openUntil(target({ brokenUntil = 12 }), RULES) == nil, "open")
	end,
	["never while defeated, going home or already being finished"] = function()
		for _, changes in { { mode = "defeated" }, { mode = "return" }, { finishing = true }, { health = 0 } } do
			local low: any = table.clone(changes)
			low.health = low.health or 10
			assert(FinisherRules.openUntil(target(low), RULES) == nil, "wrong")
		end
	end,
	["only a finished enemy with a clip stays down"] = function()
		assert(FinisherRules.staysDown(true, "rbxassetid://1"), "should stay")
		assert(not FinisherRules.staysDown(true, ""), "the placeholder leaves it standing")
		assert(not FinisherRules.staysDown(nil, "rbxassetid://1"), "an ordinary death falls apart")
	end,
	["reach is flat, with a height limit"] = function()
		assert(FinisherRules.inReach(6, 0, 0, 6, 4), "wrong")
		assert(not FinisherRules.inReach(5, 0, 5, 6, 4), "wrong")
		assert(not FinisherRules.inReach(1, 5, 0, 6, 4), "wrong")
	end,
}
