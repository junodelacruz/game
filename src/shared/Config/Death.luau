--!strict
-- The death of a player or an enemy (issue #194): staggers, drops to the knees and falls, then lies there. One clip for
-- both, because the rig is the same. Made by assets/animation/finisher/death.py.

return {
	clip = "rbxassetid://108160613291515", -- "" leaves Roblox's normal death: the body falls apart
	length = 100 / 30, -- seconds, the clip's
	linger = 1.5, -- a player lies this much longer before the respawn
	fadeTime = 0.15,
	priority = "Action4", -- an Enum.AnimationPriority name
}
