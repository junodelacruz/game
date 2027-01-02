--!strict
-- One enemy's model in the world: its sword, clips, walking and falling apart. It decides nothing.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationConfig = require(ReplicatedStorage.Shared.Config.Animation)
local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local DeathConfig = require(ReplicatedStorage.Shared.Config.Death)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local FinisherConfig = require(ReplicatedStorage.Shared.Config.Finisher)
local GuardConfig = require(ReplicatedStorage.Shared.Config.Guard)
local ReactionConfig = require(ReplicatedStorage.Shared.Config.Reactions)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local EnemyTypes = require(ReplicatedStorage.Shared.Enemy.Types)
local ClipSpeed = require(ReplicatedStorage.Shared.Enemy.ClipSpeed)
local DeathRules = require(ReplicatedStorage.Shared.Death.DeathRules)
local EnemyMover = require(script.Parent.EnemyMover)
local HealingRules = require(script.Parent.Parent.PlayerHealth.HealingRules)
local RigCheck = require(script.Parent.Parent.Character.RigCheck)
local RigReader = require(script.Parent.Parent.Character.RigReader)
local SwordBuilder = require(script.Parent.Parent.Sword.SwordBuilder)

local EnemyBody = {}

export type Body = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	mover: EnemyMover.Mover,
	turn: AlignOrientation, -- turns it while it stands; walking turns it by itself
	idle: AnimationTrack,
	run: AnimationTrack,
	reactions: { [string]: AnimationTrack }, -- the hit reaction clips, by their name in Config/Reactions
	runSpeed: number,
	speed: number, -- its full walking speed
	guard: { [string]: AnimationTrack }, -- the guard clips, by their name in Config/Guard
	guarding: boolean, -- the guard is shown up
	roll: AnimationTrack, -- the player's roll clip; clients add its dust and sound, see RollVfx
	finished: AnimationTrack, -- what it does under a finisher
	dying: AnimationTrack?, -- the death clip, if there is one
	lying: boolean, -- dead, and left on the ground until the respawn
}

local function findHand(model: Model): SwordBuilder.Grip?
	return SwordBuilder.findGrip(model, SwordConfig.handPart, SwordConfig.attachments.hand)
end

-- What is wrong with a model from Studio, one message each. An empty list means it can be an enemy.
function EnemyBody.problems(model: Model): { string }
	local rig = RigReader.read(model)
	rig.hasAnimate = true -- an enemy needs none: the server plays its clips
	local problems = RigCheck.problems(rig)
	if not findHand(model) then
		table.insert(problems, `no {SwordConfig.attachments.hand} in {SwordConfig.handPart} to hold the sword`)
	end
	return problems
end

-- A clean copy of a model from Studio, to make bodies from
function EnemyBody.makeTemplate(model: Model): Model
	local template = model:Clone()
	CollectionService:RemoveTag(template, Config.tag) -- the service tags each body once it is ready
	for _, child in template:GetChildren() do
		local isAnimate = child.Name == "Animate" and child:IsA("LuaSourceContainer")
		-- The enemy's health is in its state, so nothing else may heal it
		if isAnimate or HealingRules.isDefaultHealScript(child.Name, child.ClassName) then
			child:Destroy()
		end
	end
	return template
end

local function load(animator: Animator, id: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track.Priority = priority
	track.Looped = looped
	return track
end

local function addTurn(root: BasePart): AlignOrientation
	local attachment = Instance.new("Attachment")
	attachment.Name = "TurnAttachment"
	attachment.Parent = root

	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.MaxTorque = math.huge
	turn.Responsiveness = Config.turnResponsiveness
	turn.Enabled = false
	turn.Parent = root
	return turn
end

-- Puts a new body at home, holding its sword. The template must have no problems.
function EnemyBody.create(template: Model, home: CFrame, parent: Instance, definition: EnemyTypes.EnemyDefinition): Body
	local model = template:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model.PrimaryPart :: BasePart
	humanoid.MaxHealth = definition.maxHealth
	humanoid.Health = definition.maxHealth
	humanoid.WalkSpeed = definition.speed
	humanoid.BreakJointsOnDeath = true
	-- A bump must not knock it over
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)

	model:PivotTo(home)
	local hand = findHand(model)
	local blade = SwordBuilder.create()
	if hand and blade then
		SwordBuilder.attach(blade, hand, blade.grip)
		blade.part.Parent = model
	end
	local turn = addTurn(root)
	model.Parent = parent
	root:SetNetworkOwner(nil) -- the server moves it, so no player near it can

	local clips = definition.animations
	local animator = humanoid:FindFirstChildOfClass("Animator") :: Animator
	local body: Body = {
		model = model,
		humanoid = humanoid,
		root = root,
		mover = EnemyMover.new(humanoid, root),
		turn = turn,
		idle = load(animator, clips.idle, Enum.AnimationPriority.Idle, true),
		run = load(animator, clips.run, Enum.AnimationPriority.Movement, true),
		reactions = {},
		runSpeed = ClipSpeed.run(definition.speed, humanoid.HipHeight, AnimationConfig.swordMove),
		speed = definition.speed,
		guard = {},
		guarding = false,
		lying = false,
		roll = load(animator, DodgeConfig.clip, (Enum.AnimationPriority :: any)[DodgeConfig.clipPriority], false),
		finished = load(
			animator,
			if FinisherConfig.clips.enemy ~= "" then FinisherConfig.clips.enemy else ReactionConfig.enemy.stagger,
			(Enum.AnimationPriority :: any)[FinisherConfig.clips.priority],
			false
		),
	}
	-- The player's clips: the rig is the same
	local guardClips = GuardConfig.clips
	for _, name in { "raise", "hold", "parry", "block", "broken" } do
		local priority = if name == "hold" then guardClips.holdPriority else guardClips.overPriority
		local id = (guardClips :: any)[name]
		body.guard[name] = load(animator, id, (Enum.AnimationPriority :: any)[priority], name == "hold")
	end
	local reactionPriority = (Enum.AnimationPriority :: any)[ReactionConfig.enemy.priority]
	for _, name in { "front", "left", "right", "stagger", "parried" } do
		body.reactions[name] = load(animator, (ReactionConfig.enemy :: any)[name], reactionPriority, false)
	end
	if DeathRules.plays(DeathConfig.clip) then
		body.dying = load(animator, DeathConfig.clip, (Enum.AnimationPriority :: any)[DeathConfig.priority], false)
	end
	body.idle:Play(0)
	return body
