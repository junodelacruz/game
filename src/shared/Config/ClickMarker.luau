--!strict
-- The wind spiral shown where you right-click. Distances in studs, times in seconds.

return {
	outerRadius = 2.5,
	duration = 0.5, -- one run of the spiral; the ripple ends a quarter of this later
	color = { 30, 155, 233 }, -- red, green, blue
	failedColor = { 229, 72, 77 }, -- no way to get there
	surfaceOffset = 0.05, -- gap above the clicked surface, so it does not flicker or clip
	segments = 16, -- straight pieces in each crescent; fewer is cheaper
	pixelsPerStud = 70, -- sharpness; lower is cheaper
}
