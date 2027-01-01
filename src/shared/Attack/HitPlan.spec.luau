--!strict
local fs = require("@lune/fs")

local AttackConfig = require("../Config/Attack")
local HitPlan = require("./HitPlan")

local HITS = { { damage = 20 }, { damage = 30 } }

local function close(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

return {
	["the hits split the whole attack's damage in their proportion"] = function()
		assert(HitPlan.totalDamage(HITS) == 50, "total")
		assert(HitPlan.damage(HITS, 1, 50) == 20 and HitPlan.damage(HITS, 2, 50) == 30, "a full attack")
		assert(close(HitPlan.damage(HITS, 1, 20), 8) and close(HitPlan.damage(HITS, 2, 20), 12), "a weaker one")
		assert(close(HitPlan.share(HITS, 1) + HitPlan.share(HITS, 2), 1), "shares")
	end,
	["a heavy hit, marked or by its damage, stuns unless charged"] = function()
		assert(HitPlan.stuns(35, 35, nil, false), "at the threshold")
		assert(not HitPlan.stuns(20, 35, nil, false), "a light hit")
		assert(HitPlan.stuns(15, 35, true, false), "a marked hit")
		assert(not HitPlan.stuns(50, 35, true, true), "a full charge")
	end,
	["config: the charged hits are a full charge, and the dash keeps its 35"] = function()
		assert(HitPlan.totalDamage(AttackConfig.charge.release.hits) == AttackConfig.charge.damage, "charge")
		assert(HitPlan.totalDamage(AttackConfig.dash.hits) == 35, "dash")
	end,
	["config: each attack's hits come in order, in the swing, and moving cannot cut the last"] = function()
		for name, attack in { release = AttackConfig.charge.release, dash = AttackConfig.dash } :: { [string]: any } do
			assert(attack.hitTime == attack.hits[1].time, `{name}: hitTime is not the first hit`)
			local previous = 0
			for _, hit in attack.hits do
				assert(hit.time > previous and hit.time < attack.recoverAt, `{name}: hit out of order`)
				previous = hit.time
			end
			assert(attack.recoverAt <= attack.duration, `{name}: recovers after it ends`)
			local last = attack.step[1]
			for _, key in attack.step do
				assert(key.distance >= last.distance and key.time >= last.time, `{name}: the step goes back`)
				last = key
			end
			assert(last.time <= attack.recoverAt, `{name}: the step is cut short`)
		end
	end,
	["config: only the dash's spin hits all around"] = function()
		local hits = AttackConfig.dash.hits
		assert(hits[1].halfAngle < 180 and hits[2].halfAngle == 180, "dash angles")
	end,
	["config: every slash the player's hits name is in AttackVfx, and thrusts do not fall back to the combo's (issue #216)"] = function()
		-- Read as text: the config uses Roblox types, which Lune does not have
		local vfx = fs.readFile("src/shared/Config/AttackVfx.luau")
		local named = assert(string.match(vfx, "named = (%b{})"), "AttackVfx has no named shapes")
		local thrust = assert(string.match(named, "%f[%w]thrust = (%b{})"), "no thrust shape")
		assert(string.find(thrust, 'kind = "thrust"', 1, true), "the thrust is not one")
		for name, attack in { release = AttackConfig.charge.release, dash = AttackConfig.dash } :: { [string]: any } do
			for index, hit in attack.hits do
				if hit.slash then
					assert(
						string.find(named, "%f[%w]" .. hit.slash .. " = {"),
						`{name} hit {index}: no slash {hit.slash}`
					)
				end
			end
		end
		assert((AttackConfig.charge.release.hits[2] :: any).slash == "thrust", "the release's second hit is a thrust")
	end,
}
