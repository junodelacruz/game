--!strict
-- The draw key, and telling the server when a conversation starts and ends.
-- The server moves the sword and has the last word; see docs/systems/sword.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Sword)
local NpcInteraction = require(script.Parent.Parent.Interaction.NpcInteraction)
local Typing = require(script.Parent.Parent.UI.Typing)
local SwordInputLogic = require(script.Parent.SwordInputLogic)

local SwordInput = {}

local player = Players.LocalPlayer
local inDialogue = false

local function createDrawAction(): InputAction
	local context = Instance.new("InputContext")
	context.Name = "SwordInput"

	local action = Instance.new("InputAction")
	action.Name = "ToggleDrawn"
	action.Parent = context

	local binding = Instance.new("InputBinding")
	binding.KeyCode = (Enum.KeyCode :: any)[Config.drawKey]
	binding.Parent = action

	context.Parent = ReplicatedStorage
	return action
end

-- Waits for the server's remotes, so start it last
function SwordInput.start()
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local setDrawn = folder:WaitForChild(Config.remotes.setDrawn) :: RemoteEvent
	local setInDialogue = folder:WaitForChild(Config.remotes.setInDialogue) :: RemoteEvent

	local function talking(value: boolean)
		inDialogue = value
		setInDialogue:FireServer(value)
	end
	NpcInteraction.started:Connect(function()
		talking(true)
	end)
	NpcInteraction.ended:Connect(function()
		talking(false)
	end)

	createDrawAction().Pressed:Connect(function()
		local character = player.Character
		local drawn = character and character:GetAttribute(Config.drawnAttribute)
		local request = SwordInputLogic.request(drawn, Typing.isTyping(), inDialogue)
		if request ~= nil then
			setDrawn:FireServer(request)
		end
	end)
end

return SwordInput
