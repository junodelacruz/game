--!strict
-- Ink outlines around objects. Colors are red, green, blue. Roblox's Highlight has no thickness setting.

return {
	-- How Studio marks an object to outline: this tag on a Model or part. Player characters need no tag.
	tag = "Outlined",

	color = { 16, 13, 18 },
	hoverColor = { 255, 255, 255 }, -- whatever a right click would pick
	transparency = 0, -- 0 is solid, 1 is invisible

	-- Roblox draws 255 highlights at most and silently ignores the rest. This leaves room for other uses.
	budget = 200,

	refreshInterval = 0.25, -- seconds between checks of what is in view
	viewMargin = 8, -- studs outside the view that still count, so outlines are there before an object is
}
