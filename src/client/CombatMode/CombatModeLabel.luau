--!strict
-- Red text on the left while in combat, with a countdown when leaving. Studio only for now.
-- Built in code because it is a testing aid, not part of the game's UI layout.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.CombatMode)
local CombatModeClient = require(script.Parent.CombatModeClient)
local CombatModeLogic = require(script.Parent.CombatModeLogic)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local CombatModeLabel = {}

function CombatModeLabel.start()
	if not RunService:IsStudio() then
		return
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = "CombatModeDebug"
	screen.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.new(0, 16, 0.5, 0)
	label.Size = UDim2.fromOffset(280, 28)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(230, 50, 50)
	label.TextSize = 22
	label.TextXAlignment = Enum.TextXAlignment.Left
	label:SetAttribute(ScreenUI.CLICK_THROUGH, true) -- so it does not swallow clicks to move
	label.Parent = screen

	local function render()
		local text = CombatModeLogic.label(
			CombatModeClient.isInCombat(),
			CombatModeClient.getLeaveAt(),
			Workspace:GetServerTimeNow(),
			Config.leaveDelay
		)
		label.Visible = text ~= nil
		label.Text = text or ""
	end

	-- The number changes with time, not with an attribute, so redraw every frame, but only while leaving
	local countdown: RBXScriptConnection? = nil
	CombatModeClient.observe(function()
		local leaving = CombatModeClient.getLeaveAt() ~= nil
		if leaving and not countdown then
			countdown = RunService.RenderStepped:Connect(render)
		elseif not leaving and countdown then
			countdown:Disconnect()
			countdown = nil
		end
		render()
	end)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return CombatModeLabel