end

function EnemyBody.walkTo(body: Body, goal: Vector3, now: number)
	body.humanoid.WalkSpeed = body.speed
	body.turn.Enabled = false
	body.humanoid.AutoRotate = true
	EnemyMover.goTo(body.mover, goal, now)
end

-- Stands still and turns to a flat direction, one long
function EnemyBody.standFacing(body: Body, x: number, z: number)
	EnemyMover.stop(body.mover)
	body.humanoid.AutoRotate = false
	body.turn.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(x, 0, z))
	body.turn.Enabled = true
end

-- Walks to a goal while facing a flat direction, one long: the run-up of a swing
function EnemyBody.advance(body: Body, goal: Vector3, x: number, z: number, now: number)
	body.humanoid.WalkSpeed = body.speed
	EnemyMover.goTo(body.mover, goal, now)
	body.humanoid.AutoRotate = false
	body.turn.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(x, 0, z))
	body.turn.Enabled = true
end

-- Strafes a flat way, at most one long, at a share of its speed while it faces x, z. False if something is in the way.
function EnemyBody.circle(body: Body, way: Vector3, share: number, x: number, z: number): boolean
	body.humanoid.WalkSpeed = body.speed * share
	body.humanoid.AutoRotate = false
	body.turn.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(x, 0, z))
	body.turn.Enabled = true
	return EnemyMover.step(body.mover, way, Config.circleStep)
end

function EnemyBody.stopReaction(body: Body)
	for _, track in body.reactions do
		if track.IsPlaying then
			track:Stop(ReactionConfig.fadeTime)
		end
	end
end

-- Shows the guard going up or down
function EnemyBody.setGuard(body: Body, up: boolean)
	if body.guarding == up then
		return
	end
	body.guarding = up
	if up then
		EnemyBody.stopReaction(body) -- it would hide the guard
	end
	local clips = GuardConfig.clips
	if up then
		-- The loop is under the raise from the start, so there is no gap when the raise runs out
		body.guard.hold:Play(clips.fadeInTime)
		body.guard.raise:Play(clips.fadeInTime)
	else
		body.guard.raise:Stop(clips.fadeOutTime)
		body.guard.hold:Stop(clips.fadeOutTime)
	end
end

-- The clip of a blocked or parried blow, or of the guard breaking, stretched over stunTime
function EnemyBody.playGuard(body: Body, outcome: string, stunTime: number)
	local fade = GuardConfig.clips.fadeInTime
	EnemyBody.stopReaction(body)
	body.guard.raise:Stop(fade)
	if outcome == "break" then
		EnemyBody.setGuard(body, false)
		body.guard.broken:Play(fade, 1, GuardConfig.clips.brokenLength / stunTime)
	else
		body.guard[outcome]:Play(fade)
	end
end

-- Runs or idles by how fast it really moves, so it does not run on the spot. lungeSpeed is for a lunge, which moves
-- the body without giving it a velocity.
function EnemyBody.updateRun(body: Body, lungeSpeed: number?)
	local velocity = body.root.AssemblyLinearVelocity
	local speed = math.max(Vector2.new(velocity.X, velocity.Z).Magnitude, lungeSpeed or 0)
	local moving = speed > Config.clips.movingSpeed
	if moving and not body.run.IsPlaying then
		body.run:Play(Config.clips.fadeTime, 1, body.runSpeed)
	elseif not moving and body.run.IsPlaying then
		body.run:Stop(Config.clips.fadeTime)
	end
