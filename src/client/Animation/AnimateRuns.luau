--!strict
-- The tracks on which the character's Animate script plays the run, for code that hands another clip over to it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Animation)

-- Its walk slot plays the same clip, so there are two. The one showing most comes first.
return function(animator: Animator): { AnimationTrack }
	local found = {}
	for _, track in animator:GetPlayingAnimationTracks() do
		local animation = track.Animation
		if animation and animation.AnimationId == Config.slots.run then
			table.insert(found, track)
		end
	end
	table.sort(found, function(a, b)
		return a.WeightCurrent > b.WeightCurrent
	end)
	return found
end
