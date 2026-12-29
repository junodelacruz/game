--!strict
-- Pure WASD math. Plain numbers only, so it can be tested without Roblox.

local CombatMoveLogic = {}

-- World x and z to move toward. inputX is right, inputY is forward, yaw is the camera's in degrees
-- (0 looks along -Z). Never longer than 1, so diagonals are no faster.
function CombatMoveLogic.direction(inputX: number, inputY: number, yaw: number): (number, number)
	local angle = math.rad(yaw)
	local x = inputX * math.cos(angle) - inputY * math.sin(angle)
	local z = -inputX * math.sin(angle) - inputY * math.cos(angle)
	local length = math.max(1, math.sqrt(x * x + z * z))
	return x / length, z / length
end

return CombatMoveLogic
