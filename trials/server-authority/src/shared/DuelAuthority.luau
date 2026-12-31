--!strict
-- Two players fighting under Server Authority. Both sides run simulate(); each client only predicts its own player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local DuelMath = require(script.Parent.DuelMath)
local DuelView = require(script.Parent.DuelView)
local Judge = require(script.Parent.Judge)

local DuelAuthority = {}

local duel = Config.duel

local function get(root: BasePart, name: string, default: number): number
	return root:GetAttribute(name) :: number? or default
end

local function pressed(root: BasePart, action: InputAction): boolean
	local held = action:GetState() == true
	local was = root:GetAttribute(action.Name) == true
	root:SetAttribute(action.Name, held)
	return held and not was
end

type Parts = { player: Player, root: BasePart, humanoid: Humanoid, context: Instance }

local function each(callback: (Parts) -> ())
	for _, player in Players:GetPlayers() do
		local root = DuelView.rootOf(player.Name)
		local humanoid = root and (root.Parent :: Model):FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild("DuelContext")
		if root and humanoid and context then
			if RunService:GetPredictionStatus(root) ~= Enum.PredictionStatus.None then
				callback({ player = player, root = root, humanoid = humanoid, context = context })
			end
		end
	end
end

local function facing(player: Player): Vector3
	return DuelView.aim(player.Name, player:GetCameraState().CFrame.LookVector)
end

local function direction(parts: Parts): Vector3
	local input = (parts.context :: any).Move:GetState() :: Vector2
	local look = facing(parts.player)
	local flat = look * input.Y + look:Cross(Vector3.yAxis) * input.X
	return if flat.Magnitude > 1 then flat.Unit else flat
end

local function fight(parts: Parts, now: number)
	local root = parts.root
	local rollAt = get(root, "RollAt", -100)
	if pressed(root, (parts.context :: any).Roll) and now - rollAt >= duel.roll.cooldown then
		local way = direction(parts)
		root:SetAttribute("RollAt", now)
		root:SetAttribute("RollWay", if way.Magnitude > 0 then way.Unit else facing(parts.player))
		root:SetAttribute("Rolls", get(root, "Rolls", 0) + 1)
	end

	local swing, swingAt = get(root, "Swing", 0), get(root, "SwingAt", -100)
	if pressed(root, (parts.context :: any).Attack) and now - swingAt >= 1 then
		swing, swingAt = swing + 1, now
		root:SetAttribute("Swing", swing)
		root:SetAttribute("SwingAt", now)
		root:SetAttribute("SwingHit", DuelMath.hitTime(swing, duel.lightHitTime, duel.heavyHitTime))
	end

	-- The attack's step, and facing the camera: both are plain CFrame writes inside the simulation
	local elapsed = now - swingAt
	local step = DuelMath.stepped(elapsed, duel.step) - DuelMath.stepped(elapsed - 1 / 60, duel.step)
	local look = facing(parts.player)
	local back = if DuelView.isBot("Player1") and swing % 2 == 0 then -1 else 1 -- so the bot stays near
	parts.humanoid.AutoRotate = false
	root.CFrame = CFrame.lookAlong(root.Position + look * step * back, look)

	local hitAt = swingAt + get(root, "SwingHit", 0)
	if swing > 0 and now >= hitAt and get(root, "Judged", 0) ~= swing then
		root:SetAttribute("Judged", swing)
		local target = DuelView.rootOf(if parts.player.Name == "Player1" then "Player2" else "Player1")
		if target then
			local dodged = Judge.protects(get(target, "RollAt", -100), hitAt, Config.window)
			local bots = ReplicatedStorage.Trial:GetAttribute("BotDefends") == true
			local reached = bots or (target.Position - root.Position).Magnitude <= duel.range
			root:SetAttribute("Dealt", `{swing}:{if dodged then "dodged" elseif reached then "hit" else "missed"}`)
			-- Only the server may tell the other player: the attacker's client does not predict them
			if RunService:IsServer() then
				target:SetAttribute("Taken", root:GetAttribute("Dealt"))
			end
		end
	end
end

local history: { [number]: Vector3 } = {}
local resimulated, corrected, farthest = 0, 0, 0

