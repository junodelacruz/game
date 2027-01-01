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

-- Whether the input counts as running forwards: forward is held, with or without left or right
function CombatMoveLogic.isForward(inputY: number): boolean
	return inputY > 0
end

-- How much of full speed a direction of input gets while facing the camera: 1 forward, less sideways and backward,
-- blended on the diagonals. No input gives 1.
function CombatMoveLogic.speedScale(inputX: number, inputY: number, sideways: number, backward: number): number
	local squared = inputX * inputX + inputY * inputY
	if squared == 0 then
		return 1
	end
	local along = if inputY >= 0 then 1 else backward
	return (inputX * inputX * sideways + inputY * inputY * along) / squared
end

return CombatMoveLogic
