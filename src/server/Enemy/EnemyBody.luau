--!strict
-- One enemy's model in the world: its sword, clips, walking and falling apart. It decides nothing.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationConfig = require(ReplicatedStorage.Shared.Config.Animation)
local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local EnemyTypes = require(ReplicatedStorage.Shared.Enemy.Types)
local ClipSpeed = require(script.Parent.ClipSpeed)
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
	attacks: { AnimationTrack }, -- in the type's order
	attack: AnimationTrack?, -- the one of the current swing
	speed: number, -- the speed last set on it
	flinch: AnimationTrack?,
	runSpeed: number,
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
	local attackPriority = (Enum.AnimationPriority :: any)[Config.clips.attackPriority]
	local attacks = {}
	for index, attack in definition.attacks do
		attacks[index] = load(animator, attack.clip, attackPriority, false)
	end
	local body: Body = {
		model = model,
		humanoid = humanoid,
		root = root,
		mover = EnemyMover.new(humanoid, root),
		turn = turn,
		idle = load(animator, clips.idle, Enum.AnimationPriority.Idle, true),
		run = load(animator, clips.run, Enum.AnimationPriority.Movement, true),
		attacks = attacks,
		attack = nil,
		speed = 1,
		flinch = if clips.flinch then load(animator, clips.flinch, attackPriority, false) else nil,
		runSpeed = ClipSpeed.run(definition.speed, humanoid.HipHeight, AnimationConfig.swordMove),
	}
	body.idle:Play(0)
	return body
end

function EnemyBody.walkTo(body: Body, goal: Vector3, now: number)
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
	EnemyMover.goTo(body.mover, goal, now)
	body.humanoid.AutoRotate = false
	body.turn.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(x, 0, z))
	body.turn.Enabled = true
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

function EnemyBody.startSwing(body: Body, attack: number, speed: number)
	local track = body.attacks[attack]
	body.attack = track
	body.speed = speed
	track:Play(Config.clips.attackFadeInTime, 1, speed)
end

-- Sets the speed of the swing's clip; see ClipSpeed.swing
function EnemyBody.setSwingSpeed(body: Body, speed: number)
	if body.attack and speed ~= body.speed then
		body.speed = speed
		body.attack:AdjustSpeed(speed)
	end
end

function EnemyBody.endSwing(body: Body)
	if body.attack then
		body.attack:Stop(Config.clips.attackFadeOutTime)
		body.attack = nil
	end
end

function EnemyBody.playFlinch(body: Body)
	if body.flinch then
		body.flinch:Play(Config.clips.attackFadeInTime)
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
