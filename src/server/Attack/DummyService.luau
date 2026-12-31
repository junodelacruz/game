--!strict
-- Holds the health of every tagged training dummy, publishes it on the model and registers it with DamageTargets.
-- The rules live in DummyState.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.TrainingDummy)
local DamageableConfig = require(ReplicatedStorage.Shared.Config.Damageable)
local DamageTargets = require(script.Parent.Parent.Combat.DamageTargets)
local DummyState = require(script.Parent.DummyState)

local DummyService = {}

local states: { [Model]: DummyState.State } = {}

local function publish(model: Model, state: DummyState.State)
	states[model] = state
	model:SetAttribute(DamageableConfig.healthAttribute, state.health)
	-- The client still reads the old DummyHealth attributes. Remove them once it reads TargetHealth (issue #51).
	model:SetAttribute(Config.healthAttribute, state.health)
end

local function damage(model: Model, amount: number)
	local previous = states[model]
	if not previous then
		return
	end
	local state = DummyState.damage(previous, amount, Config)
	if state == previous then
		return
	end
	publish(model, state)
	task.delay(state.refillDelay :: number, function()
		local current = states[model]
		if current then
			local refilled = DummyState.refill(current, state, Config)
			if refilled ~= current then
				publish(model, refilled)
			end
		end
	end)
end

local function add(instance: Instance)
	if not instance:IsA("Model") then
		warn(`{instance:GetFullName()} is tagged {Config.tag} but is not a Model`)
		return
	end
	instance:SetAttribute(DamageableConfig.maxHealthAttribute, Config.maxHealth)
	instance:SetAttribute(Config.maxHealthAttribute, Config.maxHealth)
	publish(instance, DummyState.new(Config))
	DamageTargets.register(instance, function(amount)
		damage(instance, amount)
	end)
end

function DummyService.start()
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(function(instance)
		states[instance :: Model] = nil
		DamageTargets.unregister(instance :: Model)
	end)
	for _, instance in CollectionService:GetTagged(Config.tag) do
		add(instance)
	end
end

return DummyService
