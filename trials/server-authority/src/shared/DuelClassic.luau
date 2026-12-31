--!strict
-- Two players fighting over remotes: each client moves its own character, the server stamps swings with its own clock
-- and waits up to the cap for a late dodge.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local DuelMath = require(script.Parent.DuelMath)
local DuelView = require(script.Parent.DuelView)
local Judge = require(script.Parent.Judge)

local DuelClassic = {}

local duel = Config.duel

local function clock(): number
	return Workspace:GetServerTimeNow()
end

function DuelClassic.server()
	local swingRemote, rollRemote = Instance.new("RemoteEvent"), Instance.new("RemoteEvent")
	swingRemote.Name, rollRemote.Name = "DuelSwing", "DuelRoll"
	swingRemote.Parent, rollRemote.Parent = ReplicatedStorage, ReplicatedStorage
	local rolls: { [Player]: { arrived: number, claim: number } } = {}

	rollRemote.OnServerEvent:Connect(function(player, claim: unknown)
		local root = DuelView.rootOf(player.Name)
		local now = clock()
		local last = rolls[player]
		if not root or type(claim) ~= "number" or claim ~= claim then
			return
		end
		if last and now - last.arrived < duel.roll.cooldown - 0.1 then
			return
		end
		rolls[player] = { arrived = now, claim = claim }
		root:SetAttribute("RollAt", Judge.claimed(now, claim, Config.cap))
		root:SetAttribute("Rolls", (root:GetAttribute("Rolls") :: number? or 0) + 1)
	end)

	swingRemote.OnServerEvent:Connect(function(player)
		local root = DuelView.rootOf(player.Name)
		local target = DuelView.rootOf(if player.Name == "Player1" then "Player2" else "Player1")
		local other = Players:FindFirstChild(if player.Name == "Player1" then "Player2" else "Player1") :: Player?
		local now = clock()
		if not root or not target or not other or now - (root:GetAttribute("SwingAt") :: number? or 0) < 0.9 then
			return
		end
		local swing = (root:GetAttribute("Swing") :: number? or 0) + 1
		local hitTime = DuelMath.hitTime(swing, duel.lightHitTime, duel.heavyHitTime)
		root:SetAttribute("SwingHit", hitTime)
		root:SetAttribute("SwingAt", now)
		root:SetAttribute("Swing", swing)
		local hitAt = now + hitTime
		task.wait(hitTime)
		local bots = ReplicatedStorage.Trial:GetAttribute("BotDefends") == true
		local reached = bots or (target.Position - root.Position).Magnitude <= duel.range
		local early = rolls[other]
		local today = Judge.protects(early and early.arrived, hitAt, Config.window)
		task.wait(hitAt + Config.cap - clock())
		local roll = rolls[other]
		local dodged = Judge.capped(roll and roll.arrived, roll and roll.claim, hitAt, Config.window, Config.cap)
		DuelView.log(`server today {swing} {if today then "dodged" else "hit"}`)
		target:SetAttribute("Taken", `{swing}:{if dodged then "dodged" elseif reached then "hit" else "missed"}`)
	end)
	DuelView.serve()
end

function DuelClassic.client()
	local player = Players.LocalPlayer
	local swingRemote = ReplicatedStorage:WaitForChild("DuelSwing") :: RemoteEvent
	local rollRemote = ReplicatedStorage:WaitForChild("DuelRoll") :: RemoteEvent
	local swingAt, rollAt = -100, -100
	local swings = 0
	local botMove = Vector2.zero
	local rollWay = Vector3.zero

	local context = Instance.new("InputContext")
	local actions: { [string]: InputAction } = {}
	for name, key in { Roll = Enum.KeyCode.Q, Attack = Enum.KeyCode.E, Move = Enum.KeyCode.W } do
		local action = Instance.new("InputAction")
		local keyboard = Instance.new("InputBinding")
		if name == "Move" then
			action.Type = Enum.InputActionType.Direction2D
			keyboard.Up, keyboard.Left = Enum.KeyCode.W, Enum.KeyCode.A
			keyboard.Down, keyboard.Right = Enum.KeyCode.S, Enum.KeyCode.D
		else
			keyboard.KeyCode = key
		end
		keyboard.Parent = action
		action.Parent = context
		actions[name] = action
	end
	context.Parent = ReplicatedStorage

	local function facing(): Vector3
		return DuelView.aim(player.Name, (Workspace.CurrentCamera :: Camera).CFrame.LookVector)
	end
	local function direction(): Vector3
		local input = if DuelView.isBot(player.Name) then botMove else actions.Move:GetState() :: Vector2
		local look = facing()
		return look * input.Y + look:Cross(Vector3.yAxis) * input.X
	end
	local function attack()
		if os.clock() - swingAt >= 1 then
			swingAt = os.clock()
			swings += 1
			swingRemote:FireServer()
		end
	end
	local function roll()
		if os.clock() - rollAt >= duel.roll.cooldown then
			rollAt = os.clock()
			local way = direction()
			rollWay = if way.Magnitude > 0 then way.Unit else facing()
			rollRemote:FireServer(clock())
		end
	end
	actions.Attack.Pressed:Connect(attack)
	actions.Roll.Pressed:Connect(roll)

	local moved = 0
	RunService:BindToRenderStep("Duel", Enum.RenderPriority.Input.Value + 1, function()
		local root = DuelView.rootOf(player.Name)
		local humanoid = root and (root.Parent :: Model):FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then
			return
		end
		local elapsed = os.clock() - swingAt
		local speed = DuelMath.rollSpeed(os.clock() - rollAt, duel.roll)
		humanoid.AutoRotate = false
		humanoid.WalkSpeed = speed or duel.walkSpeed
		humanoid:Move(if speed then rollWay elseif elapsed < 0.5 then Vector3.zero else direction())
		local stepped = DuelMath.stepped(elapsed, duel.step)
		local back = if DuelView.isBot("Player1") and swings % 2 == 0 then -1 else 1
		local step = if stepped > moved then stepped - moved else 0
		moved = stepped
		root.CFrame = CFrame.lookAlong(root.Position + facing() * step * back, facing())
	end)

	DuelView.start({
		now = clock,
		attack = attack,
		roll = roll,
		move = function(way)
			botMove = way
		end,
	})
end

return DuelClassic
