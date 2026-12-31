--!strict
local EnemyValidator = require("./EnemyValidator")

-- A fresh valid definition each time, so a test can break one thing in it
local function valid(): { [string]: any }
	return {
		id = "Tester",
		maxHealth = 100,
		speed = 17,
		leashDistance = 60,
		respawnDelay = 10,
		sight = { range = 35, halfAngle = 60, closeRange = 10 },
		swing = {
			startDistance = 6,
			holdMax = 0.35,
			pause = { min = 0.4, max = 1 },
			lockTime = 0.2,
			lungeTime = 0.3,
			strikeTime = 0.1,
			stopDistance = 4,
			followUp = { link = 0.05, windUp = 0.3, holdMax = 0.05, lunge = 5 },
		},
		combos = { { 1 }, { 1, 1 } },
		attacks = {
			{
				clip = "rbxassetid://3",
				effect = 1,
				hitTime = 0.3,
				windUp = 0.6,
				recovery = 0.5,
				damage = 15,
				hit = { range = 7, halfAngle = 50, maxHeight = 4 },
				lunge = 8,
				flinchable = true,
			},
		},
		flinch = { duration = 0.3, immunity = 2 },
		animations = { idle = "rbxassetid://1", run = "rbxassetid://2" },
	}
end

local function expectErrors(definitions: { unknown }, expected: { string })
	local actual = table.concat(EnemyValidator.validate(definitions), "\n")
	local wanted = table.concat(expected, "\n")
	assert(actual == wanted, `expected:\n{wanted}\ngot:\n{actual}`)
end

-- A valid definition after one change, and the problems it must have
local function expectBroken(change: (enemy: { [string]: any }) -> (), expected: { string })
	local enemy = valid()
	change(enemy)
	expectErrors({ enemy }, expected)
end

