--!strict
-- The weight in combat movement: a quick build-up of speed when a key is pressed, and a short glide once every key is
-- released. Plain numbers only, so it can be tested without Roblox.

local MomentumLogic = {}

export type Settings = {
	startSpeed: number, -- share of full speed on the first frame
	startTime: number, -- seconds from there to full speed
	stopTime: number, -- seconds from full speed to a halt
}

export type State = {
	share: number, -- of full speed
	x: number, -- the world direction last moved in, slowed by its own speed share (sideways, backward)
	z: number,
}

MomentumLogic.still = table.freeze({ share = 0, x = 0, z = 0 }) :: State

-- x and z are what the keys ask for, both zero with none held
function MomentumLogic.step(state: State, x: number, z: number, deltaTime: number, settings: Settings): State
	if x ~= 0 or z ~= 0 then
		local gain = (1 - settings.startSpeed) * deltaTime / settings.startTime
		-- The frame that starts a move shows startSpeed itself
		local share = if state.share < settings.startSpeed then settings.startSpeed else state.share + gain
		return { share = math.min(1, share), x = x, z = z }
	end
	local share = state.share - deltaTime / settings.stopTime
	if share <= 0 then
		return MomentumLogic.still
	end
	return { share = share, x = state.x, z = state.z }
end

-- Already moving at this velocity, such as when a fight begins during a run
function MomentumLogic.carry(velocityX: number, velocityZ: number, fullSpeed: number): State
	local speed = math.sqrt(velocityX * velocityX + velocityZ * velocityZ)
	if fullSpeed <= 0 or speed < 1e-3 then
		return MomentumLogic.still
	end
	return { share = math.min(1, speed / fullSpeed), x = velocityX / speed, z = velocityZ / speed }
end

return MomentumLogic
