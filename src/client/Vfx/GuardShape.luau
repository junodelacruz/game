--!strict
-- The shapes of guard sparks over time, and where on the blade they start, as plain numbers. progress is 0 at the
-- start of a spark's life and 1 at its end.

local GuardShape = {}

local TEAR_FROM = 0.45 -- the progress at which a spark starts to break in two

-- The share of the way along the blade that is nearest to a point, kept between from and to. The blade goes from its
-- base by (bx, by, bz), and the point is at (px, py, pz) from the same base.
function GuardShape.alongBlade(
	bx: number,
	by: number,
	bz: number,
	px: number,
	py: number,
	pz: number,
	from: number,
	to: number
): number
	local length = bx * bx + by * by + bz * bz
	local along = if length > 0 then (bx * px + by * py + bz * pz) / length else 0
	return math.clamp(along, from, to)
end

-- How far something has gone for each stud per second of its starting speed, slowed by drag (per second)
function GuardShape.travel(time: number, drag: number): number
	if drag <= 0 then
		return time
	end
	return (1 - math.exp(-drag * time)) / drag
end

-- The height of a falling spark, which bounces once off the floor and then stays on or above it
function GuardShape.height(
	start: number,
	rise: number,
	gravity: number,
	time: number,
	floor: number,
	bounce: number
): number
	local height = start + rise * time - gravity * time * time / 2
	if height >= floor or gravity <= 0 then
		return math.max(height, floor)
	end
	local landed = (rise + math.sqrt(math.max(rise * rise + 2 * gravity * (start - floor), 0))) / gravity
	local up = (gravity * landed - rise) * bounce
	local since = time - landed
	return math.max(floor + up * since - gravity * since * since / 2, floor)
end

-- The widths of a spark's streak at its five points, tail to head, as shares of its full width. It thins as it ages,
-- and later breaks in the middle into two pieces.
function GuardShape.widths(progress: number): { number }
	if progress >= 1 then
		return { 0, 0, 0, 0, 0 }
	end
	local width = 1 - math.max(progress, 0) ^ 2
	local tear = math.clamp((progress - TEAR_FROM) / 0.25, 0, 1)
	return { 0, width * 0.7, width * (1 - tear), width, 0 }
end

return GuardShape
