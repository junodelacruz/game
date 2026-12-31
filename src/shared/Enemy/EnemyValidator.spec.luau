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
		attack = {
			startDistance = 6,
			hit = { range = 7, halfAngle = 50, maxHeight = 4 },
			windUp = 0.6,
			duration = 1.1,
			pause = 1,
			damage = 15,
		},
		animations = {
			idle = "rbxassetid://1",
			run = "rbxassetid://2",
			attack = { clip = "rbxassetid://3", hitTime = 0.3 },
		},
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
				if key ~= "id" then
					expectBroken(function(enemy)
						follow(enemy)[key] = nil
					end, { `Enemy "Tester": missing "{prefix}{key}"` })
				end
				if type(value) == "table" then
					local deeper = table.clone(path)
					table.insert(deeper, key)
					checkEach(deeper, `{prefix}{key}.`)
				end
			end
		end
		checkEach({}, "")
	end,
	["unknown: typos are reported at every level"] = function()
		expectBroken(function(enemy)
			enemy.sped = 5
			enemy.attack.hit.angle = 5
		end, { 'Enemy "Tester": unknown field "sped"', 'Enemy "Tester": unknown field "attack.hit.angle"' })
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
			enemy.attack.pause = 0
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
			enemy.attack.startDistance = 7
			enemy.attack.windUp = 1.1
		end, {})
	end,
	["limits: ranges and times that contradict each other"] = function()
		expectBroken(function(enemy)
			enemy.sight.closeRange = 36
			enemy.leashDistance = 34
			enemy.attack.startDistance = 7.1
			enemy.attack.windUp = 1.2
		end, {
			'Enemy "Tester": "sight.closeRange" must not be more than "sight.range"',
			'Enemy "Tester": "sight.range" must not be more than "leashDistance"',
			'Enemy "Tester": "attack.startDistance" must not be more than "attack.hit.range"',
			'Enemy "Tester": "attack.windUp" must not be more than "attack.duration"',
		})
	end,
	["id: duplicates are reported"] = function()
		expectErrors({ valid(), valid() }, { 'Enemy "Tester": duplicate id' })
	end,
}