end

-- Says which swing has begun. Each client plays its clip from the server's clock; see the client's EnemySwingView.
function EnemyBody.startSwing(body: Body, attack: number, windUp: number, hold: number, startedAt: number)
	EnemyBody.stopReaction(body) -- it would hide the wind-up
	body.model:SetAttribute(Config.swingAttackAttribute, attack)
	body.model:SetAttribute(Config.swingHoldAttribute, hold)
	body.model:SetAttribute(Config.swingWindUpAttribute, windUp)
	body.model:SetAttribute(Config.swingStartedAtAttribute, startedAt)
end

function EnemyBody.endSwing(body: Body)
	body.model:SetAttribute(Config.swingStartedAtAttribute, nil)
end

function EnemyBody.react(body: Body, name: string, speed: number?)
	EnemyBody.stopReaction(body)
	body.reactions[name]:Play(ReactionConfig.fadeTime, 1, speed or 1)
end

-- Turns to a flat direction, one long, and plays its part of a finisher
function EnemyBody.beFinished(body: Body, x: number, z: number)
	EnemyBody.stopReaction(body)
	EnemyBody.setGuard(body, false)
	EnemyBody.stopRoll(body)
	EnemyBody.standFacing(body, x, z) -- the turn takes a moment, which reads better than a snap
	local track = body.finished
	-- The placeholder is stretched until the defeat
	local speed = 1
	if FinisherConfig.clips.enemy == "" then
		speed = ReactionConfig.staggerLength / FinisherConfig.defeatTime
	end
	track:Play(FinisherConfig.clips.fadeInTime, 1, speed)
end

-- A death on a clip: the body stays as it leaves it, on the ground, until the respawn. The clip is frozen after
-- holdAfter seconds.
function EnemyBody.lieDead(body: Body, clip: AnimationTrack, holdAfter: number)
	body.lying = true
	EnemyMover.stop(body.mover)
	body.turn.Enabled = false
	body.root.Anchored = true
	-- The humanoid is left alive, because its death would break the joints and stop the clip
	for _, descendant in body.model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false -- the unseen standing root would block the way
		end
	end
	body.idle:Stop()
	body.run:Stop()
	EnemyBody.stopReaction(body)
	-- Holds the last pose: a clip that ran out would stand the body up again
	task.delay(holdAfter, function()
		clip:AdjustSpeed(0)
	end)
end

-- The death outside a finisher
function EnemyBody.die(body: Body, clip: AnimationTrack)
	EnemyBody.setGuard(body, false)
	EnemyBody.stopRoll(body)
	clip:Play(DeathConfig.fadeTime)
	EnemyBody.lieDead(body, clip, DeathRules.holdAfter(DeathConfig.length, 0, DeathConfig.fadeTime))
end

-- Shows a roll that takes duration
function EnemyBody.roll(body: Body, duration: number)
	EnemyBody.stopReaction(body)
	EnemyBody.setGuard(body, false)
	local length = DodgeConfig.duration -- the clip's
	body.roll:Play(DodgeConfig.fadeInTime, 1, length / duration)
end

function EnemyBody.stopRoll(body: Body)
	if body.roll.IsPlaying then
		body.roll:Stop(DodgeConfig.fadeOutTime)
	end
end

function EnemyBody.isClear(body: Body, offset: Vector3): boolean
	return EnemyMover.isClear(body.mover, offset)
end

-- A blow's push, which walls and ledges stop as they do a slide
function EnemyBody.push(body: Body, offset: Vector3)
	EnemyMover.slide(body.mover, offset)
	-- Or it would walk back to where it last stood
	if not body.mover.walking then
		body.humanoid:Move(Vector3.zero)
	end
end

-- Moves a standing body forward, as far as walls and the ground allow
function EnemyBody.slide(body: Body, offset: Vector3)
	EnemyMover.slide(body.mover, offset)
end

function EnemyBody.teleport(body: Body, home: CFrame)
	EnemyMover.stop(body.mover)
	body.model:PivotTo(home)
	body.root.AssemblyLinearVelocity = Vector3.zero
end

-- Roblox's normal death: the body falls apart. The root part stays where it is, because clients still show the last
-- damage number and play the last hit sound there.
function EnemyBody.fallApart(body: Body)
	EnemyMover.stop(body.mover)
	body.humanoid.Health = 0
	-- Roblox breaks the joints a moment later, and until then the held root part would hold up the whole body
	for _, descendant in body.model:GetDescendants() do
		if descendant:IsA("JointInstance") or descendant:IsA("Constraint") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") and descendant ~= body.root then
			descendant.CanCollide = true -- the sword has none while held, and would fall through the floor
		end
	end
	body.root.Anchored = true
end

function EnemyBody.destroy(body: Body)
	EnemyMover.stop(body.mover)
	body.model:Destroy()
end

return EnemyBody
