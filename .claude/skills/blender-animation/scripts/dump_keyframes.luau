-- Run in Studio (execute_luau, Edit). Returns a KeyframeSequence for import_keyframes.py, one short row a keyframe,
-- because Studio cuts a result off at 100,000 characters (about 250 keyframes fit). Save what it returns as a .json.
local NAME = "NAME" -- the clip, anywhere under ServerStorage
local PARTS = {
	"LowerTorso",
	"UpperTorso",
	"Head",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperArm",
	"RightLowerArm",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
}
local clip: any = game:GetService("ServerStorage"):FindFirstChild(NAME, true)
local rows = {}
for _, keyframe in clip:GetKeyframes() do
	local poses = {}
	for _, pose in keyframe:GetDescendants() do
		if pose:IsA("Pose") and pose.Weight > 0 then
			poses[pose.Name] = pose.CFrame
		end
	end
	local hips = (poses.LowerTorso or CFrame.identity).Position
	local row = { keyframe.Time, hips.X, hips.Y, hips.Z }
	for _, part in PARTS do
		local axis, angle = (poses[part] or CFrame.identity):ToAxisAngle()
		local v = axis * math.sin(angle / 2)
		table.move({ v.X, v.Y, v.Z, math.cos(angle / 2) }, 1, 4, #row + 1, row)
	end
	for i, n in row do
		row[i] = math.round(n * 1e4) / 1e4
	end
	table.insert(rows, row)
end
return game:GetService("HttpService"):JSONEncode({ parts = PARTS, rows = rows })
