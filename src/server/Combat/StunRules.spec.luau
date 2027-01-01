local StunRules = require("./StunRules")

return {
	["a stun lasts until its end"] = function()
		assert(StunRules.isStunned(5, 4.9), "free too soon")
		assert(not StunRules.isStunned(5, 5), "still stunned")
		assert(not StunRules.isStunned(nil, 0), "stunned out of nothing")
	end,

	["the first heavy hit stuns for the duration"] = function()
		assert(StunRules.heavy(nil, 10, 0.8, 2) == 10.8, "no stun")
	end,

	["a heavy hit during a stun neither restarts nor extends it"] = function()
		assert(StunRules.heavy(10.8, 10.5, 0.8, 2) == nil, "restarted")
	end,

	["no heavy stun until the immunity after a stun is over"] = function()
		assert(StunRules.heavy(11, 12.9, 0.5, 2) == nil, "chained")
		assert(StunRules.heavy(11, 13, 0.5, 2) == 13.5, "immune for too long")
	end,

	["heavy hits on every frame stun only a small share of the time"] = function()
		local untilTime: number? = nil
		local stunned = 0
		for tick = 0, 999 do
			local now = tick * 0.1
			untilTime = StunRules.heavy(untilTime, now, 0.8, 2) or untilTime
			if StunRules.isStunned(untilTime, now) then
				stunned += 1
			end
		end
		assert(stunned < 350, `stunned {stunned} of 1000`)
	end,

	["an earned stun ignores immunity and keeps the longer end"] = function()
		assert(StunRules.earned(10.8, 11, 1.2) == 12.2, "refused")
		assert(StunRules.earned(13, 11, 0.8) == 13, "cut short")
		assert(StunRules.earned(nil, 11, 0.8) == 11.8, "wrong end")
	end,
}
