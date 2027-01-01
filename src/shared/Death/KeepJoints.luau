--!strict
-- Holds a dead character's joints on, so that a death clip can move it. Roblox switches an avatar's AnimationConstraint
-- joints off at death even with BreakJointsOnDeath false, and the body drops in a heap.

return function(character: Model)
	for _, joint in character:GetDescendants() do
		if joint:IsA("AnimationConstraint") then
			local function hold()
				if not joint.Enabled then
					joint.Enabled = true
				end
			end
			joint:GetPropertyChangedSignal("Enabled"):Connect(hold)
			hold()
		end
	end
end
