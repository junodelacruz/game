--!strict
-- The detection meter and alert sign each client draws over an enemy. Its rules are in Config/Enemy.

return {
	height = 5.4, -- studs above the root part, above the health bar
	maxDistance = 80, -- studs
	size = { width = 70, height = 8 }, -- pixels
	signSize = 30, -- pixels
	alertSignTime = 1.5, -- seconds the alert sign stays
	backColor = Color3.fromRGB(30, 30, 30),
	suspiciousColor = Color3.fromRGB(240, 240, 240),
	investigatingColor = Color3.fromRGB(255, 190, 60),
	alertedColor = Color3.fromRGB(255, 60, 50),
}
