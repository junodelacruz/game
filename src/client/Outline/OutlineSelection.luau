--!strict
-- Decides which objects get one of the limited outlines. Plain values only, so it can be tested without Roblox.

local OutlineSelection = {}

-- Positions are relative to the camera, in studs
export type Candidate<T> = {
	key: T,
	right: number,
	up: number,
	depth: number, -- in front of the camera
	radius: number, -- of a sphere around the whole object
	distance: number, -- to whatever "nearest" is measured from
}

export type View = {
	tanX: number, -- tangent of half the horizontal field of view
	tanY: number, -- and of half the vertical one
	margin: number,
}

-- fieldOfView is vertical and in degrees, like Camera.FieldOfView
function OutlineSelection.view(fieldOfView: number, width: number, height: number, margin: number): View
	local tanY = math.tan(math.rad(fieldOfView) / 2)
	return { tanX = tanY * width / math.max(height, 1), tanY = tanY, margin = margin }
end

-- How far a point is outside one side of the view. Negative is inside.
local function outside(offset: number, depth: number, tan: number): number
	return (math.abs(offset) - depth * tan) / math.sqrt(1 + tan * tan)
end

function OutlineSelection.inView<T>(candidate: Candidate<T>, view: View): boolean
	local reach = candidate.radius + view.margin
	return candidate.depth > -reach
		and outside(candidate.right, candidate.depth, view.tanX) < reach
		and outside(candidate.up, candidate.depth, view.tanY) < reach
end

-- The hovered object first, then the nearest ones in view, up to the budget
function OutlineSelection.select<T>(candidates: { Candidate<T> }, view: View, hovered: T?, budget: number): { T }
	local visible: { Candidate<T> } = {}
	for _, candidate in candidates do
		if candidate.key ~= hovered and OutlineSelection.inView(candidate, view) then
			table.insert(visible, candidate)
		end
	end
	table.sort(visible, function(a, b)
		return a.distance < b.distance
	end)

	local selected: { T } = {}
	if hovered ~= nil and budget > 0 then
		table.insert(selected, hovered)
	end
	for _, candidate in visible do
		if #selected >= budget then
			break
		end
		table.insert(selected, candidate.key)
	end
	return selected
end

-- Which object each numbered outline belongs to. An object keeps the outline it has, so as few as possible move.
function OutlineSelection.assign<T>(current: { [number]: T }, selected: { T }): { [number]: T }
	local waiting: { [T]: boolean } = {}
	for _, key in selected do
		waiting[key] = true
	end

	local assigned: { [number]: T } = {}
	for slot, key in current do
		if waiting[key] then
			assigned[slot] = key
			waiting[key] = nil
		end
	end

	local slot = 1
	for _, key in selected do
		if waiting[key] then
			while assigned[slot] ~= nil do
				slot += 1
			end
			assigned[slot] = key
			waiting[key] = nil
		end
	end
	return assigned
end

return OutlineSelection
