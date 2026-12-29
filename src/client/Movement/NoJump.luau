--!strict
-- Turns jumping and climbing off for the local character, on every device.
-- The client owns its character's physics, so this is where it has to be set.

local Players = game:GetService("Players")

local NoJump = {}

local function disable(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	-- Blocks every source of a jump: keys, gamepad, touch and scripts
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	-- Otherwise walking into a rig counts as a ladder, and the character climbs it and gets stuck in the air
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	-- Mobile jumps by itself at obstacles unless this is off
	humanoid.AutoJumpEnabled = false
	-- With no jump strength, Roblox also hides the touch jump button
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
end

function NoJump.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(disable)
	if player.Character then
		task.spawn(disable, player.Character)
	end
end

return NoJump
