--!strict
-- Warns at server start if the StarterCharacter model is missing something.
-- The model lives in the place file, not in git, so this is how a broken one gets noticed.
-- It only reads the model. The rules live in RigCheck.

local StarterPlayer = game:GetService("StarterPlayer")

local RigCheck = require(script.Parent.RigCheck)

local StarterCharacterCheck = {}

-- Roblox picks these up by name
local MODEL_NAME = "StarterCharacter"
local ANIMATE_NAME = "Animate"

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
		jumpStrength = if humanoid.UseJumpPower then humanoid.JumpPower else humanoid.JumpHeight,
		requiresNeck = humanoid.RequiresNeck,
		hasAnimator = humanoid:FindFirstChildOfClass("Animator") ~= nil,
	}
end

local function describe(model: Model): RigCheck.Rig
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

function StarterCharacterCheck.start()
	local model = StarterPlayer:FindFirstChild(MODEL_NAME)
	if not model or not model:IsA("Model") then
		warn(`No {MODEL_NAME} model in StarterPlayer, so players spawn as their avatar. See docs/systems/character.md`)
		return
	end

	for _, problem in RigCheck.problems(describe(model)) do
		warn(`{MODEL_NAME}: {problem}. See docs/systems/character.md`)
	end
end

return StarterCharacterCheck
