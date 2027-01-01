--!strict
local AttackConfig = require("../../shared/Config/Attack")
local GuardConfig = require("../../shared/Config/Guard")
local StunConfig = require("../../shared/Config/Stun")
local Swordsman = require("../../shared/Config/Enemies/Swordsman")
local StaggerMeter = require("./StaggerMeter")

local RULES: StaggerMeter.Rules = {
	max = 100,
	hitCost = 2,
	blockCost = 1.5,
	parryRelief = 25,
	parriedFill = 45,
	drain = 20,
	drainDelay = 1,
	stunTime = 0.8,
}

local function near(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-9, `{actual}, expected {expected}`)
end

local function taken(damage: number): StaggerMeter.State
	local state = StaggerMeter.hit(StaggerMeter.new(0), damage, 0, false, RULES)
	return state
end

return {
	["it starts empty"] = function()
		assert(StaggerMeter.new(5).value == 0, "not empty")
	end,
	["blows taken and blocked both fill it"] = function()
		near(taken(10).value, 20)
		local state, full = StaggerMeter.blocked(taken(10), 10, 0, false, RULES)
		near(state.value, 35)
		assert(not full and state.brokenAt == nil, "broken too soon")
	end,
	["it drains once left alone, down to empty"] = function()
		local state = taken(30)
		near(StaggerMeter.advance(state, 1, RULES).value, 60)
		near(StaggerMeter.advance(state, 2, RULES).value, 40)
		near(StaggerMeter.advance(state, 60, RULES).value, 0)
		-- The same in small steps
		for step = 1, 20 do
			state = StaggerMeter.advance(state, step / 10, RULES)
		end
		near(state.value, 40)
	end,
	["full, it stuns and empties"] = function()
		local state, full = StaggerMeter.hit(taken(30), 20, 0.5, false, RULES)
		assert(full and state.value == 0 and state.brokenAt == nil, "no stun, or a broken guard")
	end,
	["while immune it stops short of full, and the next blow after stuns"] = function()
		local state, full = StaggerMeter.hit(taken(40), 40, 0, true, RULES)
		assert(not full, "stunned while immune")
		near(state.value, 99)
		local _, after = StaggerMeter.hit(state, 1, 0.5, false, RULES)
		assert(after, "the stun was lost")
	end,
	["the blocked blow that fills it breaks the guard for a while"] = function()
		local state, full = StaggerMeter.blocked(taken(40), 20, 2, false, RULES)
		assert(not full, "it should have drained")
		state, full = StaggerMeter.blocked(state, 30, 2, false, RULES)
		assert(full and state.value == 0 and state.brokenAt == 2, "not broken")
		assert(not StaggerMeter.canGuard(state, 4.9, 3), "up during the cooldown")
		assert(StaggerMeter.canGuard(state, 5, 3), "not up after it")
		local held, again = StaggerMeter.blocked(taken(40), 30, 0, true, RULES)
		assert(not again and held.brokenAt == nil, "broken while immune")
	end,
	["a guard breaking blow empties it whatever it holds"] = function()
		local state = StaggerMeter.broken(taken(10), 0.5, RULES)
		assert(state.value == 0 and state.brokenAt == 0.5, "not broken")
	end,
	["a parry takes some off, down to empty"] = function()
		near(StaggerMeter.parried(taken(30), 0, RULES).value, 35)
		near(StaggerMeter.parried(taken(5), 0, RULES).value, 0)
	end,
	["config: being parried or fully charged fills much more than a hit or a block, without filling it at once"] = function()
		local player, enemy = GuardConfig.stagger, Swordsman.stagger :: StaggerMeter.Rules
		local slash = Swordsman.attacks[1].damage
		assert(player.parriedFill >= 1.5 * slash * math.max(player.hitCost, player.blockCost), "parried: too little")
		assert(enemy.parriedFill >= 1.5 * 20 * math.max(enemy.hitCost, enemy.blockCost), "parried: too little")
		local charged = enemy.chargedFill :: number
		assert(charged > AttackConfig.charge.damage * enemy.hitCost, "a full charge adds no more than its damage")
		assert(player.parriedFill < player.max and enemy.parriedFill < enemy.max and charged < enemy.max, "at once")
	end,
	["an earlier time changes nothing"] = function()
		local state = StaggerMeter.advance(taken(10), 5, RULES)
		assert(StaggerMeter.advance(state, 4, RULES) == state, "time ran backwards")
	end,
	["config: one combo of the swordsman's does not fill the player's meter, a blow more soon after does"] = function()
		local rules = GuardConfig.stagger
		local state = StaggerMeter.new(0)
		local full = false
		for index, attack in { 1, 2, 3 } do
			state, full = StaggerMeter.hit(state, Swordsman.attacks[attack].damage, index * 0.75, false, rules)
			assert(not full, "one combo fills it")
		end
		state, full = StaggerMeter.hit(state, Swordsman.attacks[3].damage, 3, false, rules)
		assert(full, "a heavy blow right after does not fill it")
	end,
	["config: one player combo does not fill the swordsman's meter, a second does"] = function()
		local rules = Swordsman.stagger :: StaggerMeter.Rules
		local state = StaggerMeter.new(0)
		local full = false
		for index, damage in { 20, 20, 20, 35 } do
			state, full = StaggerMeter.hit(state, damage, index * 0.55, false, rules)
			assert(not full, "one combo fills it")
		end
		for index, damage in { 20, 20, 20, 35 } do
			if not full then
				state, full = StaggerMeter.hit(state, damage, 3 + index * 0.55, false, rules)
			end
		end
		assert(full, "a second combo does not fill it")
	end,
	["config: the player's client shows a full meter's stun at its length"] = function()
		assert(GuardConfig.stagger.stunTime == StunConfig.heavyHit, "GuardInput uses heavyHit for StunnedAt")
		assert(GuardConfig.stagger.stunTime <= GuardConfig.stagger.breakCooldown, "the guard goes up in its own stun")
	end,
}
