--!strict
-- Pure rules for what the StarterCharacter model needs. Plain values only, so it runs under Lune.

local RigCheck = {}

export type Humanoid = {
	isR15: boolean,
	hipHeight: number,
	walkSpeed: number,
	jumpStrength: number, -- JumpPower or JumpHeight, whichever the humanoid uses
	requiresNeck: boolean,
	hasAnimator: boolean,
}

-- What was found in the model
export type Rig = {
	archivable: boolean,
	humanoid: Humanoid?,
	hasRootPart: boolean,
	rootIsPrimary: boolean,
	hasHead: boolean,
	hasNeck: boolean, -- a joint named "Neck"
	hasAnimate: boolean, -- a client "Animate" script, in the model or StarterCharacterScripts
	anchoredParts: { string },
}

-- One message for each thing that is wrong. An empty list means the rig is usable.
function RigCheck.problems(rig: Rig): { string }
	local problems: { string } = {}
	local function expect(ok: boolean, message: string)
		if not ok then
			table.insert(problems, message)
		end
	end

	expect(rig.archivable, "Archivable is off, so the model cannot be copied to spawn players")

	expect(rig.hasRootPart, "no part named HumanoidRootPart, so the camera and movement cannot follow it")
	if rig.hasRootPart then
		expect(rig.rootIsPrimary, "PrimaryPart is not set to HumanoidRootPart")
	end

	local humanoid = rig.humanoid
	if humanoid then
		expect(humanoid.hasAnimator, "the Humanoid has no Animator, so animations may not replicate")
		expect(humanoid.walkSpeed > 0, "WalkSpeed is 0, so the character cannot move")
		expect(humanoid.jumpStrength > 0, "JumpPower/JumpHeight is 0, so the character cannot jump")
		-- R6 ignores HipHeight
		if humanoid.isR15 then
			expect(humanoid.hipHeight > 0, "HipHeight is 0, so an R15 character sinks into the ground")
		end
		if humanoid.requiresNeck then
			expect(rig.hasHead, "no part named Head, so the character dies as it spawns")
			expect(rig.hasNeck, "no joint named Neck, so the character dies as it spawns")
		end
	else
		table.insert(problems, "no Humanoid")
	end

	expect(rig.hasAnimate, "no Animate LocalScript, so do not count on it being animated")

	if #rig.anchoredParts > 0 then
		table.insert(problems, `anchored parts freeze the character: {table.concat(rig.anchoredParts, ", ")}`)
	end

	return problems
end

return RigCheck
