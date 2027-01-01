--!strict
-- Left click attacks in combat: swings the way the character faces (see Movement/CombatFacing) and asks the server
-- for that step of the combo. Kept down, the swing becomes a charge, and letting go slashes. After a run, the click is
-- a dash swing instead. The server decides what is hit and how hard; see docs/systems/attack.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AttackVfxConfig = require(ReplicatedStorage.Shared.Config.AttackVfx)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local ActionState = require(ReplicatedStorage.Shared.Combat.ActionState)
local ChargeRules = require(ReplicatedStorage.Shared.Attack.ChargeRules)
local ComboRules = require(ReplicatedStorage.Shared.Attack.ComboRules)
local DashRules = require(ReplicatedStorage.Shared.Attack.DashRules)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local CombatMovement = require(script.Parent.Parent.Movement.CombatMovement)
local Typing = require(script.Parent.Parent.UI.Typing)
local GlintView = require(script.Parent.Parent.Vfx.GlintView)
local AttackAnimation = require(script.Parent.AttackAnimation)
local AttackLogic = require(script.Parent.AttackLogic)

local AttackInput = {}

local STEP = "AttackSwing"

local player = Players.LocalPlayer
local last: AttackLogic.Last? = nil -- the latest attack of the combo
local endSwing: ((fadeTime: number?) -> ())? = nil
local recovered = false -- moving cut the last swing short
local down = false -- the attack button
local presses = 0 -- how many times it has been pressed, to tell one click from the next
local run: DashRules.Run? = nil -- how far the character has run since its last attack
local dashedAt: number? = nil -- the last dash swing; kept over death, as on the server

type Remotes = { attack: RemoteEvent, charge: RemoteEvent, dash: RemoteEvent }
type Body = { character: Model, humanoid: Humanoid, root: BasePart }

-- How much of a step fits before a wall or a dummy
local function clearDistance(character: Model, root: BasePart, direction: Vector3, distance: number): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local reach = distance + Config.stepClearance
	local hit = workspace:Blockcast(root.CFrame, root.Size, direction * reach, params)
	return if hit then math.clamp(hit.Distance - Config.stepClearance, 0, distance) else distance
end

local function nextStep(latest: AttackLogic.Last?, now: number): number?
	return ComboRules.next(latest, now, Config.combo)
end

local function canAttack(character: Model, humanoid: Humanoid): boolean
	return AttackLogic.canAttack({
		mouseLocked = CombatCamera.isMouseLocked(),
		inHand = character:GetAttribute(SwordConfig.inHandAttribute),
		drawn = character:GetAttribute(SwordConfig.drawnAttribute),
		alive = humanoid.Health > 0,
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		typing = Typing.isTyping(),
	})
end

local function findBody(): Body?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return nil
	end
	return { character = character, humanoid = humanoid, root = root }
end

-- Takes the clip away and frees the action that started at startedAt
local function ending(startedAt: number): (fadeTime: number?) -> ()
	local function finish(fadeTime: number?)
		endSwing = nil
		RunService:UnbindFromRenderStep(STEP)
		CombatActions.finish(startedAt)
		AttackAnimation.stop(fadeTime)
	end
	endSwing = finish
	return finish
end

-- Moves the character along a swing's step until it is over or moving cuts it short. Calls hold every frame with the
-- time so far, and stops if it says it has taken over.
local function follow(
	body: Body,
	hit: { duration: number, step: { AttackLogic.StepKey } },
	now: number,
	hold: ((elapsed: number) -> boolean)?
)
	local character, humanoid, root = body.character, body.humanoid, body.root
	local finish = ending(now)
	local moved = 0
	recovered = false

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value, function()
		-- Sheathing or dying cancels the attack
		local cancelled = humanoid.Health <= 0
			or character:GetAttribute(SwordConfig.drawnAttribute) ~= true
			or not root:IsDescendantOf(workspace)
		if cancelled then
			CombatActions.forget()
			finish()
			return
		end

		local elapsed = os.clock() - now
		if hold and hold(elapsed) then
			return
		end
		local distance = AttackLogic.stepDistance(hit.step, elapsed) - moved
		moved += distance
		local look = root.CFrame.LookVector
		local x, z = AimMath.horizontal(look.X, look.Z)
		if distance > 0 and x and z then
			local forward = Vector3.new(x, 0, z)
			root.CFrame += forward * clearDistance(character, root, forward, distance)
		end

		if elapsed >= hit.duration then
			finish()
		-- Not while a click is waiting, because the swing is what it chains from
		elseif CombatMovement.isMoving() and CombatActions.allows("move") and not CombatActions.isWaiting("attack") then
			recovered = true
			finish(Config.recoverFadeTime)
		end
	end)
end

local function dashLeft(): number
	return DashRules.cooldownLeft(dashedAt, os.clock(), Config.dash.cooldown)
end

local function dashReady(): boolean
	local dash = Config.dash
	return dashLeft() == 0
		and CombatMovement.isForward()
		and DashRules.hasRun(run, os.clock(), dash.runTime, dash.minDistance, dash)
end

local function dashSwing(remotes: Remotes, body: Body)
	if endSwing then
		endSwing()
	end
	local hit = Config.dash
	local now = os.clock()
	-- Nothing chains from it, the same as the charged slash
	last = ComboRules.afterCharge(now, Config.combo, hit.duration)
	dashedAt = now
	run = nil
	CombatActions.startAttack(hit, now)
	AttackAnimation.dash(body.character)
	follow(body, hit, now)
	remotes.dash:FireServer()
end

