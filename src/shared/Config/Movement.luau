--!strict
-- Right-click-to-move tuning. Distances in studs, times in seconds.

return {
	arriveRadius = 2, -- horizontal distance that counts as "there"

	-- MoveTo gives up after 8 seconds, so send it again before then
	refreshInterval = 6,

	-- Give up if the character gets no closer for this long, such as when walking into a wall
	stallTime = 1.5,
	stallDistance = 1, -- improvement smaller than this does not count

	holdInterval = 0.1, -- shortest time between destination updates while right click is held
	holdMinChange = 1, -- ignore updates that move the destination less than this

	rayLength = 1000, -- how far a click reaches from the camera

	markerSize = 2,
	markerColor = { 90, 220, 255 }, -- red, green, blue
}
