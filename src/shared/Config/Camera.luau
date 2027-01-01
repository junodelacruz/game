--!strict
-- Top-down follow camera, and what every camera mode shares.
-- Angles are in degrees, distances in studs, times in seconds.

return {
	pitch = 45, -- height above the ground: 0 is level, 90 is straight down
	yaw = 0, -- starting side of the character the camera sits on; 0 is +Z
	fieldOfView = 45, -- vertical

	distance = 45, -- starting zoom
	minDistance = 25,
	maxDistance = 65,
	zoomStep = 4, -- studs per scroll notch

	-- Rotation. A negative value reverses the direction.
	mouseSensitivity = 0.4, -- degrees per pixel of middle mouse drag
	touchSensitivity = 0.4, -- degrees per pixel of finger drag
	keyRotationSpeed = 120, -- degrees per second while an arrow key is held

	-- Third person in combat
	combat = {
		distance = 12,
		shoulderOffset = 1.75, -- to the right of the character
		focusHeight = 1.5, -- above the root part
		startPitch = 12,
		minPitch = -20, -- below 0 the camera looks up
		maxPitch = 60,
		fieldOfView = 70,
		mouseSensitivity = 0.3, -- degrees per pixel of mouse movement
		-- Seconds for the view to cover about two thirds of a turn of the mouse; 0 is no smoothing. Aiming and movement
		-- use the mouse's direction at once, not the smoothed view
		smoothTime = 0.05,
		-- Enum.KeyCode names
		unlockKey = "V", -- stops the camera aiming the character, and aims again
		uiKey = "LeftAlt", -- shows the cursor for UI, and hides it again
		-- The dot shown while the camera aims; size in pixels
		dot = { size = 4, color = Color3.fromRGB(255, 255, 255), outlineColor = Color3.fromRGB(0, 0, 0) },
		collisionRadius = 0.5, -- how close the camera may get to a wall
		returnSpeed = 20, -- studs per second back out once the wall is gone; moving in is instant
		fadeDistance = 4, -- closer than this, your own character is faded so it does not fill the screen
	},
	-- The glide between two views, used by every camera switch
	glideTime = 0.75,
	glideEasing = "cubic" :: "sine" | "cubic", -- sine is gentler: less slow at the ends, less fast in the middle
	-- Ways around things in the path. The size of the detour, as a share of the glide's length.
	arcRise = 0.2,
	arcSide = 0.25,
	pathRadius = 0.5, -- free space needed around the moving camera

	-- Things in the way that are made transparent on this client
	fadedTransparency = 0.9,
	fadeTime = 0.15,
	invisibleTransparency = 0.95, -- parts at least this transparent do not block a view
}
