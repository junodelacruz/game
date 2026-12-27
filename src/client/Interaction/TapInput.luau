--!strict
-- Touch input for talking to NPCs: reports short, still touches. It knows nothing about NPCs.
-- Touch is deferred, so this is untested. Known problems are listed in docs/systems/npc-dialogue.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Interaction)
local InteractionLogic = require(script.Parent.InteractionLogic)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local TapInput = {}

type Touch = { x: number, y: number, startedAt: number }

local touches: { [InputObject]: Touch } = {}

-- onTap gets the ray under each tap that did not land on UI
function TapInput.start(onTap: (Ray) -> ())
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local position = input.Position
		-- The thumbstick claims every touch in its area, so a tap on an NPC there arrives as processed
		if gameProcessed and not ScreenUI.isOverThumbstick(position.X, position.Y) then
			return
		end
		if ScreenUI.blocks(position.X, position.Y, true) then
			return
		end
		touches[input] = { x = position.X, y = position.Y, startedAt = os.clock() }
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		local touch = touches[input]
		if not touch then
			return
		end
		touches[input] = nil
		if input.UserInputState == Enum.UserInputState.Cancel then
			return
		end

		local x, y = input.Position.X, input.Position.Y
		local camera = workspace.CurrentCamera
		if camera and InteractionLogic.isTap(x - touch.x, y - touch.y, os.clock() - touch.startedAt, Config) then
			onTap(camera:ScreenPointToRay(x, y))
		end
	end)
end

return TapInput
