--!strict
local MarkerMath = require("./MarkerMath")

local function assertNear(actual: number, expected: number, name: string)
	assert(math.abs(actual - expected) < 0.001, `{name}: expected {expected}, got {actual}`)
end

return {
	["state: starts wide, unturned and thick"] = function()
		local state = MarkerMath.state(0, 10)
		assertNear(state.radius, 10, "radius")
		assertNear(state.rotation, 0, "rotation")
		assertNear(state.arc, 109, "arc")
		assertNear(state.thickness, 1.6, "thickness")
	end,
	["state: halfway"] = function()
		local state = MarkerMath.state(0.5, 10)
		assertNear(state.radius, 5.4, "radius")
		assertNear(state.rotation, 216, "rotation")
		assertNear(state.arc, 94.5, "arc")
		assertNear(state.thickness, 1.12, "thickness")
	end,
	["state: ends small, turned and thin, and stays there"] = function()
		for _, p in { 1, 1.2 } do
			local state = MarkerMath.state(p, 10)
			assertNear(state.radius, 0.8, "radius")
			assertNear(state.rotation, 432, "rotation")
			assertNear(state.arc, 80, "arc")
			assertNear(state.thickness, 0.64, "thickness")
		end
	end,
	["fade: in, full, out"] = function()
		assertNear(MarkerMath.fade(0), 0, "start")
		assertNear(MarkerMath.fade(0.06), 0.5, "fading in")
		assertNear(MarkerMath.fade(0.5), 1, "middle")
		assertNear(MarkerMath.fade(0.9), 0.5, "fading out")
		assertNear(MarkerMath.fade(1), 0, "end")
		assertNear(MarkerMath.fade(-0.14), 0, "trail not started")
	end,
	["point: tail is inside, head is at the radius"] = function()
		local state = MarkerMath.state(0, 10)
		local tailX, tailY = MarkerMath.point(state, 1, 0)
		local headX, headY = MarkerMath.point(state, 1, 1)
		assertNear(math.sqrt(tailX * tailX + tailY * tailY), 8.2, "tail radius")
		assertNear(headX, 10, "head x")
		assertNear(headY, 0, "head y")
		assert(tailY < 0, "the tail is counterclockwise of the head, so the head leads")
	end,
	["point: crescents are 120 degrees apart"] = function()
		local state = MarkerMath.state(0, 10)
		local x, y = MarkerMath.point(state, 2, 1)
		assertNear(x, -5, "x")
		assertNear(y, 8.660, "y")
	end,
	["segment: thick in the middle, thin at both ends"] = function()
		local state = MarkerMath.state(0, 10)
		local first = MarkerMath.segment(state, 1, 1, 25)
		local middle = MarkerMath.segment(state, 1, 13, 25)
		local last = MarkerMath.segment(state, 1, 25, 25)
		assertNear(middle.thickness, state.thickness, "middle")
		assertNear(first.thickness, last.thickness, "symmetry")
		assert(first.thickness < 0.11, "pointed end")
	end,
	["segment: joins its two points"] = function()
		local state = MarkerMath.state(0.3, 10)
		local segment = MarkerMath.segment(state, 1, 4, 24)
		local angle = math.rad(segment.angle)
		local x, y = MarkerMath.point(state, 1, 4 / 24)
		assertNear(segment.x + math.cos(angle) * segment.length / 2, x, "x")
		assertNear(segment.y + math.sin(angle) * segment.length / 2, y, "y")
	end,
	["copies: trails are later and fainter"] = function()
		assertNear(MarkerMath.copies[2].delay, 0.07, "first delay")
		assertNear(MarkerMath.copies[2].opacity, 0.35, "first opacity")
		assertNear(MarkerMath.copies[3].delay, 0.14, "second delay")
		assertNear(MarkerMath.copies[3].opacity, 0.18, "second opacity")
	end,
	["segmentCount: the trails use fewer, and never none"] = function()
		assertNear(MarkerMath.segmentCount(16, MarkerMath.copies[1].detail), 16, "main")
		assertNear(MarkerMath.segmentCount(16, MarkerMath.copies[2].detail), 8, "trail")
		assertNear(MarkerMath.segmentCount(1, 0.25), 1, "at least one")
	end,
	["ripple: grows and fades between 0.85 and 1.25"] = function()
		assert(MarkerMath.ripple(0.8, 10) == nil, "too early")
		assert(MarkerMath.ripple(1.3, 10) == nil, "too late")
		local first = assert(MarkerMath.ripple(0.85, 10))
		assertNear(first.radius, 0.8, "start radius")
		assertNear(first.opacity, 0.7, "start opacity")
		local last = assert(MarkerMath.ripple(1.25, 10))
		assertNear(last.radius, 4.4, "end radius")
		assertNear(last.opacity, 0, "end opacity")
	end,
	["finish: nothing is left to draw"] = function()
		for _, copy in MarkerMath.copies do
			assertNear(MarkerMath.fade(MarkerMath.finish - copy.delay), 0, "copy")
		end
	end,
}
