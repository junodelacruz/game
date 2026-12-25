--!strict
-- Top-down follow camera tuning. Angles are in degrees, distances in studs.

return {
	pitch = 45, -- height above the ground: 0 is level, 90 is straight down
	yaw = 0, -- which side of the character the camera sits on; 0 is +Z
	fieldOfView = 45, -- vertical

	distance = 45, -- starting zoom
	minDistance = 25,
	maxDistance = 65,
	zoomStep = 4, -- studs per scroll notch
}
