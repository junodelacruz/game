--!strict
-- The client half of the duel that both approaches share: the bots, the drawn blade and the event log.
-- Everything is read from attributes on the two root parts. Player2 attacks. Player1 defends.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)

local DuelView = {}

export type Controls = {
	now: () -> number, -- the clock SwingAt and RollAt are written in
	attack: () -> (),
	roll: () -> (),
	move: (Vector2) -> (),
}

local lines: { string } = {}

-- All windows run on one computer, so its clock compares them
local function log(text: string)
	table.insert(lines, `{DateTime.now().UnixTimestampMillis} {text}`)
end
DuelView.log = log

function DuelView.isBot(name: string): boolean
	return name == "Player2" or ReplicatedStorage.Trial:GetAttribute("BotDefends") == true
end

local function rootOf(name: string): BasePart?
	local player = Players:FindFirstChild(name) :: Player?
	local character = player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
DuelView.rootOf = rootOf

-- Where a player faces: along the camera, except that the attacker bot faces a person who defends
function DuelView.aim(name: string, look: Vector3): Vector3
	local flat = look * Vector3.new(1, 0, 1)
	local me, other = rootOf("Player2"), rootOf("Player1")
	if name == "Player2" and not DuelView.isBot("Player1") and me and other then
		flat = (other.Position - me.Position) * Vector3.new(1, 0, 1)
	end
	return if flat.Magnitude > 0.01 then flat.Unit else -Vector3.zAxis
end

local function attribute(root: BasePart, name: string): number
	return root:GetAttribute(name) :: number? or -100
end

local function drawing(name: string): (number) -> ()
	local blade = Instance.new("Part")
	blade.Anchored = true
	blade.CanCollide = false
	blade.CanQuery = false
	blade.Size = Vector3.new(0.3, 0.3, 7)
	blade.Color = Color3.new(1, 1, 1)
	blade.Parent = Workspace
	local highlight = Instance.new("Highlight")
	highlight.OutlineTransparency = 1
	local shownResult: string? = nil
	local shownAt = -100
	return function(now)
		local root = rootOf(name)
		if not root then
			return
		end
		highlight.Parent = root.Parent
		local elapsed, hitTime = now - attribute(root, "SwingAt"), attribute(root, "SwingHit")
		local progress = elapsed / hitTime
		local swinging = hitTime > 0 and elapsed >= 0 and elapsed < hitTime + 0.2
		blade.Transparency = if swinging then 0 else 1
		-- Raised to the side until halfway, then through to the front at the moment of the hit
		local angle = if progress < 0.5 then 110 else 110 - 220 * (progress - 0.5)
		blade.CFrame = root.CFrame * CFrame.Angles(0, math.rad(-math.max(angle, -60)), 0) * CFrame.new(0, 0.5, -4.5)

		local result = root:GetAttribute("Taken") :: string?
		if result ~= shownResult then
			shownResult, shownAt = result, os.clock()
		end
		local rolling = now - attribute(root, "RollAt") < Config.duel.roll.duration
		local recent = os.clock() - shownAt < 0.25
		highlight.FillTransparency = if recent or rolling then 0.3 else 1
		highlight.FillColor = if recent
				and result
				and result:find("hit")
			then Color3.new(1, 0, 0)
			elseif recent then Color3.new(0, 1, 0)
			else Color3.new(0.3, 0.5, 1)
	end
end

local function watch(now: number, seen: { [string]: any }, me: string)
	local attacker, defender = rootOf("Player2"), rootOf("Player1")
	if not attacker or not defender then
		return
	end
	for label, value in
		{
			swing = attacker:GetAttribute("Swing"),
			roll = defender:GetAttribute("Rolls"),
			result = defender:GetAttribute("Taken"),
		} :: { [string]: any }
	do
		if seen[label] ~= value then
			seen[label] = value
			local at = if label == "swing" then attribute(attacker, "SwingAt") else now
			log(string.format("%s sees %s %s age=%.3f", me, label, tostring(value), now - at))
		end
	end
	if os.clock() - (seen.sampled or 0) >= 0.05 then
		seen.sampled = os.clock()
		log(
			string.format(
				"%s pos %.2f %.2f %.2f %.2f",
				me,
				defender.Position.X,
				defender.Position.Z,
				attacker.Position.X,
				attacker.Position.Z
			)
		)
	end
