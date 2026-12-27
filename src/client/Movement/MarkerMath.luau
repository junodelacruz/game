--!strict
-- Pure animation math for the click marker. Runs under Lune as well as Roblox.
--
-- p is progress: time since the click divided by the duration. Points are on the clicked
-- surface around the clicked point, x to the right and y down as on a screen, so a
-- growing angle turns clockwise seen from above.

export type State = {
	radius: number, -- at the head
	rotation: number, -- degrees
	arc: number, -- degrees from tail to head
	thickness: number, -- at the middle
}

export type Segment = {
	x: number,
	y: number,
	length: number,
	thickness: number,
	angle: number, -- degrees
}

export type Ripple = {
	radius: number,
	opacity: number,
}

local FADE_IN_END = 0.12
local FADE_OUT_START = 0.8
local RIPPLE_START = 0.85
local RIPPLE_END = 1.25

local MarkerMath = {}

MarkerMath.crescents = 3
-- The main spiral, then two trailing copies of it
-- detail is the share of the segments drawn: the faint copies need fewer
MarkerMath.copies = {
	{ delay = 0, opacity = 1, detail = 1 },
	{ delay = 0.07, opacity = 0.35, detail = 0.5 },
	{ delay = 0.14, opacity = 0.18, detail = 0.5 },
}
-- Progress at which everything has disappeared
MarkerMath.finish = RIPPLE_END

local function ease(p: number): number
	local t = math.clamp(p, 0, 1)
	return t * t * (3 - 2 * t)
end

function MarkerMath.state(p: number, outerRadius: number): State
	local e = ease(p)
	return {
		radius = outerRadius * (0.92 * (1 - e) + 0.08),
		rotation = e * 432,
		arc = 109 - 29 * e,
		thickness = 0.16 * outerRadius * (1 - 0.6 * e),
	}
end

-- Straight pieces in each crescent of a copy
function MarkerMath.segmentCount(segments: number, detail: number): number
	return math.max(1, math.floor(segments * detail + 0.5))
end

-- 0 outside the animation, with a fade at each end
function MarkerMath.fade(p: number): number
	if p <= 0 or p >= 1 then
		return 0
	elseif p < FADE_IN_END then
		return p / FADE_IN_END
	elseif p > FADE_OUT_START then
		return (1 - p) / (1 - FADE_OUT_START)
	end
	return 1
end

-- A point on a crescent's centre line. u runs from 0 (tail) to 1 (head).
function MarkerMath.point(state: State, crescent: number, u: number): (number, number)
	local head = state.rotation + (crescent - 1) * (360 / MarkerMath.crescents)
	local angle = math.rad(head - state.arc * (1 - u))
	local radius = state.radius * (0.82 + 0.18 * u)
	return math.cos(angle) * radius, math.sin(angle) * radius
end

-- Piece number index (1 to count) of a crescent
function MarkerMath.segment(state: State, crescent: number, index: number, count: number): Segment
	local x1, y1 = MarkerMath.point(state, crescent, (index - 1) / count)
	local x2, y2 = MarkerMath.point(state, crescent, index / count)
	local dx, dy = x2 - x1, y2 - y1
	return {
		x = (x1 + x2) / 2,
		y = (y1 + y2) / 2,
		length = math.sqrt(dx * dx + dy * dy),
		thickness = math.sin(math.pi * (index - 0.5) / count) * state.thickness,
		angle = math.deg(math.atan2(dy, dx)),
	}
end

-- The ring left behind at the end. Nil when it is not showing.
function MarkerMath.ripple(p: number, outerRadius: number): Ripple?
	if p < RIPPLE_START or p > RIPPLE_END then
		return nil
	end
	local t = (p - RIPPLE_START) / (RIPPLE_END - RIPPLE_START)
	return {
		radius = outerRadius * (0.08 + 0.36 * t),
		opacity = 0.7 * (1 - t),
	}
end

return MarkerMath
