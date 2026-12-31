--!strict
-- Follows everything attacks can damage, on this client. Targets come and go: they are defeated, replaced by a new
-- copy, and stream in and out. This is the one place that handles that, for the health bar and for the hit effects.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Damageable)
local TargetHealthLogic = require(script.Parent.TargetHealthLogic)

local TargetWatch = {}

export type Watcher = {
	healthChanged: (damage: number) -> (), -- damage is 0 for a refill
	gone: (() -> ())?,
}

-- Returns the function that stops it
local function watchHealth(model: Instance, root: BasePart, watcher: Watcher): () -> ()
	local last = model:GetAttribute(Config.healthAttribute)
	local function check()
		local health = model:GetAttribute(Config.healthAttribute)
		if health ~= last then
			local damage = TargetHealthLogic.damage(last, health)
			last = health
			watcher.healthChanged(damage)
		end
	end
	local connection = model:GetAttributeChangedSignal(Config.healthAttribute):Connect(check)

	return function()
		connection:Disconnect()
		-- The last hit can arrive together with the loss of the tag, and must still show
		if root:IsDescendantOf(Workspace) then
			check()
		end
		if watcher.gone then
			watcher.gone()
		end
	end
end

-- Calls appear for every target there is and will be, each time its root part is there. The watcher it returns is
-- told about the target's health until the target or its root part is gone. appear must not yield.
function TargetWatch.observe(appear: (model: Instance, root: BasePart) -> Watcher)
	local stops: { [Instance]: () -> () } = {}

	local function add(model: Instance)
		-- Signals can run late: it may be watched already, or gone again
		if stops[model] or not CollectionService:HasTag(model, Config.tag) or not model:IsDescendantOf(game) then
			return
		end

		local current: Instance? = nil
		local stopHealth: (() -> ())? = nil
		local function follow(root: Instance?)
			if root == current then
				return
			end
			current = root
			if stopHealth then
				stopHealth()
				stopHealth = nil
			end
			if root and root:IsA("BasePart") then
				stopHealth = watchHealth(model, root, appear(model, root))
			end
		end

		-- With streaming, the parts can arrive after the model and leave before it. Listening instead of
		-- WaitForChild leaves no thread waiting for a part that never comes.
		local function update()
			follow(model:FindFirstChild("HumanoidRootPart"))
		end
		local added = model.ChildAdded:Connect(update)
		local removed = model.ChildRemoved:Connect(update)
		stops[model] = function()
			added:Disconnect()
			removed:Disconnect()
			follow(nil)
		end
		update()
	end

	-- Also runs when the model is destroyed or streams out
	local function remove(model: Instance)
		local stop = stops[model]
		if stop then
			stops[model] = nil
			stop()
		end
	end

	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(remove)
	for _, model in CollectionService:GetTagged(Config.tag) do
		add(model)
	end
end

return TargetWatch