end

local function attackerBot(controls: Controls)
	local random = Random.new(7)
	for swing = 1, if ReplicatedStorage.Trial:GetAttribute("BotDefends") then Config.duel.swings else 200 do
		log(`Player2 press {swing}`)
		controls.attack()
		task.wait(Config.duel.gap + random:NextNumber() * Config.duel.gapSpread)
	end
end

-- Runs from side to side, and rolls a set time before the blade arrives, or at once if it is seen later than that
local function defenderBot(controls: Controls): () -> ()
	local answered = 0
	local direction = 0
	return function()
		local attacker = rootOf("Player2")
		local swing = attacker and attacker:GetAttribute("Swing") :: number?
		local side = if os.clock() % 2.4 < 1.2 then 1 else -1
		if side ~= direction then
			direction = side
			controls.move(Vector2.new(side, 0))
		end
		if not attacker or not swing or swing == answered then
			return
		end
		local hitAt = attribute(attacker, "SwingAt") + attribute(attacker, "SwingHit")
		local lead = Config.leads[(swing - 1) // 2 % #Config.leads + 1]
		local now = controls.now()
		if now >= hitAt - lead then
			answered = swing
			log(string.format("Player1 press %d lead=%.2f before=%.3f", swing, lead, hitAt - now))
			controls.roll()
		end
	end
end

-- Keeps the attacker bot in reach of a person who defends
local function chase(controls: Controls)
	local me, other = rootOf("Player2"), rootOf("Player1")
	if me and other then
		local apart = (me.Position - other.Position).Magnitude
		controls.move(Vector2.new(0, if apart > 7 then 1 elseif apart < 5 then -1 else 0))
	end
end

function DuelView.start(controls: Controls)
	local me = Players.LocalPlayer.Name
	repeat
		task.wait(0.1)
	until rootOf("Player1") and rootOf("Player2")
	local drawFirst, drawSecond = drawing("Player1"), drawing("Player2")
	local defend = if me == "Player1" and DuelView.isBot(me) then defenderBot(controls) else nil
	local seen: { [string]: any } = {}
	task.wait(5)
	RunService.RenderStepped:Connect(function()
		local now = controls.now()
		watch(now, seen, me)
		drawFirst(now)
		drawSecond(now)
		if defend then
			defend()
		elseif me == "Player2" and not DuelView.isBot("Player1") then
			chase(controls)
		end
	end)
	task.wait(1)
	log(string.format("%s ping=%.3f", me, Players.LocalPlayer:GetNetworkPing()))
	if me == "Player2" then
		attackerBot(controls)
	else
		task.wait(Config.duel.swings * (Config.duel.gap + Config.duel.gapSpread / 2))
	end
	task.wait(1.5)
	local report = ReplicatedStorage:WaitForChild("DuelReport") :: RemoteEvent
	report:FireServer(table.concat(lines, "\n"))
end

-- Server: places the players and, once both bots reported, ends the test with every line of the log
function DuelView.serve()
	local report = Instance.new("RemoteEvent")
	report.Name = "DuelReport"
	report.Parent = ReplicatedStorage
	local count = 0
	report.OnServerEvent:Connect(function(_, text)
		table.insert(lines, text)
		count += 1
		if count == 2 and ReplicatedStorage.Trial:GetAttribute("BotDefends") then
			(game :: any):GetService("StudioTestService"):EndTest(table.concat(lines, "\n"))
		end
	end)
	local function place(player: Player)
		local function onCharacter(character: Model)
			task.wait(0.5)
			character:PivotTo(CFrame.new(0, 3, if player.Name == "Player1" then 0 else -7))
		end
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			onCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(place)
	for _, player in Players:GetPlayers() do
		task.spawn(place, player)
	end
	local seen: { [string]: any } = {}
	RunService.Heartbeat:Connect(function()
		watch(0, seen, "server")
	end)
end

return DuelView