-- Lets the charged slash go
local function release(remotes: Remotes, body: Body)
	if endSwing then
		endSwing()
	end
	local hit = Config.charge.release
	local now = os.clock()
	last = ComboRules.afterCharge(now, Config.combo, hit.duration)
	CombatActions.startAttack(hit, now)
	AttackAnimation.release(body.character)
	follow(body, hit, now)
	remotes.charge:FireServer(false)
end

-- Turns the swing that started at pressedAt into a charge
local function charge(remotes: Remotes, body: Body, pressedAt: number, swingPress: number)
	if endSwing then
		endSwing(Config.charge.pose.fadeTime)
	end
	-- The combo is over, also if the charge is given up
	last = nil
	run = nil
	recovered = false
	local now = os.clock()
	CombatActions.startCharge(now)
	AttackAnimation.charge(body.character)
	remotes.charge:FireServer(true)

	local finish = ending(now)
	local full = false
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value, function()
		if not body.root:IsDescendantOf(workspace) or not canAttack(body.character, body.humanoid) then
			CombatActions.forget()
			finish()
		elseif not ChargeRules.stillHeld(down, presses, swingPress) then
			release(remotes, body)
		elseif not full and os.clock() - pressedAt >= Config.charge.fullTime then
			-- A glint says that holding longer adds nothing
			full = true
			local sword = body.character:FindFirstChild(AttackVfxConfig.glint.sword)
			if sword and sword:IsA("BasePart") then
				GlintView.play(sword, #Config.combo.hits)
			end
		end
	end)
end

-- Starts the next attack of the combo, if the character may
local function attack(remotes: Remotes): ActionState.Verdict
	local body = findBody()
	if not body then
		return "drop"
	end

	local now = os.clock()
	local previous = last
	local verdict, step =
		AttackLogic.decide(canAttack(body.character, body.humanoid), previous, now, nextStep, #Config.combo.hits)
	if not step then
		return verdict
	end
	if dashReady() then
		dashSwing(remotes, body)
		return "start"
	end
	run = nil
	last = { step = step, startedAt = now }
	-- The last swing is still playing when attacks chain
	if endSwing then
		endSwing()
	end

	local hit = Config.combo.hits[step]
	CombatActions.startAttack(hit, now)
	local fadeInTime = AttackLogic.fadeInTime(
		step,
		-- A character that has moved off is out of the last pose, however soon the click comes
		if recovered then math.huge elseif previous then now - previous.startedAt else 0,
		if previous then Config.combo.hits[previous.step] else nil,
		Config.fadeInTime,
		Config.lateFadeInTime
	)
	AttackAnimation.play(body.character, step, fadeInTime)

	-- The latest press is the one this swing answers, also when it waited in the buffer
	local swingPress = presses
	follow(body, hit, now, function(elapsed)
		local holding = ChargeRules.stillHeld(down, presses, swingPress)
		if not ChargeRules.shouldCharge(holding, elapsed, Config.charge.holdTime, hit.hitTime) then
			return false
		end
		charge(remotes, body, now, swingPress)
		return true
	end)

	remotes.attack:FireServer(step)
	return "start"
end

-- Stops the swing or charge under way for a roll. The combo carries on; see ComboRules.afterRoll.
function AttackInput.roll(duration: number)
	if endSwing then
		endSwing()
	end
	last = ComboRules.afterRoll(last, os.clock(), Config.combo, duration)
	-- The character has rolled out of the last pose
	recovered = true
end

-- Stops the swing's return to the idle, or a charge, for a guard. A swing's combo carries on.
function AttackInput.interrupt()
	if endSwing then
		endSwing()
		recovered = true
	end
end

-- A broken guard stops the swing or charge under way, and the combo and the run are over, as on the server
function AttackInput.stagger()
	if endSwing then
		endSwing()
	end
	last = nil
	run = nil
end

-- The dash swing's cooldown left, and whether a click now would dash, for the HUD
function AttackInput.dash(): (number, boolean)
	local body = findBody()
	local ready = body ~= nil
		and CombatModeClient.isInCombat()
		and dashReady()
		and canAttack(body.character, body.humanoid)
	return dashLeft(), ready
end

-- Looks at the position as often as the server does
local function watchRun()
	local waited = 0
	RunService.Heartbeat:Connect(function(delta: number)
		waited += delta
		if waited < Config.dash.sampleTime then
			return
		end
		waited = 0
		local body = findBody()
		if body then
			local position = body.root.Position
			local look = body.root.CFrame.LookVector
			local x, z = AimMath.horizontal(look.X, look.Z)
			run = DashRules.sample(
				run,
				position.X,
				position.Z,
				os.clock(),
				Config.dash,
				x or 0,
				z or 0,
				CombatMovement.isForward()
			)
		else
			run = nil
		end
	end)
end

-- Waits for the server's remote, so start it last
function AttackInput.start()
	AttackAnimation.start()
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local remotes = {
		attack = folder:WaitForChild(Config.remotes.attack) :: RemoteEvent,
		charge = folder:WaitForChild(Config.remotes.charge) :: RemoteEvent,
		dash = folder:WaitForChild(Config.remotes.dash) :: RemoteEvent,
	}
	watchRun()

	local context = Instance.new("InputContext")
	context.Name = "AttackInput"
	local action = Instance.new("InputAction")
	action.Name = "Attack"
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = Enum.KeyCode.MouseLeftButton
	binding.Parent = action
	context.Parent = ReplicatedStorage

	CombatActions.register("attack", function()
		return attack(remotes)
	end)
	action.Pressed:Connect(function()
		-- Before the press, which may start the swing at once
		down = true
		presses += 1
		CombatActions.press("attack")
	end)
	action.Released:Connect(function()
		down = false
	end)
end

return AttackInput
