--!strict
-- The only code that switches camera and controls between noncombat, combat and conversation.
-- It follows the server's combat mode and never sets it. The rules are in PlayModeLogic.

local UserInputService = game:GetService("UserInputService")

local CameraController = require(script.Parent.Parent.Camera.CameraController)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local NpcInteraction = require(script.Parent.Parent.Interaction.NpcInteraction)
local ClickToMove = require(script.Parent.Parent.Movement.ClickToMove)
local CombatMovement = require(script.Parent.Parent.Movement.CombatMovement)
local PlayModeLogic = require(script.Parent.PlayModeLogic)

local PlayModeController = {}

local inConversation = false
local clickToMove = true

local function apply()
	local inCombat = CombatModeClient.isInCombat()
	local desktop = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	-- First, because entering combat can end a conversation, which changes the answer below
	NpcInteraction.setTalkBy(PlayModeLogic.decide(inCombat, inConversation, desktop).talkBy)

	local mode = PlayModeLogic.decide(inCombat, inConversation, desktop)
	CameraController.setMode(mode.camera)
	-- After the switch, which saves the view. Outside combat the next fight starts fresh.
	if not mode.combat then
		CombatCamera.forgetView()
	end
	CombatMovement.setEnabled(mode.wasd)
	-- Only on a change, because turning it off also cancels the current walk
	if mode.clickToMove ~= clickToMove then
		clickToMove = mode.clickToMove
		ClickToMove.setClickEnabled(clickToMove)
	end
end

-- Start after the camera modes, NpcInteraction and CombatMovement
function PlayModeController.start()
	NpcInteraction.started:Connect(function()
		inConversation = true
		apply()
	end)
	NpcInteraction.ended:Connect(function()
		inConversation = false
		apply()
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(apply)
	CombatModeClient.observe(apply)
end

return PlayModeController
