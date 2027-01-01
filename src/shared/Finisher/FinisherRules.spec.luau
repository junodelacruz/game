--!strict
local FinisherRules = require("./FinisherRules")

local STAGGER = { trigger = "stagger", lowHealthShare = 0.25 }
local LOW = { trigger = "lowHealth", lowHealthShare = 0.25 }

local function target(changes: { [string]: any }): FinisherRules.Target
	local result: any = { mode = "flinch", health = 80, maxHealth = 100 }
	for key, value in changes do
		result[key] = value
	end
	return result
end

return {
	["a broken enemy is open until it recovers"] = function()
		assert(FinisherRules.openUntil(target({ brokenUntil = 12 }), 10, STAGGER) == 12, "wrong")
		assert(FinisherRules.openUntil(target({ brokenUntil = 12 }), 12, STAGGER) == nil, "wrong")
		assert(FinisherRules.openUntil(target({}), 10, STAGGER) == nil, "wrong")
	end,
	["low health alone does not open it under the stagger trigger"] = function()
		assert(FinisherRules.openUntil(target({ health = 1 }), 10, STAGGER) == nil, "wrong")
	end,
	["the low health trigger opens at the share and below"] = function()
		assert(FinisherRules.openUntil(target({ health = 25 }), 10, LOW) == math.huge, "wrong")
		assert(FinisherRules.openUntil(target({ health = 26 }), 10, LOW) == nil, "wrong")
	end,
	["never while defeated, going home or already being finished"] = function()
		for _, changes in { { mode = "defeated" }, { mode = "return" }, { finishing = true }, { health = 0 } } do
			local broken: any = table.clone(changes)
			broken.brokenUntil = 12
			assert(FinisherRules.openUntil(target(broken), 10, STAGGER) == nil, "wrong")
		end
	end,
	["reach is flat, with a height limit"] = function()
		assert(FinisherRules.inReach(6, 0, 0, 6, 4), "wrong")
		assert(not FinisherRules.inReach(5, 0, 5, 6, 4), "wrong")
		assert(not FinisherRules.inReach(1, 5, 0, 6, 4), "wrong")
	end,
}
