--!strict
-- The local character's action state, the one place the attack, dodge and movement code ask what is going on. It
-- takes their button presses and starts each when the cancel table allows. The rules are in Shared/Combat/ActionState.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Combat)
local ActionState = require(ReplicatedStorage.Shared.Combat.ActionState)

local CombatActions = {}

-- Tries to start the action now
export type Handler = () -> ActionState.Verdict

local cancels = Config.cancels :: ActionState.Cancels
local buffer = Config.buffer :: ActionState.Buffer

local state = ActionState.new()
local handlers: { [ActionState.Action]: Handler } = {}

local function dispatch()
	local action = ActionState.ready(state, os.clock(), cancels, buffer)
	local handler = action and handlers[action]
	if handler then
		-- The handler starts the action, so state changes during the call
		local press = state.press
		local verdict = handler()
		if state.press == press then
			state = ActionState.resolve(state, verdict)
		end
	end
end

function CombatActions.register(action: ActionState.Action, handler: Handler)
	handlers[action] = handler
end

function CombatActions.press(action: ActionState.Action)
	state = ActionState.press(state, action, os.clock())
	dispatch()
end

function CombatActions.forget()
	state = ActionState.forget(state)
end

function CombatActions.isAttacking(): boolean
	return ActionState.isAttacking(state, os.clock())
end

function CombatActions.isBusy(): boolean
	return ActionState.isBusy(state, os.clock())
end

function CombatActions.isRolling(): boolean
	return ActionState.phase(state, os.clock()) == "roll"
end

function CombatActions.isCharging(): boolean
	return ActionState.phase(state, os.clock()) == "charge"
end

function CombatActions.isGuarding(): boolean
	return ActionState.phase(state, os.clock()) == "guard"
end

function CombatActions.isStaggered(): boolean
	return ActionState.phase(state, os.clock()) == "stagger"
end

-- Whether this may cut short what is going on
function CombatActions.allows(interrupt: ActionState.Interrupt): boolean
	return ActionState.allows(state, interrupt, os.clock(), cancels)
end

function CombatActions.isWaiting(action: ActionState.Action): boolean
	return ActionState.pending(state, os.clock(), buffer) == action
end

function CombatActions.startAttack(hit: ActionState.Hit, now: number)
	state = ActionState.startAttack(state, hit, now)
end

function CombatActions.startCharge(now: number)
	state = ActionState.startCharge(state, now)
end

function CombatActions.startRoll(duration: number, now: number)
	state = ActionState.startRoll(state, duration, now)
end

function CombatActions.startGuard(now: number)
	state = ActionState.startGuard(state, now)
end

-- Whatever is going on is over, and nothing starts until the stagger is
function CombatActions.startStagger(duration: number)
	state = ActionState.startStagger(state, duration, os.clock())
end

-- An enemy parried the blow: no attack starts for duration
function CombatActions.lockAttack(duration: number)
	state = ActionState.lockAttack(state, duration, os.clock())
end

function CombatActions.finish(startedAt: number)
	state = ActionState.finish(state, startedAt)
end

function CombatActions.start()
	-- After a roll's step, which may end it, and before the facing and the swing's step
	RunService:BindToRenderStep("CombatActions", Enum.RenderPriority.Character.Value - 2, dispatch)
end

return CombatActions
