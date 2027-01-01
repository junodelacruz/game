--!strict
-- The sparks or flash, sound, shake and screen warp of a blocked or parried hit and of a stun, on every client. The
-- server says which.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Guard)
local GuardRules = require(ReplicatedStorage.Shared.Guard.GuardRules)
local StunConfig = require(ReplicatedStorage.Shared.Config.Stun)
local ScreenPunch = require(script.Parent.Parent.Camera.ScreenPunch)
local AttackSound = require(script.Parent.AttackSound)
local GuardSparkView = require(script.Parent.GuardSparkView)
local HitView = require(script.Parent.HitView)

local GuardVfx = {}

-- What this screen already showed for its own character, by attacker, so the server's answer does not show it twice
local shown: { [Instance]: { outcome: string, at: number } } = setmetatable({}, { __mode = "k" }) :: any
local REPEAT_WITHIN = 1 -- seconds; the answer is later than the blade by the server's wait and two trips

local defended: ((outcome: string) -> ())? = nil

local function show(defender: Model?, attacker: BasePart?, outcome: string)
	local root = defender and defender:FindFirstChild("HumanoidRootPart")
	local feedback = (Config.feedback :: any)[outcome]
	if not defender or not root or not root:IsA("BasePart") or not feedback then
		return
	end
	if not AttackSound.guard(root, outcome) then
		AttackSound.hit(root, feedback.sound)
	end
	-- The attacker may not have streamed in; the effects need a side to come from
	if feedback.sparks then
		GuardSparkView.play(defender, root, attacker or root, outcome)
	end
	if feedback.flash then
		HitView.play(root, attacker or root, feedback.flash)
	end
	-- The local player's camera, when their guard met a blow, and when an enemy's guard parried or broke under theirs
	local character = Players.LocalPlayer.Character
	local mine = defender == character or (outcome ~= "block" and attacker ~= nil and attacker.Parent == character)
	if mine then
		ScreenPunch.play(feedback.punch)
	end
	if defended and defender == Players.LocalPlayer.Character then
		defended(outcome)
	end
end

local function onResult(defender: Model?, attacker: BasePart?, outcome: string)
	-- A stun only sounds and warps here; its clip and the rest come with the hit
	if outcome == StunConfig.outcome then
		local root = defender and defender:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			AttackSound.stun(root)
		end
		-- Your own stun, or one your blow gave
		local character = Players.LocalPlayer.Character
		if character and (defender == character or (attacker ~= nil and attacker.Parent == character)) then
			ScreenPunch.play("stagger")
		end
		return
	end
	if defender and defender == Players.LocalPlayer.Character and attacker then
		if GuardRules.isRepeat(shown[attacker], outcome, os.clock(), REPEAT_WITHIN) then
			shown[attacker] = nil
			return
		end
	end
	show(defender, attacker, outcome)
end

-- Calls callback with the outcome whenever this screen shows a blow that the local character's guard met
function GuardVfx.onDefended(callback: (outcome: string) -> ())
	defended = callback
end

-- Shows a block or parry of the local character's before the server says so; see GuardPredict
function GuardVfx.predict(defender: Model, attacker: BasePart, outcome: string)
	shown[attacker] = { outcome = outcome, at = os.clock() }
	show(defender, attacker, outcome)
end

-- Waits for the server's remote, so start it last
function GuardVfx.start()
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local remote = folder:WaitForChild(Config.remotes.result) :: RemoteEvent
	remote.OnClientEvent:Connect(onResult)
end

return GuardVfx
