--!strict
-- Everything attacks can damage. Each system registers its models with its own damage function and keeps its own
-- health rules, so attacks need not know what they hit. The bookkeeping lives in TargetRegistry.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Damageable)
local TargetRegistry = require(script.Parent.TargetRegistry)

local DamageTargets = {}

export type Traits = TargetRegistry.Traits
export type Damage = (amount: number, attacker: Player, traits: Traits?) -> ()
export type Target = { model: Model, position: Vector3 }

local registry: TargetRegistry.Registry<Model, Player> = {}

-- Set both health attributes first: clients react to the tag, and must find them there
function DamageTargets.register(model: Model, damage: Damage)
	assert(
		model:GetAttribute(Config.healthAttribute) and model:GetAttribute(Config.maxHealthAttribute),
		`{model:GetFullName()} needs its health attributes before it is registered`
	)
	if not TargetRegistry.add(registry, model, damage) then
		warn(`{model:GetFullName()} is already a damage target`)
		return
	end
	CollectionService:AddTag(model, Config.tag)
end

-- Does nothing if the model is not registered
function DamageTargets.unregister(model: Model)
	if TargetRegistry.remove(registry, model) then
		CollectionService:RemoveTag(model, Config.tag)
	end
end

-- The targets that can be hit right now
function DamageTargets.getTargets(): { Target }
	local targets = {}
	for model in registry do
		local root = model.PrimaryPart
		if root and model:IsDescendantOf(Workspace) then
			table.insert(targets, { model = model, position = root.Position })
		end
	end
	return targets
end

function DamageTargets.damage(model: Model, amount: number, attacker: Player, traits: Traits?)
	TargetRegistry.damage(registry, model, amount, attacker, traits)
end

return DamageTargets
