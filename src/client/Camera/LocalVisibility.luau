--!strict
-- Hides or fades things on this client only, and puts back what it changed.
--
-- Callers do not hide and show. Each names a layer and says what is in it right now; whatever is in no layer
-- is restored. So nothing can stay hidden because an event was missed.
-- A root is a character Model (everything in it, with name tags and effects) or a single part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local GlideLogic = require(script.Parent.GlideLogic)

local LocalVisibility = {}

type Layer = {
	roots: { [Instance]: boolean },
	transparency: number,
	instant: boolean, -- change at once instead of fading
}

-- One property that was changed on one instance
type Entry = { property: string, original: any, written: any }

type Target = {
	entries: { [Instance]: Entry },
	amount: number, -- transparency right now
	instant: boolean,
	connections: { RBXScriptConnection },
}

local layers: { [string]: Layer } = {}
local targets: { [Instance]: Target } = {}
-- Every instance belongs to one target at most, or two would each take the other's change for the original
local claimed: { [Instance]: boolean } = {}

-- Which property hides this instance, if it is something that can be seen
local function hidingProperty(instance: Instance): string?
	if instance:IsA("BasePart") or instance:IsA("Decal") then
		-- Made for this: never replicated, and combined with the real Transparency
		return "LocalTransparencyModifier"
	elseif instance:IsA("Humanoid") then
		return "DisplayDistanceType" -- the name and health above the head
	elseif instance:IsA("ForceField") then
		return "Visible"
	elseif
		instance:IsA("LayerCollector")
		or instance:IsA("ParticleEmitter")
		or instance:IsA("Trail")
		or instance:IsA("Beam")
		or instance:IsA("Light")
		or instance:IsA("Highlight")
		or instance:IsA("Fire")
		or instance:IsA("Smoke")
		or instance:IsA("Sparkles")
	then
		return "Enabled"
	end
	return nil
end

local function hiddenValue(entry: Entry, amount: number): any
	if amount <= 0 then
		return entry.original
	elseif entry.property == "LocalTransparencyModifier" then
		return math.max(entry.original, amount)
	elseif entry.property == "DisplayDistanceType" then
		return Enum.HumanoidDisplayDistanceType.None
	end
	return false
end

local function apply(instance: Instance, entry: Entry, amount: number)
	local object = instance :: any
	-- Someone else changed it meanwhile, such as the server turning on an effect: restore to that instead
	local current = object[entry.property]
	if current ~= entry.written then
		entry.original = current
	end
	object[entry.property] = hiddenValue(entry, amount)
	-- Read back, because Roblox rounds numbers when storing them
	entry.written = object[entry.property]
end

local function add(target: Target, instance: Instance)
	local property = hidingProperty(instance)
	if not property or claimed[instance] then
		return
	end
	claimed[instance] = true
	local value = (instance :: any)[property]
	local entry: Entry = { property = property, original = value, written = value }
	target.entries[instance] = entry
	apply(instance, entry, target.amount)
end

local function remove(target: Target, instance: Instance)
	local entry = target.entries[instance]
	if entry then
		apply(instance, entry, 0)
		target.entries[instance] = nil
		claimed[instance] = nil
	end
end

local function newTarget(root: Instance): Target
	local target: Target = { entries = {}, amount = 0, instant = false, connections = {} }
	if root:IsA("Model") then
		for _, instance in root:GetDescendants() do
			add(target, instance)
		end
		-- Tools, armor and effects come and go
		table.insert(
			target.connections,
			root.DescendantAdded:Connect(function(instance)
				add(target, instance)
			end)
		)
		table.insert(
			target.connections,
			root.DescendantRemoving:Connect(function(instance)
				remove(target, instance)
			end)
		)
	else
		add(target, root)
		for _, child in root:GetChildren() do
			if child:IsA("Decal") or child:IsA("LayerCollector") then
				add(target, child)
			end
		end
	end
	return target
end

local function release(target: Target)
	for _, connection in target.connections do
		connection:Disconnect()
	end
	-- A copy, because remove changes the table
	for instance in table.clone(target.entries) do
		remove(target, instance)
	end
end

local function update(deltaTime: number)
	for _, layer in layers do
		for root in layer.roots do
			if not targets[root] then
				targets[root] = newTarget(root)
			end
		end
	end

	for root, target in targets do
		local goal = 0
		for _, layer in layers do
			if layer.roots[root] and layer.transparency > goal then
				goal = layer.transparency
				target.instant = layer.instant
			end
		end

		local step = if target.instant or Config.fadeTime <= 0 then 1 else deltaTime / Config.fadeTime
		target.amount = GlideLogic.moveToward(target.amount, goal, step)
		if target.amount == 0 and goal == 0 then
			release(target)
			targets[root] = nil
		else
			for instance, entry in target.entries do
				apply(instance, entry, target.amount)
			end
		end
	end
end

-- Replaces everything in the layer. An empty list restores it.
function LocalVisibility.set(name: string, roots: { Instance }, transparency: number, instant: boolean)
	local set: { [Instance]: boolean } = {}
	for _, root in roots do
		set[root] = true
	end
	layers[name] = { roots = set, transparency = transparency, instant = instant }
end

-- Whether this object, or part of it, is hidden or faded right now
function LocalVisibility.isHidden(instance: Instance): boolean
	for root, target in targets do
		if
			target.amount > 0
			and (root == instance or root:IsDescendantOf(instance) or instance:IsDescendantOf(root))
		then
			return true
		end
	end
	return false
end

function LocalVisibility.start()
	-- After the camera has decided what is in the way this frame
	RunService:BindToRenderStep("LocalVisibility", Enum.RenderPriority.Camera.Value + 4, update)
end

return LocalVisibility
