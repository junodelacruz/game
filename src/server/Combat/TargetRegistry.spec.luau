--!strict
local TargetRegistry = require("./TargetRegistry")

local function ignore(_amount: number, _attacker: string) end

return {
	["damages only the given target, with the amount and attacker"] = function()
		local registry: TargetRegistry.Registry<string, string> = {}
		local hits: { string } = {}
		for _, name in { "a", "b" } do
			TargetRegistry.add(registry, name, function(amount: number, attacker: string)
				table.insert(hits, `{name} {amount} {attacker}`)
			end)
		end
		TargetRegistry.damage(registry, "b", 20, "player")
		assert(#hits == 1 and hits[1] == "b 20 player", "expected one hit on b")
	end,
	["the first owner keeps a target"] = function()
		local registry: TargetRegistry.Registry<string, string> = {}
		local hits = 0
		assert(
			TargetRegistry.add(registry, "a", function()
				hits += 1
			end),
			"expected it to register"
		)
		assert(not TargetRegistry.add(registry, "a", ignore), "expected a refusal")
		TargetRegistry.damage(registry, "a", 20, "player")
		assert(hits == 1, "expected the first function to be called")
	end,
	["a removed target takes nothing and can register again"] = function()
		local registry: TargetRegistry.Registry<string, string> = {}
		local hits = 0
		TargetRegistry.add(registry, "a", function()
			hits += 1
		end)
		assert(TargetRegistry.remove(registry, "a"), "expected a removal")
		assert(not TargetRegistry.remove(registry, "a"), "already removed")
		TargetRegistry.damage(registry, "a", 20, "player")
		assert(hits == 0, "expected no hit")
		assert(TargetRegistry.add(registry, "a", ignore), "expected it to register again")
	end,
}
