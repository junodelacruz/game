--!strict
-- Today's approach: the server runs the enemy, the client tells it about presses through a remote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)
local Judge = require(script.Parent.Judge)
local Log = require(script.Parent.Log)

local ANIMATION = "rbxassetid://507771019" -- a Roblox dance, only used to see when the client draws each moment

local Classic = {}

local function leadOf(id: number): number
	return Config.leads[((id - 1) // 2) % #Config.leads + 1]
end

-- Odd swings: the bot answers the replicated animation. Even: it answers the server's clock.
local function variantOf(id: number): string
	return if id % 2 == 1 then "anim" else "clock"
end

function Classic.server()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "TrialRemote"
	remote.Parent = ReplicatedStorage

	local arrived: { [number]: number } = {}
	local claims: { [number]: number } = {}
	local started = false

	local rig =
		Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	rig.Name = "Rig"
	rig:PivotTo(CFrame.new(8, 3, -10))
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	rig:SetAttribute("SwingId", 0)
	rig:SetAttribute("Hits", 0)
	rig.Parent = Workspace
	local animator = (rig:FindFirstChildOfClass("Humanoid") :: Humanoid):FindFirstChildOfClass("Animator") :: Animator
	local animation = Instance.new("Animation")
	animation.AnimationId = ANIMATION
	local track = animator:LoadAnimation(animation)

	local function run()
		for id = 1, Config.swings do
			local startedAt = Workspace:GetServerTimeNow()
			local hitAt = startedAt + Config.windUp
			rig:SetAttribute("HitAt", hitAt)
			rig:SetAttribute("SwingId", id)
			track:Play(0)
			task.wait(Config.windUp + Config.cap + 0.6)
			local lead = leadOf(id)
			local at, claim = arrived[id], claims[id]
			Log.line(
				string.format(
					"swing %d %s lead=%.2f arriveLate=%s claimLate=%s today=%s capped=%s",
					id,
					variantOf(id),
					lead,
					if at then string.format("%.3f", at - (hitAt - lead)) else "none",
					if claim then string.format("%.3f", claim - (hitAt - lead)) else "none",
					tostring(Judge.protects(at, hitAt, Config.window)),
					tostring(Judge.capped(at, claim, hitAt, Config.window, Config.cap))
				)
			)
			track:Stop(0)
			task.wait(Config.period - Config.windUp - Config.cap - 0.6)
		end
		Log.line("done")
	end

	remote.OnServerEvent:Connect(function(_, kind: unknown, id: unknown, claim: unknown)
		if kind == "ready" and not started then
			started = true
			task.spawn(run)
		elseif kind == "dodge" and type(id) == "number" and type(claim) == "number" then
			arrived[id] = Workspace:GetServerTimeNow()
			claims[id] = claim
		elseif kind == "attack" then
			task.delay(Config.attackHitTime, function()
				rig:SetAttribute("Hits", (rig:GetAttribute("Hits") :: number) + 1)
			end)
		end
	end)
end

function Classic.client()
	local remote = ReplicatedStorage:WaitForChild("TrialRemote") :: RemoteEvent
	local rig = Workspace:WaitForChild("Rig")
	local animator = rig:WaitForChild("Humanoid"):WaitForChild("Animator") :: Animator

	local seen, pressed, drawn, attacked = 0, 0, 0, 0
	local attackPressedAt: number? = nil

	rig:GetAttributeChangedSignal("Hits"):Connect(function()
		if attackPressedAt then
			Log.line(string.format("attack pressToDamage=%.3f", os.clock() - attackPressedAt))
			attackPressedAt = nil
		end
	end)

	RunService.RenderStepped:Connect(function()
		local id = rig:GetAttribute("SwingId") :: number?
		local hitAt = rig:GetAttribute("HitAt") :: number?
		if not id or id == 0 or not hitAt then
			return
		end
		local now = Workspace:GetServerTimeNow()
		if id ~= seen then
			seen = id
			Log.line(string.format("seen %d startSeenLate=%.3f", id, now - (hitAt - Config.windUp)))
		end
		local track: AnimationTrack? = nil
		for _, playing in animator:GetPlayingAnimationTracks() do
			if playing.Animation and playing.Animation.AnimationId == ANIMATION then
				track = playing
			end
		end
		local position = if track then track.TimePosition else 0
		if drawn ~= id and position >= Config.windUp and position < Config.windUp + 0.6 then
			drawn = id
			Log.line(string.format("drawn %d contactDrawnLate=%.3f", id, now - hitAt))
		end
		if pressed ~= id then
			local lead = leadOf(id)
			local due
			if variantOf(id) == "clock" then
				due = now >= hitAt - lead
			else
				due = position >= Config.windUp - lead and position < Config.windUp + 0.3
			end
			if due then
				pressed = id
				remote:FireServer("dodge", id, now)
			end
		end
		if attacked ~= id and now >= hitAt + 0.6 then
			attacked = id
			attackPressedAt = os.clock()
			remote:FireServer("attack")
		end
	end)

	task.wait(4)
	remote:FireServer("ready")
end

return Classic
