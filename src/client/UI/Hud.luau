--!strict
-- Puts the combat state on the HUD. Elements built in Studio are found by their tags (Config/Hud); a widget that has
-- none shows a plain placeholder. See docs/systems/hud.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Hud)
local AttackConfig = require(ReplicatedStorage.Shared.Config.Attack)
local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local GuardConfig = require(ReplicatedStorage.Shared.Config.Guard)
local DashRules = require(ReplicatedStorage.Shared.Attack.DashRules)
local AttackInput = require(script.Parent.Parent.Attack.AttackInput)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local CombatModeLogic = require(script.Parent.Parent.CombatMode.CombatModeLogic)
local DodgeInput = require(script.Parent.Parent.Dodge.DodgeInput)
local HudLogic = require(script.Parent.HudLogic)
local HudPlaceholders = require(script.Parent.HudPlaceholders)
local ScreenUI = require(script.Parent.ScreenUI)
local Tagged = require(script.Parent.Tagged)

local Hud = {}

local player = Players.LocalPlayer
local function health(): HudLogic.View
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return HudLogic.health(humanoid and humanoid.Health, humanoid and humanoid.MaxHealth)
end

local widgets: { { tag: string, read: () -> HudLogic.View } } = {
	{ tag = Config.widgets.health, read = health },
	{
		tag = Config.widgets.stamina,
		read = function()
			return HudLogic.stamina(DodgeInput.stamina(), DodgeConfig.stamina.max)
		end,
	},
	{
		tag = Config.widgets.stagger,
		read = function()
			local meter = GuardConfig.stagger
			return HudLogic.stagger(
				CombatModeClient.isInCombat(),
				player:GetAttribute(meter.valueAttribute),
				player:GetAttribute(meter.brokenAtAttribute),
				Workspace:GetServerTimeNow(),
				meter.max,
				meter.breakCooldown
			)
		end,
	},
	{
		tag = Config.widgets.dash,
		read = function()
			local left, ready = AttackInput.dash()
			return HudLogic.dash(left, ready, AttackConfig.dash.cooldown, DashRules.label(left, ready))
		end,
	},
	{
		tag = Config.widgets.combat,
		read = function()
			local now, leaveAt = Workspace:GetServerTimeNow(), CombatModeClient.getLeaveAt()
			local delay = CombatModeConfig.leaveDelay
			local label = CombatModeLogic.label(CombatModeClient.isInCombat(), leaveAt, now, delay)
			return HudLogic.combat(label, leaveAt, now, delay)
		end,
	},
}

-- So that the HUD does not swallow clicks to move. Buttons, and anything set in Studio, are left as they are.
local function clickThrough(root: GuiObject)
	local objects = root:GetDescendants()
	table.insert(objects, root)
	for _, object in objects do
		if object:IsA("GuiObject") and not object:IsA("GuiButton") then
			if object:GetAttribute(ScreenUI.CLICK_THROUGH) == nil then
				object:SetAttribute(ScreenUI.CLICK_THROUGH, true)
			end
		end
	end
end

local function apply(root: GuiObject, view: HudLogic.View)
	clickThrough(root)
	root.Visible = view.visible or root:GetAttribute(Config.attributes.always) == true
	root:SetAttribute(Config.attributes.share, view.share)
	root:SetAttribute(Config.attributes.state, view.state)
	for _, fill in Tagged.within(root, Config.fillTag) do
		-- The size it was built with is its size when full. Kept on the fill itself: a weak table keyed by instances
		-- drops entries while the instance still exists, and the shrunk size would be taken as full.
		local full = fill:GetAttribute(Config.attributes.fullSize)
		if typeof(full) ~= "UDim2" then
			full = fill.Size
			fill:SetAttribute(Config.attributes.fullSize, full)
		end
		local size = full :: UDim2
		local xScale, xOffset, yScale, yOffset = HudLogic.fillSize(
			view.share,
			fill:GetAttribute(Config.attributes.fillAxis),
			size.X.Scale,
			size.X.Offset,
			size.Y.Scale,
			size.Y.Offset
		)
		fill.Size = UDim2.new(xScale, xOffset, yScale, yOffset)
	end
	for _, label in Tagged.within(root, Config.textTag) do
		Tagged.setText(label, view.text)
	end
end

function Hud.start()
	local placeholders = HudPlaceholders.build()
	local robloxHealth = true

	RunService.RenderStepped:Connect(function()
		for _, widget in widgets do
			local view = widget.read()
			local styled = Tagged.onScreen(widget.tag)
			local placeholder = placeholders[widget.tag]
			-- A styled element can be one of the placeholders' own tags, so leave those out
			if placeholder then
				local own = table.find(styled, placeholder)
				if own then
					table.remove(styled, own)
				end
				if #styled == 0 then
					apply(placeholder, view)
				else
					placeholder.Visible = false
				end
			end
			for _, root in styled do
				apply(root, view)
			end
			-- Roblox's own health bar is the placeholder for health
			if widget.tag == Config.widgets.health and robloxHealth ~= (#styled == 0) then
				robloxHealth = #styled == 0
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, robloxHealth)
			end
		end
	end)
end

return Hud
