--!strict
-- The flash, sound and shake of a blocked or parried hit, on every client. The server says which.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Guard)
local CameraShake = require(script.Parent.Parent.Camera.CameraShake)
local AttackSound = require(script.Parent.AttackSound)
local HitView = require(script.Parent.HitView)

local GuardVfx = {}

local function onResult(defender: Model?, attacker: BasePart?, outcome: string)
	local root = defender and defender:FindFirstChild("HumanoidRootPart")
	local feedback = (Config.feedback :: any)[outcome]
	if not defender or not root or not root:IsA("BasePart") or not feedback then
		return
	end
	AttackSound.hit(root, feedback.sound)
	-- The attacker may not have streamed in; the flash needs a side to come from
	HitView.play(root, attacker or root, feedback.effect)
	if feedback.shake and defender == Players.LocalPlayer.Character then
		CameraShake.play(feedback.shake)
	end
end

-- Waits for the server's remote, so start it last
function GuardVfx.start()
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local remote = folder:WaitForChild(Config.remotes.result) :: RemoteEvent
	remote.OnClientEvent:Connect(onResult)
end

return GuardVfx
