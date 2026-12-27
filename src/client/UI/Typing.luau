--!strict
-- Whether the keyboard is going into a text box, so keys should not also act in the game

local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Typing = {}

function Typing.isTyping(): boolean
	-- GetFocusedTextBox does not report Roblox's own text boxes, so ask the chat bar separately
	local chatBar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return UserInputService:GetFocusedTextBox() ~= nil or (chatBar ~= nil and chatBar.IsFocused)
end

return Typing
