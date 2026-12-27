--!strict
-- Outlines the model under the mouse. It knows nothing about NPCs: what counts is up to the picker.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Highlight)
local RotationInput = require(script.Parent.Parent.Camera.RotationInput)
local ClickToMove = require(script.Parent.Parent.Movement.ClickToMove)

local HoverHighlight = {}

-- pick returns the interactable model under a ray. Nothing is outlined while isSuppressed returns true.
function HoverHighlight.start(pick: (Ray) -> Model?, isSuppressed: () -> boolean)
	-- One instance, moved from model to model: Roblox only draws a limited number of highlights
	local highlight = Instance.new("Highlight")
	highlight.Name = "HoverHighlight"
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color3.fromRGB(table.unpack(Config.outlineColor))
	highlight.OutlineTransparency = Config.outlineTransparency
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = workspace

	-- Roblox's own UI, such as chat, is only reported through gameProcessed
	local overRobloxUi = false
	UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			overRobloxUi = gameProcessed
		end
	end)

	local function target(): Model?
		if not UserInputService.MouseEnabled or overRobloxUi or RotationInput.isDragging() or isSuppressed() then
			return nil
		end
		local ray = ClickToMove.pickRay()
		return if ray then pick(ray) else nil
	end

	-- Checked every frame, because the model can move or disappear under a still mouse.
	-- After the camera, so the ray uses this frame's view
	RunService:BindToRenderStep("HoverHighlight", Enum.RenderPriority.Camera.Value + 3, function()
		local model = target()
		highlight.Adornee = model
		highlight.Enabled = model ~= nil
	end)
end

return HoverHighlight
