--!strict
-- Holds the health of every tagged training dummy and publishes it on the model. The rules live in DummyState.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.TrainingDummy)
local DummyState = require(script.Parent.DummyState)

local DummyService = {}

export type Target = { model: Model, position: Vector3 }

local states: { [Model]: DummyState.State } = {}

local function publish(model: Model, state: DummyState.State)
	states[model] = state
	model:SetAttribute(Config.healthAttribute, state.health)
end

local function add(instance: Instance)
	if not instance:IsA("Model") then
		warn(`{instance:GetFullName()} is tagged {Config.tag} but is not a Model`)
		return
	end
	instance:SetAttribute(Config.maxHealthAttribute, Config.maxHealth)
	publish(instance, DummyState.new(Config))
end

-- The dummies that can be hit right now
function DummyService.getTargets(): { Target }
	local targets = {}
	for model in states do
		local root = model.PrimaryPart
		if root and model:IsDescendantOf(Workspace) then
			table.insert(targets, { model = model, position = root.Position })
		end
	end
	return targets
end

function DummyService.damage(model: Model, amount: number)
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

function DummyService.start()
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(function(instance)
		states[instance :: Model] = nil
	end)
	for _, instance in CollectionService:GetTagged(Config.tag) do
		add(instance)
	end
end

return DummyService
