--!strict
local RigCheck = require("./RigCheck")

local function goodHumanoid(): RigCheck.Humanoid
	return {
		isR15 = true,
		hipHeight = 2,
		walkSpeed = 16,
		jumpStrength = 50,
		requiresNeck = true,
		hasAnimator = true,
	}
end

local function goodRig(): RigCheck.Rig
	return {
		archivable = true,
		humanoid = goodHumanoid(),
		hasRootPart = true,
		rootIsPrimary = true,
		hasHead = true,
		hasNeck = true,
		hasAnimate = true,
		anchoredParts = {},
	}
end

-- Exactly one problem, and it mentions the word
local function expectProblem(rig: RigCheck.Rig, word: string)
	local problems = RigCheck.problems(rig)
	assert(#problems == 1, `expected 1 problem, got {#problems}: {table.concat(problems, "; ")}`)
	assert(string.find(problems[1], word, 1, true), `expected "{word}" in: {problems[1]}`)
end

local function withHumanoid(change: (RigCheck.Humanoid) -> ()): RigCheck.Rig
	local rig = goodRig()
	local humanoid = goodHumanoid()
	change(humanoid)
	rig.humanoid = humanoid
	return rig
end

return {
	["a complete rig has no problems"] = function()
		assert(#RigCheck.problems(goodRig()) == 0, "expected no problems")
	end,
	["needs to be archivable"] = function()
		local rig = goodRig()
		rig.archivable = false
		expectProblem(rig, "Archivable")
	end,
	["needs a Humanoid"] = function()
		local rig = goodRig()
		rig.humanoid = nil
		expectProblem(rig, "no Humanoid")
	end,
	["needs a HumanoidRootPart, reported once"] = function()
		local rig = goodRig()
		rig.hasRootPart = false
		rig.rootIsPrimary = false
		expectProblem(rig, "HumanoidRootPart")
	end,
	["needs the root as PrimaryPart"] = function()
		local rig = goodRig()
		rig.rootIsPrimary = false
		expectProblem(rig, "PrimaryPart")
	end,
	["needs an Animator"] = function()
		local rig = withHumanoid(function(humanoid)
			humanoid.hasAnimator = false
		end)
		expectProblem(rig, "Animator")
	end,
	["needs an Animate script"] = function()
		local rig = goodRig()
		rig.hasAnimate = false
		expectProblem(rig, "Animate")
	end,
	["needs to be able to walk"] = function()
		local rig = withHumanoid(function(humanoid)
			humanoid.walkSpeed = 0
		end)
		expectProblem(rig, "WalkSpeed")
	end,
	["needs to be able to jump"] = function()
		local rig = withHumanoid(function(humanoid)
			humanoid.jumpStrength = 0
		end)
		expectProblem(rig, "Jump")
	end,
	["R15 needs a HipHeight"] = function()
		local rig = withHumanoid(function(humanoid)
			humanoid.hipHeight = 0
		end)
		expectProblem(rig, "HipHeight")
	end,
	["R6 does not need a HipHeight"] = function()
		local rig = withHumanoid(function(humanoid)
			humanoid.isR15 = false
			humanoid.hipHeight = 0
		end)
		assert(#RigCheck.problems(rig) == 0, "expected no problems")
	end,
	["needs a Head when the neck is required"] = function()
		local rig = goodRig()
		rig.hasHead = false
		expectProblem(rig, "Head")
	end,
	["needs a Neck when the neck is required"] = function()
		local rig = goodRig()
		rig.hasNeck = false
		expectProblem(rig, "Neck")
	end,
	["no Head or Neck needed when the neck is not required"] = function()
		local rig = withHumanoid(function(humanoid)
			humanoid.requiresNeck = false
		end)
		rig.hasHead = false
		rig.hasNeck = false
		assert(#RigCheck.problems(rig) == 0, "expected no problems")
	end,
	["names the anchored parts"] = function()
		local rig = goodRig()
		rig.anchoredParts = { "Torso", "LeftFoot" }
		expectProblem(rig, "Torso, LeftFoot")
	end,
}