local function simulate()
	local now = time()
	each(function(parts)
		fight(parts, now)
		if RunService:IsClient() and get(parts.root, "Swing", 0) + get(parts.root, "Rolls", 0) > 0 then
			local key = math.floor(now * 60 + 0.5)
			local before = history[key]
			if RunService:IsResimulating() then
				resimulated += 1
				local off = if before then (parts.root.Position - before).Magnitude else 0
				corrected += if off > 0.05 then 1 else 0
				farthest = math.max(farthest, off)
			end
			history[key] = parts.root.Position
		end
	end)
end

-- Roblox's own control script calls Humanoid:Move for every player in the animation phase, after the simulation. A
-- Move from BindToSimulation is overwritten by it, so ours runs in the same phase, later.
local function move()
	local now = time()
	each(function(parts)
		local speed = DuelMath.rollSpeed(now - get(parts.root, "RollAt", -100), duel.roll)
		local way = direction(parts)
		if speed then
			way = parts.root:GetAttribute("RollWay") :: Vector3
		elseif now - get(parts.root, "SwingAt", -100) < 0.5 then
			way = Vector3.zero -- an attack holds the character still
		end
		parts.humanoid.WalkSpeed = speed or duel.walkSpeed
		parts.humanoid:Move(way)
	end)
end

local function bind()
	RunService:BindToSimulation(simulate, Enum.StepFrequency.Hz60);
	(RunService :: any):BindToAnimation(move, Enum.StepFrequency.Hz60, 9000)
end

local function addContext(player: Player)
	local context = Instance.new("InputContext")
	context.Name = "DuelContext"
	for name, key in { Roll = Enum.KeyCode.Q, Attack = Enum.KeyCode.E, Move = Enum.KeyCode.W } do
		local action = Instance.new("InputAction")
		action.Name = name
		local keyboard = Instance.new("InputBinding")
		if name == "Move" then
			action.Type = Enum.InputActionType.Direction2D
			keyboard.Up, keyboard.Left = Enum.KeyCode.W, Enum.KeyCode.A
			keyboard.Down, keyboard.Right = Enum.KeyCode.S, Enum.KeyCode.D
		else
			keyboard.KeyCode = key
		end
		keyboard.Parent = action
		local scripted = Instance.new("InputBinding")
		scripted.Name = "Bot"
		scripted.Type = Enum.InputBindingType.Scriptable
		scripted.Parent = action
		action.Parent = context
	end
	context.Parent = player
end

function DuelAuthority.server()
	DuelView.serve()
	Players.PlayerAdded:Connect(addContext)
	for _, player in Players:GetPlayers() do
		addContext(player)
	end
	bind()
end

function DuelAuthority.client()
	local context = Players.LocalPlayer:WaitForChild("DuelContext") :: any
	bind()
	local function tap(name: string)
		local binding = context:WaitForChild(name):WaitForChild("Bot") :: InputBinding
		binding:Fire(true)
		task.delay(0.1, function()
			binding:Fire(false)
		end)
	end
	-- What the attacker is told about its own swing: a prediction, which may change
	task.spawn(function()
		while not DuelView.rootOf("Player2") do
			task.wait(0.1)
		end
		local root = DuelView.rootOf("Player2") :: BasePart
		root:GetAttributeChangedSignal("Dealt"):Connect(function()
			DuelView.log(`{Players.LocalPlayer.Name} dealt {root:GetAttribute("Dealt")}`)
		end)
		task.wait(Config.duel.swings * 1.75 + 5)
		local other =
			DuelView.rootOf(if Players.LocalPlayer.Name == "Player1" then "Player2" else "Player1") :: BasePart
		DuelView.log(
			`{Players.LocalPlayer.Name} resimulated={resimulated} corrected={corrected} farthest={farthest}`
				.. ` otherPlayer={RunService:GetPredictionStatus(other).Name} mode={Workspace.AuthorityMode.Name}`
		)
	end)
	DuelView.start({
		now = time,
		attack = function()
			tap("Attack")
		end,
		roll = function()
			tap("Roll")
		end,
		move = function(way)
			context.Move.Bot:Fire(way)
		end,
	})
end

return DuelAuthority
