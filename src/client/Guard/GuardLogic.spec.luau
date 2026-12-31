--!strict
local GuardLogic = require("./GuardLogic")

local function input(change: { [string]: unknown }?): GuardLogic.Input
	local values: { [string]: unknown } = {
		inCombat = true,
		alive = true,
		drawn = true,
		inHand = true,
		grounded = true,
		seated = false,
		typing = false,
		broken = false,
		talking = false,
	}
	for name, value in change or {} do
		values[name] = value
	end
	return values :: any
end

return {
	["guarding needs combat, life, the sword in hand and both feet on the ground"] = function()
		assert(GuardLogic.canGuard(input()), "refused")
		local refused: { [string]: boolean } = {
			inCombat = false,
			alive = false,
			drawn = false,
			inHand = false,
			grounded = false,
			seated = true,
			typing = true,
			talking = true,
			broken = true,
		}
		for name, value in refused do
			assert(not GuardLogic.canGuard(input({ [name] = value })), name)
		end
	end,
	["a held key keeps the guard up"] = function()
		assert(not GuardLogic.shouldLower(true, 10, 0.25, true), "lowered while held")
	end,
	["a released key lowers it after the minimum hold"] = function()
		assert(not GuardLogic.shouldLower(false, 0.1, 0.25, true), "a tap dropped at once")
		assert(GuardLogic.shouldLower(false, 0.25, 0.25, true), "still up")
	end,
	["it comes down at once when guarding is no longer possible"] = function()
		assert(GuardLogic.shouldLower(true, 0, 0.25, false), "still up")
	end,
	["a block or parry clip plays while the guard is up"] = function()
		assert(GuardLogic.keepsReaction(true, true, false), "cut")
	end,
	["it plays on after a tap, while the character stands free"] = function()
		assert(GuardLogic.keepsReaction(false, false, false), "cut")
	end,
	["an attack, roll or stagger takes it away"] = function()
		assert(not GuardLogic.keepsReaction(false, true, false), "kept")
	end,
	["moving off takes it away, so the legs do not freeze"] = function()
		assert(not GuardLogic.keepsReaction(false, false, true), "kept")
	end,
}
