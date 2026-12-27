--!strict
local GlideLogic = require("./GlideLogic")

local function expectNear(actual: number, expected: number, name: string)
	assert(math.abs(actual - expected) < 1e-6, `{name}: expected {expected}, got {actual}`)
end

local easings: { GlideLogic.Easing } = { "sine", "cubic" }

return {
	["ease: starts at 0, ends at 1 and is halfway in the middle"] = function()
		for _, easing in easings do
			expectNear(GlideLogic.ease(easing, 0), 0, `{easing} start`)
			expectNear(GlideLogic.ease(easing, 0.5), 0.5, `{easing} middle`)
			expectNear(GlideLogic.ease(easing, 1), 1, `{easing} end`)
			expectNear(GlideLogic.ease(easing, 1.5), 1, `{easing} past the end`)
		end
	end,
	["ease: slow at both ends and never goes back"] = function()
		for _, easing in easings do
			assert(GlideLogic.ease(easing, 0.1) < 0.05, `{easing} starts slowly`)
			assert(GlideLogic.ease(easing, 0.9) > 0.95, `{easing} ends slowly`)
			for i = 1, 20 do
				assert(GlideLogic.ease(easing, i / 20) > GlideLogic.ease(easing, (i - 1) / 20), `{easing} step {i}`)
			end
		end
	end,
	["progress: the same at any frame rate"] = function()
		local function after(frames: number): number
			local elapsed = 0
			for _ = 1, frames do
				elapsed += 0.2 / frames
			end
			return GlideLogic.progress(elapsed, 0.5, "sine")
		end
		expectNear(after(6), after(48), "30 and 240 frames per second")
	end,
	["progress: no duration is finished at once"] = function()
		expectNear(GlideLogic.progress(0, 0, "sine"), 1, "progress")
	end,
	["turnDelta: takes the short way across the wrap"] = function()
		expectNear(GlideLogic.turnDelta(math.rad(170), math.rad(-170)), math.rad(20), "forward")
		expectNear(GlideLogic.turnDelta(math.rad(-170), math.rad(170)), math.rad(-20), "backward")
	end,
	["turnDelta: keeps its direction when the goal crosses half a turn"] = function()
		local first = GlideLogic.turnDelta(0, math.rad(179))
		expectNear(GlideLogic.turnDelta(0, math.rad(181), first), math.rad(181), "crossed")
		expectNear(GlideLogic.turnDelta(0, math.rad(-179), first), math.rad(181), "same goal, wrapped")
	end,
	["lookAngles: matches Roblox's orientation"] = function()
		local yaw, pitch = GlideLogic.lookAngles(0, 0, -1)
		expectNear(yaw, 0, "yaw ahead")
		expectNear(pitch, 0, "pitch ahead")
		yaw, pitch = GlideLogic.lookAngles(-1, 1, 0)
		expectNear(yaw, math.rad(90), "yaw left")
		expectNear(pitch, math.rad(45), "pitch up")
	end,
	["moveToward: stops at the goal"] = function()
		expectNear(GlideLogic.moveToward(0, 1, 0.3), 0.3, "up")
		expectNear(GlideLogic.moveToward(1, 0, 0.3), 0.7, "down")
		expectNear(GlideLogic.moveToward(0.9, 1, 0.3), 1, "no overshoot")
	end,
	["arcs: straight first, then raised, then to the sides"] = function()
		local arcs = GlideLogic.arcs(
			{ x = 0, y = 0, z = 0 },
			{ x = 0, y = 0, z = -10 },
			{ arcRise = 0.2, arcSide = 0.3 }
		)
		expectNear(math.abs(arcs[1].x) + math.abs(arcs[1].y) + math.abs(arcs[1].z), 0, "straight")
		expectNear(arcs[2].y, 2, "rise")
		expectNear(arcs[3].x, 3, "side")
		expectNear(arcs[4].x, -3, "other side")
		expectNear(arcs[3].z, 0, "sideways only")
	end,
	["arcs: a vertical glide still has real sides"] = function()
		local arcs = GlideLogic.arcs(
			{ x = 0, y = 0, z = 0 },
			{ x = 0, y = 10, z = 0 },
			{ arcRise = 0.2, arcSide = 0.3 }
		)
		expectNear(arcs[3].x, 3, "side")
	end,
	["position: every arc begins and ends in the right place"] = function()
		local from, to = { x = 1, y = 2, z = 3 }, { x = 11, y = 22, z = -7 }
		local arc = { x = 5, y = 5, z = 5 }
		local first, last = GlideLogic.position(from, to, arc, 0), GlideLogic.position(from, to, arc, 1)
		for _, axis in { "x", "y", "z" } do
			expectNear((first :: any)[axis], (from :: any)[axis], `start {axis}`)
			expectNear((last :: any)[axis], (to :: any)[axis], `end {axis}`)
		end
		expectNear(GlideLogic.position(from, to, arc, 0.5).y, 17, "bent in the middle")
	end,
	["cheapest: lowest, and the earliest of equals"] = function()
		expectNear(GlideLogic.cheapest({ 3, 1, 0, 0 }), 3, "tie")
		expectNear(GlideLogic.cheapest({ 5 }), 1, "only one")
	end,
}
