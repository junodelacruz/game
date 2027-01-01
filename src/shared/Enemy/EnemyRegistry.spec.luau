--!strict
-- Reads the Enemies folder, so unlike the modules it tests this spec only runs under Lune
local fs = require("@lune/fs")

local Config = require("../Config/Enemy")
local DodgeConfig = require("../Config/Dodge")
local GuardConfig = require("../Config/Guard")
local AttackConfig = require("../Config/Attack")
local AttackKinds = require("./AttackKinds")
local EnemyRegistry = require("./EnemyRegistry")
local EnemyValidator = require("./EnemyValidator")

return {
	["registered enemies: all valid"] = function()
		local errors = EnemyValidator.validate(EnemyRegistry.definitions :: { any })
		assert(#errors == 0, table.concat(errors, "\n"))
	end,
	["registered enemies: gone from view before they respawn"] = function()
		for _, definition in EnemyRegistry.definitions do
			assert(
				definition.respawnDelay > Config.defeatedVisibleTime,
				`{definition.id}: respawns while still visible`
			)
		end
	end,
	["registered enemies: a follow-up hits late enough to be answered by itself (issue #161)"] = function()
		for _, definition in EnemyRegistry.definitions do
			local swing = definition.swing
			local follow = swing.followUp
			local gap = follow.link + (swing.lead or 0) + follow.windUp
			-- A parry can cut it, a second press can parry, and the player gets no more than one hit in between
			assert(follow.link + follow.windUp > DodgeConfig.lateWait + GuardConfig.parryLate, "follows up too fast")
			assert(gap >= GuardConfig.rearmTime, `{definition.id}: the guard cannot parry both`)
			local hits = AttackConfig.combo.hits
			local second = hits[1].chainAt + hits[2].hitTime
			assert(gap < second, `{definition.id}: two player hits fit between the hits of a combo`)
		end
	end,
	["registered enemies: the combo switch leaves single swings (issues #141 and #161)"] = function()
		for _, definition in EnemyRegistry.definitions do
			for _, varied in { true, false } do
				local off = AttackKinds.definitionFor(definition, {
					variedAttacks = varied,
					comboAttacks = false,
					counterAttacks = false,
				})
				assert(#off.combos > 0, `{definition.id}: nothing left to swing`)
				for _, combo in off.combos do
					assert(#combo == 1, `{definition.id}: has a follow-up`)
				end
				assert(off.swing.counter == nil, `{definition.id}: still counters`)
			end
		end
	end,
	["registered enemies: a counter warns long enough and lands before a third hit (issue #161)"] = function()
		for _, definition in EnemyRegistry.definitions do
			local counter = definition.swing.counter
			if counter then
				local warning = (definition.swing.lead or 0) + counter.windUp
				local hits = AttackConfig.combo.hits
				local third = hits[1].chainAt + hits[2].chainAt + hits[3].hitTime - hits[1].hitTime
				assert(warning >= 0.4, `{definition.id}: the counter warns too briefly`)
				assert(warning + Config.updateInterval < third, `{definition.id}: the counter is too slow`)
			end
		end
	end,
	["registered enemies: every varied attack warns long enough and can be told apart (issue #154)"] = function()
		for _, definition in EnemyRegistry.definitions do
			local lead = definition.swing.lead or 0
			for _, combo in definition.variedCombos or {} do
				for _, index in combo do
					local attack = definition.attacks[index]
					assert(lead + attack.windUp >= 0.4, `{definition.id}: attack {index} warns too briefly`)
					if attack.kind then
						assert(not attack.flinchable, `{definition.id}: attack {index} can be flinched away`)
					end
					local follows = attack.catchRange ~= nil and attack.catchTime ~= nil
					assert(follows == (attack.kind == "undodgeable"), `{definition.id}: attack {index} catch`)
				end
			end
		end
	end,
	["registered enemies: each added attack has its own clip, at about its own speed (issue #154)"] = function()
		for _, definition in EnemyRegistry.definitions do
			local normal: { [number]: boolean } = {}
			for _, combo in definition.combos do
				for _, index in combo do
					normal[index] = true
				end
			end
			local used: { [string]: boolean } = {}
			for index, attack in definition.attacks do
				if not normal[index] then
					assert(not used[attack.clip], `{definition.id}: attack {index} reuses a clip`)
					local off = math.abs(attack.hitTime - attack.windUp)
					assert(off <= 1 / 30, `{definition.id}: attack {index} hits {off} s from its windUp`)
				end
				used[attack.clip] = true
			end
		end
	end,
	["registered enemies: every slash an attack names is in AttackVfx (issue #154)"] = function()
		-- Read as text: the config uses Roblox types, which Lune does not have
		local config = fs.readFile("src/shared/Config/AttackVfx.luau")
		local named = assert(string.match(config, "named = (%b{})"), "AttackVfx has no named shapes")
		for _, definition in EnemyRegistry.definitions do
			for index, attack in definition.attacks do
				if attack.slash then
					local found = string.find(named, "%f[%w]" .. attack.slash .. " = {")
					assert(found, `{definition.id}: attack {index} names no slash "{attack.slash}"`)
				end
			end
		end
	end,
	["the red sweep's hit flash is pushed the way its slash goes (issue #154)"] = function()
		local config = fs.readFile("src/shared/Config/AttackVfx.luau")
		local sweep = assert(string.match(config, "sweepLeft = (%b{})"), "no sweepLeft shape")
		local from = assert(tonumber(string.match(sweep, "from = (%-?[%d.]+)")), "no from")
		local to = assert(tonumber(string.match(sweep, "to = (%-?[%d.]+)")), "no to")
		local x = assert(tonumber(string.match(sweep, "push = Vector3%.new%((%-?[%d.]+)")), "no push")
		assert(from > to and x < 0, "the slash goes right to left, so the push must too")
	end,
	["registered enemies: the switch leaves only normal attacks (issue #154)"] = function()
		for _, definition in EnemyRegistry.definitions do
			for _, combo in definition.combos do
				for _, index in combo do
					assert(definition.attacks[index].kind == nil, `{definition.id}: a special attack is always on`)
				end
			end
		end
	end,
	["registered enemies: a catching attack follows until its damage shows (issue #154)"] = function()
		local shows = DodgeConfig.lateWait + GuardConfig.parryLate
		for _, definition in EnemyRegistry.definitions do
			for index, attack in definition.attacks do
				if attack.catchRange then
					local follow = attack.catchFollow or 0
					assert(math.abs(follow - shows) < 1e-9, `{definition.id}: attack {index} follows {follow} s`)
					assert(follow < attack.recovery, `{definition.id}: attack {index} follows past its recovery`)
				end
			end
		end
	end,
	["Config/Enemies: every file is registered under its file name"] = function()
		local files = fs.readDir("src/shared/Config/Enemies")
		for _, file in files do
			local id = string.match(file, "^(.+)%.luau$")
			assert(id, `{file}: only enemy .luau files belong in Config/Enemies`)
			assert(EnemyRegistry.get(id), `{file}: add it to EnemyRegistry, with id = "{id}"`)
		end
		assert(#files == #EnemyRegistry.definitions, "EnemyRegistry has an entry without its own file")
	end,
	["get: unknown id returns nil"] = function()
		assert(EnemyRegistry.get("Nobody") == nil, "expected nil")
	end,
}
