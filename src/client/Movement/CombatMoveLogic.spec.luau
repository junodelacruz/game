--!strict
local CombatMoveLogic = require("./CombatMoveLogic")

local function assertDirection(inputX: number, inputY: number, yaw: number, x: number, z: number)
	local actualX, actualZ = CombatMoveLogic.direction(inputX, inputY, yaw)
	assert(math.abs(actualX - x) < 0.01 and math.abs(actualZ - z) < 0.01, `got {actualX}, {actualZ}`)
end

local function assertScale(inputX: number, inputY: number, scale: number)
	local actual = CombatMoveLogic.speedScale(inputX, inputY, 0.85, 0.7)
	assert(math.abs(actual - scale) < 1e-6, `got {actual}`)
end

return {
	["forward follows the camera"] = function()
		assertDirection(0, 1, 0, 0, -1)
		assertDirection(0, 1, 90, -1, 0)
	end,
	["right is to the camera's right"] = function()
		assertDirection(1, 0, 0, 1, 0)
		assertDirection(1, 0, 90, 0, -1)
	end,
	["diagonals are no faster"] = function()
		assertDirection(1, 1, 0, 0.707, -0.707)
	end,
	["forward is full speed, sideways and backward slower"] = function()
		assertScale(0, 1, 1)
		assertScale(1, 0, 0.85)
		assertScale(-1, 0, 0.85)
		assertScale(0, -1, 0.7)
	end,
	["diagonals are in between"] = function()
		assertScale(1, 1, 0.925)
		assertScale(-1, -1, 0.775)
	end,
	["forward counts with or without left or right, nothing else does"] = function()
		assert(CombatMoveLogic.isForward(1), "W, also with A or D")
		assert(not CombatMoveLogic.isForward(0), "strafing or standing")
		assert(not CombatMoveLogic.isForward(-1), "backwards")
	end,
	["no input does not move"] = function()
		assertDirection(0, 0, 45, 0, 0)
	end,
}
