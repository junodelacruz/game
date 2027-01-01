-- Run in Studio (execute_luau, Edit). Returns a KeyframeSequence as JSON for import_keyframes.py.
local path = "ServerStorage.RBX_ASSISTANT_ANIMGEN.NAME" -- the clip to dump
local clip: any = game
for _, name in string.split(path, ".") do
	clip = clip[name]
end
local keyframes = {}
for _, keyframe in clip:GetKeyframes() do
	local poses = {}
	for _, pose in keyframe:GetDescendants() do
		if pose:IsA("Pose") and pose.Weight > 0 then
			poses[pose.Name] = { pose.CFrame:GetComponents() }
		end
	end
	table.insert(keyframes, { t = keyframe.Time, poses = poses })
end
return game:GetService("HttpService"):JSONEncode({ keyframes = keyframes })
