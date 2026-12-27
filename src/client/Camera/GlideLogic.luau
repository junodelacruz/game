--!strict
-- Pure math for smooth moves: easing, angles and the path of a camera glide.
-- Plain numbers only, so it runs under Lune as well as Roblox. Angles are in radians.

local GlideLogic = {}

export type Easing = "sine" | "cubic"
export type Vec = { x: number, y: number, z: number }
export type ArcSettings = { arcRise: number, arcSide: number }

-- Slow start, fast middle, slow end. t and the result go from 0 to 1.
function GlideLogic.ease(easing: Easing, t: number): number
	local x = math.clamp(t, 0, 1)
	if easing == "cubic" then
		return if x < 0.5 then 4 * x ^ 3 else 1 - (2 - 2 * x) ^ 3 / 2
	end
	return (1 - math.cos(math.pi * x)) / 2
end

-- Depends only on the time passed, never on the number of frames, so every frame rate looks the same
function GlideLogic.progress(elapsed: number, duration: number, easing: Easing): number
	if duration <= 0 then
		return 1
	end
	return GlideLogic.ease(easing, elapsed / duration)
end

-- The same angle within half a turn of zero
function GlideLogic.wrapAngle(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

-- How far to turn from one angle to another. Pass the previous answer while the goal moves: near half a turn
-- the shortest way can change from one frame to the next, and following it would make the view jump.
function GlideLogic.turnDelta(from: number, to: number, previous: number?): number
	local shortest = GlideLogic.wrapAngle(to - from)
	if not previous then
		return shortest
	end
	return previous + GlideLogic.wrapAngle(shortest - previous)
end

-- Yaw and pitch of a direction, matching CFrame.fromOrientation: yaw 0 looks along -Z
function GlideLogic.lookAngles(x: number, y: number, z: number): (number, number)
	return math.atan2(-x, -z), math.atan2(y, math.sqrt(x * x + z * z))
end

-- Moves current toward goal by at most step
function GlideLogic.moveToward(current: number, goal: number, step: number): number
	if math.abs(goal - current) <= step then
		return goal
	end
	return current + math.sign(goal - current) * step
end

-- Ways to bend a glide around things, in the order to try them. The first is a straight line.
-- Each is how far the middle of the path moves, scaled by the length of the glide.
function GlideLogic.arcs(from: Vec, to: Vec, settings: ArcSettings): { Vec }
	local dx, dy, dz = to.x - from.x, to.y - from.y, to.z - from.z
	local ground = math.sqrt(dx * dx + dz * dz)
	local length = math.sqrt(ground * ground + dy * dy)
	local rise = length * settings.arcRise
	local side = length * settings.arcSide

	-- Sideways, seen along the glide. A vertical glide has no sideways, so any direction will do.
	local sideX, sideZ = 1, 0
	if ground > 0.01 then
		sideX, sideZ = -dz / ground, dx / ground
	end

	local arcs: { Vec } = {}
	for _, bend in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 } } do
		table.insert(arcs, { x = sideX * side * bend[2], y = rise * bend[1], z = sideZ * side * bend[2] })
	end
	return arcs
end

-- alpha is eased progress from 0 to 1. The bend is zero at both ends.
function GlideLogic.position(from: Vec, to: Vec, arc: Vec, alpha: number): Vec
	local bend = math.sin(math.pi * alpha)
	return {
		x = from.x + (to.x - from.x) * alpha + arc.x * bend,
		y = from.y + (to.y - from.y) * alpha + arc.y * bend,
		z = from.z + (to.z - from.z) * alpha + arc.z * bend,
	}
end

-- Index of the lowest cost. The earliest wins a tie, so lists are in order of preference.
function GlideLogic.cheapest(costs: { number }): number
	local best = 1
	for i, cost in costs do
		if cost < costs[best] then
			best = i
		end
	end
	return best
end

return GlideLogic
