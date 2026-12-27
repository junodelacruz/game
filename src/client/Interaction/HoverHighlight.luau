--!strict
-- Finds the model under the mouse, for Outlines to color. It knows nothing about NPCs: what counts is up to the picker.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local RotationInput = require(script.Parent.Parent.Camera.RotationInput)
local ClickToMove = require(script.Parent.Parent.Movement.ClickToMove)
local Outlines = require(script.Parent.Parent.Outline.Outlines)

local HoverHighlight = {}

-- pick returns the interactable model under a ray. Nothing counts as hovered while isSuppressed returns true.
function HoverHighlight.start(pick: (Ray) -> Model?, isSuppressed: () -> boolean)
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
		Outlines.setHovered(target())
	end)
end

return HoverHighlight
