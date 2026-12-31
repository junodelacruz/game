--!strict
-- Reads what RigCheck needs to know from a character model. Changes nothing.

local StarterPlayer = game:GetService("StarterPlayer")

local RigCheck = require(script.Parent.RigCheck)

local RigReader = {}

local ANIMATE_NAME = "Animate" -- Roblox picks it up by name

local function isClientScript(instance: Instance?): boolean
	if not instance then
		return false
	end
	if instance:IsA("LocalScript") then
		return true
	end
	return instance:IsA("Script") and instance.RunContext == Enum.RunContext.Client
end

local function describeHumanoid(humanoid: Humanoid): RigCheck.Humanoid
	return {
		isR15 = humanoid.RigType == Enum.HumanoidRigType.R15,
		hipHeight = humanoid.HipHeight,
		walkSpeed = humanoid.WalkSpeed,
		requiresNeck = humanoid.RequiresNeck,
		hasAnimator = humanoid:FindFirstChildOfClass("Animator") ~= nil,
	}
end

function RigReader.read(model: Model): RigCheck.Rig
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	local scripts = StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts")

	local hasNeck = false
	local anchoredParts: { string } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Anchored then
			table.insert(anchoredParts, descendant.Name)
		elseif descendant.Name == "Neck" and (descendant:IsA("Motor6D") or descendant:IsA("AnimationConstraint")) then
			hasNeck = true
		end
	end

	return {
		archivable = model.Archivable,
		humanoid = if humanoid then describeHumanoid(humanoid) else nil,
		hasRootPart = root ~= nil and root:IsA("BasePart"),
		rootIsPrimary = root ~= nil and model.PrimaryPart == root,
		hasHead = head ~= nil and head:IsA("BasePart"),
		hasNeck = hasNeck,
		hasAnimate = isClientScript(model:FindFirstChild(ANIMATE_NAME))
			or isClientScript(scripts and scripts:FindFirstChild(ANIMATE_NAME)),
		anchoredParts = anchoredParts,
	}
end

return RigReader