return {
	["valid: no errors"] = function()
		expectErrors({ valid() }, {})
	end,
	["a follow-up and a counter are normal attacks it has"] = function()
		expectBroken(function(enemy)
			enemy.attacks[2] = table.clone(enemy.attacks[1])
			enemy.attacks[2].kind = "unblockable"
			enemy.combos = { { 2 }, { 1, 2 } }
			enemy.swing.counter = { attack = 2, windUp = 0.4, window = 1 }
		end, {
			`Enemy "Tester": "combos[2]" follows up with a special attack`,
			`Enemy "Tester": "swing.counter.attack" is a special attack`,
		})
		expectBroken(function(enemy)
			enemy.swing.counter = { attack = 3, windUp = 0.4, window = 1 }
		end, { `Enemy "Tester": "swing.counter.attack" names an attack it does not have` })
	end,
	["kinds, varied combos and shared clips are checked"] = function()
		expectBroken(function(enemy)
			enemy.attacks[1].kind = "red"
		end, { 'Enemy "Tester": "attacks[1].kind" must be "unblockable" or "undodgeable"' })
		expectBroken(function(enemy)
			enemy.variedCombos = { { 2 } }
		end, { 'Enemy "Tester": "variedCombos[1]" names an attack it does not have' })
		expectBroken(function(enemy)
			local copy = table.clone(enemy.attacks[1])
			copy.effect = 2
			enemy.attacks[2] = copy
		end, { 'Enemy "Tester": "attacks[2]" shares a clip but not its effect' })
	end,
	["combos: must be lists of attacks the type has"] = function()
		for _, combos in { {}, { {} }, { { 1.5 } }, { 1 } } :: { any } do
			expectBroken(function(enemy)
				enemy.combos = combos
			end, { 'Enemy "Tester": "combos" must be a list of lists of attack numbers' })
		end
		expectBroken(function(enemy)
			enemy.combos = { { 1 }, { 1, 2 } }
		end, { 'Enemy "Tester": "combos[2]" names an attack it does not have' })
	end,
	["missing: id is reported by position"] = function()
		expectBroken(function(enemy)
			enemy.id = nil
		end, { 'Enemy #1: missing "id"' })
	end,
	["missing: every field is required, nested ones too"] = function()
		local function checkEach(path: { string }, prefix: string)
			local function follow(enemy: any): any
				for _, key in path do
					enemy = enemy[key]
				end
				return enemy
			end
			for key, value in follow(valid()) do
				if key ~= "id" and type(key) == "string" then
					expectBroken(function(enemy)
						follow(enemy)[key] = nil
					end, { `Enemy "Tester": missing "{prefix}{key}"` })
				end
				if type(value) == "table" then
					local deeper = table.clone(path)
					table.insert(deeper, key)
					local name = if type(key) == "number"
						then `{string.sub(prefix, 1, -2)}[{key}].`
						else `{prefix}{key}.`
					checkEach(deeper, name)
				end
			end
		end
		checkEach({}, "")
	end,
	["unknown: typos are reported at every level"] = function()
		expectBroken(function(enemy)
			enemy.sped = 5
			enemy.attacks[1].hit.angle = 5
		end, { 'Enemy "Tester": unknown field "sped"', 'Enemy "Tester": unknown field "attacks[1].hit.angle"' })
	end,
	["wrong types: reported instead of crashing"] = function()
		expectErrors({ "nope" }, { "Enemy #1: must be a table" })
		expectBroken(function(enemy)
			enemy.speed = "fast"
			enemy.sight = 35
			enemy.animations.idle = 111
		end, {
			'Enemy "Tester": "animations.idle" must be an asset id like "rbxassetid://123"',
			'Enemy "Tester": "sight" must be a table',
			'Enemy "Tester": "speed" must be a number above 0',
		})
	end,
	["numbers: zero, negative, NaN and infinite"] = function()
		for _, value in { 0, -1, 0 / 0, math.huge } do
			expectBroken(function(enemy)
				enemy.maxHealth = value
			end, { 'Enemy "Tester": "maxHealth" must be a number above 0' })
		end
		expectBroken(function(enemy)
			enemy.swing.holdMax = 0
			enemy.sight.closeRange = 0
		end, {})
	end,
	["angles: up to 180 each side"] = function()
		expectBroken(function(enemy)
			enemy.sight.halfAngle = 180
		end, {})
		expectBroken(function(enemy)
			enemy.sight.halfAngle = 181
		end, { 'Enemy "Tester": "sight.halfAngle" must be a number above 0, up to 180' })
	end,
	["limits: equal is fine"] = function()
		expectBroken(function(enemy)
			enemy.sight.closeRange = 35
			enemy.leashDistance = 35
			enemy.swing.startDistance = 7
			enemy.swing.lungeTime = 0.6
			enemy.swing.followUp.windUp = 0.6
		end, {})
	end,
	["limits: ranges and times that contradict each other"] = function()
		expectBroken(function(enemy)
			enemy.sight.closeRange = 36
			enemy.leashDistance = 34
			enemy.swing.pause.min = 2
			enemy.swing.startDistance = 7.1
			enemy.swing.lungeTime = 0.7
			enemy.swing.followUp.windUp = 0.7
		end, {
			'Enemy "Tester": "sight.closeRange" must not be more than "sight.range"',
			'Enemy "Tester": "sight.range" must not be more than "leashDistance"',
			'Enemy "Tester": "swing.pause.min" must not be more than "swing.pause.max"',
			'Enemy "Tester": "swing.startDistance" must not be more than "attacks[1].hit.range"',
			'Enemy "Tester": "swing.lungeTime" must not be more than "attacks[1].windUp"',
		})
	end,
	["attacks: at least one, and each a table with true or false for flinchable"] = function()
		expectBroken(function(enemy)
			enemy.attacks = {}
		end, { 'Enemy "Tester": "attacks" must not be empty' })
		expectBroken(function(enemy)
			enemy.attacks[1].flinchable = "no"
		end, { 'Enemy "Tester": "attacks[1].flinchable" must be true or false' })
	end,
	["flinch clip: may be left out, but not wrong"] = function()
		expectBroken(function(enemy)
			enemy.animations.flinch = "rbxassetid://4"
		end, {})
		expectBroken(function(enemy)
			enemy.animations.flinch = "nope"
		end, { 'Enemy "Tester": "animations.flinch" must be an asset id like "rbxassetid://123"' })
	end,
	["id: duplicates are reported"] = function()
		expectErrors({ valid(), valid() }, { 'Enemy "Tester": duplicate id' })
	end,
}
