--!strict
-- TEMPORARY "E Talk" hint over an NPC, built in code until the HUD (#77). It shows what it is told and knows no rules.

local Players = game:GetService("Players")

local TalkHint = {}

local gui: BillboardGui? = nil
local height = 0

function TalkHint.start(key: string, studsAbove: number)
	height = studsAbove

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "TalkHint"
	billboard.ResetOnSpawn = false
	billboard.AlwaysOnTop = true -- the NPC's own head must not cover it
	billboard.Size = UDim2.fromOffset(90, 28)
	billboard.Enabled = false

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(240, 240, 240)
	label.Text = `{key}  Talk`
	label.Parent = billboard

	billboard.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = billboard
end

-- Nil hides it
function TalkHint.show(model: Model?)
	if not gui then
		return
	end
	if not model then
		gui.Enabled = false
		return
	end
	gui.Adornee = model
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.Enabled = true
end

return TalkHint
