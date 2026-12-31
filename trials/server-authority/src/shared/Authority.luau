--!strict
-- The same swing and dodge run under Server Authority: both sides simulate them from Input Actions and attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Judge = require(script.Parent.Judge)
local Log = require(script.Parent.Log)

local ROLL = { duration = 0.5, distance = 12, startSpeed = 1.5 }

local Authority = {}

-- A trial setting, set on the Trial folder in Edit: true makes only the server know when the next swing starts
local function serverDecides(): boolean
	return (script.Parent :: Instance):GetAttribute("ServerDecides") == true
end

local function leadOf(id: number): number
	return Config.leads[(id - 1) % #Config.leads + 1]
end

local ready = false -- server only
local history: { [number]: Vector3 } = {} -- client only, where each step put the character
local resimulated, maxCorrection = 0, 0
local logged: { [number]: boolean } = {}

local function simulatePlayer(player: Player, enemy: BasePart, now: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local context = player:FindFirstChild("TrialContext")
	if not root or not humanoid or not context then
		return
	end
	if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then
		return
	end

	local dodge = context:FindFirstChild("TrialDodge") :: InputAction?
	local attack = context:FindFirstChild("TrialAttack") :: InputAction?
	if not dodge or not attack then
		return
	end
	local id = enemy:GetAttribute("SwingId") :: number? or 0
	local start = enemy:GetAttribute("SwingStart") :: number? or 0

	local held = dodge:GetState() == true
	local wasHeld = root:GetAttribute("DodgeWasHeld") == true
	local dodgeAt = root:GetAttribute("DodgeAt") :: number? or -100
	if held and not wasHeld and now - dodgeAt >= Config.cooldown then
		dodgeAt = now
		if RunService:IsServer() then
			Log.line(string.format("press %d serverLate=%.3f", id, now - (start + Config.windUp - leadOf(id))))
		end
	end
	root:SetAttribute("DodgeWasHeld", held)
	root:SetAttribute("DodgeAt", dodgeAt)

	-- The roll. Humanoid:Move from a script did not move the character here, so this sets the velocity.
	local elapsed = now - dodgeAt
	if elapsed < ROLL.duration then
		local share = ROLL.startSpeed + (2 - 2 * ROLL.startSpeed) * (elapsed / ROLL.duration)
		root.AssemblyLinearVelocity = Vector3.new(
			ROLL.distance / ROLL.duration * share * (if id % 2 == 0 then 1 else -1),
			root.AssemblyLinearVelocity.Y,
			0
		)
	end

	local attackHeld = attack:GetState() == true
	local attackWas = root:GetAttribute("AttackWasHeld") == true
	local landsAt = root:GetAttribute("AttackLandsAt") :: number? or 0
	if attackHeld and not attackWas and landsAt == 0 then
		landsAt = now + Config.attackHitTime
	elseif landsAt > 0 and now >= landsAt then
		landsAt = 0
		enemy:SetAttribute("Hits", (enemy:GetAttribute("Hits") :: number? or 0) + 1)
	end
	root:SetAttribute("AttackWasHeld", attackHeld)
	root:SetAttribute("AttackLandsAt", landsAt)

	if id > 0 and now >= start + Config.windUp and (root:GetAttribute("JudgedId") or 0) ~= id then
		local dodged = Judge.protects(dodgeAt, start + Config.windUp, Config.window)
		root:SetAttribute("JudgedId", id)
		root:SetAttribute("Result", `{id}:{dodged}`)
		if RunService:IsServer() and not logged[id] then
			logged[id] = true
			Log.line(string.format("swing %d lead=%.2f dodged=%s", id, leadOf(id), tostring(dodged)))
		end
	end

	if RunService:IsClient() then
		local key = math.floor(now * 60 + 0.5)
		local before = history[key]
		if RunService:IsResimulating() then
			resimulated += 1
			if before then
				maxCorrection = math.max(maxCorrection, (root.Position - before).Magnitude)
			end
		end
		history[key] = root.Position
	end
end

local function simulate()
	local enemy = Workspace:FindFirstChild("TrialEnemy") :: BasePart?
	if not enemy or RunService:GetPredictionStatus(enemy) == Enum.PredictionStatus.None then
		return
	end
	local now = time()

	if RunService:IsServer() and ready and not enemy:GetAttribute("StartAt") then
		enemy:SetAttribute("StartAt", now + 1)
	end
	local startAt = enemy:GetAttribute("StartAt") :: number?
	if startAt and now >= startAt and (RunService:IsServer() or not serverDecides()) then
		local id = (now - startAt) // Config.period + 1
		if id <= Config.swings then
			enemy:SetAttribute("SwingId", id)
			enemy:SetAttribute("SwingStart", startAt + (id - 1) * Config.period)
		elseif RunService:IsServer() and not logged[0] then
			logged[0] = true
			Log.line("done")
		end
	end

	for _, player in Players:GetPlayers() do
		simulatePlayer(player, enemy, now)
	end
end

local function addContext(player: Player)
	local context = Instance.new("InputContext")
	context.Name = "TrialContext"
	for name, key in { TrialDodge = Enum.KeyCode.Q, TrialAttack = Enum.KeyCode.E } do
		local action = Instance.new("InputAction")
		action.Name = name
		local keyboard = Instance.new("InputBinding")
		keyboard.KeyCode = key
		keyboard.Parent = action
		local scripted = Instance.new("InputBinding")
		scripted.Name = "Bot"
		scripted.Type = Enum.InputBindingType.Scriptable
		scripted.Parent = action
		action.Parent = context
	end
	context.Parent = player
end

function Authority.server()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "TrialRemote"
	remote.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(function()
		ready = true
	end)
	Players.PlayerAdded:Connect(addContext)
	for _, player in Players:GetPlayers() do
		addContext(player)
	end
	RunService:BindToSimulation(simulate, Enum.StepFrequency.Hz60)
end

function Authority.client()
	local player = Players.LocalPlayer
	local enemy = Workspace:WaitForChild("TrialEnemy") :: BasePart
	RunService:SetPredictionMode(enemy, Enum.PredictionMode.On)
	local context = player:WaitForChild("TrialContext")
	local dodgeBot = context:WaitForChild("TrialDodge"):WaitForChild("Bot") :: InputBinding
	local attackBot = context:WaitForChild("TrialAttack"):WaitForChild("Bot") :: InputBinding
	RunService:BindToSimulation(simulate, Enum.StepFrequency.Hz60)

	local seen, pressed, attacked, finished = 0, 0, 0, 0
	local firstResult: { [number]: string } = {}
	local attackPressedAt: number? = nil

	enemy:GetAttributeChangedSignal("Hits"):Connect(function()
		if attackPressedAt then
			Log.line(string.format("attack pressToDamage=%.3f", os.clock() - attackPressedAt))
			attackPressedAt = nil
		end
	end)

	local function tap(binding: InputBinding)
		binding:Fire(true)
		task.delay(0.1, function()
			binding:Fire(false)
		end)
	end

	RunService.RenderStepped:Connect(function()
		local id = enemy:GetAttribute("SwingId") :: number?
		local start = enemy:GetAttribute("SwingStart") :: number?
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local result = root:GetAttribute("Result") :: string?
			local parts = if result then result:split(":") else nil
			local judged = parts and tonumber(parts[1])
			if parts and judged then
				if not firstResult[judged] then
					firstResult[judged] = parts[2]
					Log.line(`firstSeen {judged} dodged={parts[2]}`)
				elseif firstResult[judged] ~= parts[2] then
					firstResult[judged] = parts[2]
					Log.line(`CHANGED {judged} dodged={parts[2]}`)
				end
			end
		end
		if not id or not start then
			return
		end
		local now = time()
		if id ~= seen then
			seen = id
			Log.line(string.format("seen %d startSeenLate=%.3f", id, now - start))
		end
		local hitAt = start + Config.windUp
		if pressed ~= id and now >= hitAt - leadOf(id) and now < hitAt + 0.2 then
			pressed = id
			Log.line(string.format("bot %d pressLate=%.3f", id, now - (hitAt - leadOf(id))))
			tap(dodgeBot)
		end
		if attacked ~= id and now >= hitAt + 0.6 then
			attacked = id
			attackPressedAt = os.clock()
			tap(attackBot)
		end
		if id == Config.swings and finished == 0 and now >= hitAt + 1.4 then
			finished = 1
			Log.line(string.format("resimulatedSteps=%d maxCorrection=%.2f", resimulated, maxCorrection))
		end
	end)

	task.wait(4)
	local remote = ReplicatedStorage:WaitForChild("TrialRemote") :: RemoteEvent
	remote:FireServer()
end

return Authority
