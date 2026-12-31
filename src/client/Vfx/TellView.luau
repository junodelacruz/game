--!strict
-- The warning of an attack that only one answer stops: a coloured mark on the enemy's sword tip from the start of the
-- swing until the blade arrives, with a ring that closes onto it to show when. Red with slanted arms must be dodged;
-- blue with upright arms must be blocked or parried. Built in code, like GlintView.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.AttackVfx).tell
local BeamStrip = require(script.Parent.BeamStrip)
local EffectLoop = require(script.Parent.EffectLoop)
local Strokes = require(script.Parent.Strokes)

local TellView = {}

local function build(kind: string)
	local look = (Config.kinds :: any)[kind]
	local function styled(color: Color3, zOffset: number, transparency: number, glow: number)
		return { color = color, transparency = transparency, glow = glow, brightness = 3, zOffset = zOffset }
	end
	local strokes = {
		look = styled(look.color, 1.6, 0, 1),
		dark = styled(Color3.new(), 1.1, 0.5, 0),
	}
	local anchor = BeamStrip.newAnchor("Tell")
	local light = Instance.new("PointLight")
	light.Color = look.color
	light.Range = Config.light.range
	light.Brightness = Config.light.brightness
	light.Shadows = false
	light.Parent = anchor
	return {
		anchor = anchor,
		turn = math.rad(look.turn),
		arms = { Strokes.newPair(anchor, strokes, 2, 1), Strokes.newPair(anchor, strokes, 2, 1) },
		ring = Strokes.newPair(anchor, strokes, Config.ring.pieces, 4),
	}
end

-- startedAt and hitAt are on the server's clock. Returns the function that takes it away early.
function TellView.play(model: Instance, kind: string, startedAt: number, hitAt: number): () -> ()
	if not (Config.kinds :: any)[kind] then
		return function() end
	end
	local tell = build(kind)
	local stopped = false
	local darkScale = Config.darkScale

	EffectLoop.add(function()
		local now = Workspace:GetServerTimeNow()
		local camera = Workspace.CurrentCamera
		local sword = model:FindFirstChild(Config.sword)
		if stopped or now >= hitAt or not camera or not sword or not sword:IsA("BasePart") then
			-- A sword still streaming in only hides it for now
			if stopped or now >= hitAt or not model:IsDescendantOf(Workspace) then
				tell.anchor:Destroy()
				return false
			end
			tell.anchor.Parent = nil
			return true
		end
		tell.anchor.Parent = Workspace
		tell.anchor.CFrame = CFrame.lookAt(sword.CFrame * Config.tip, camera.CFrame.Position)

		local progress = math.clamp((now - startedAt) / (hitAt - startedAt), 0, 1)
		local pulse = 1 + Config.pulse.share * math.sin((now - startedAt) * Config.pulse.rate * 2 * math.pi)
		local length = Config.arm.length * pulse
		for index, arm in tell.arms do
			local angle = tell.turn + (index - 1) * math.pi / 2
			Strokes.drawLine(arm, angle, -length, length, Config.arm.width, darkScale)
		end

		local radius = Config.ring.from + (Config.ring.to - Config.ring.from) * progress
		local pieces = #tell.ring.white.beams
		for index = 0, pieces do
			local angle = index / pieces * 2 * math.pi
			local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
			local along = Vector3.new(-out.Y, out.X, 0)
			Strokes.place(tell.ring, index + 1, CFrame.fromMatrix(out * radius, along, -out))
		end
		Strokes.drawPair(tell.ring, table.create(pieces + 1, Config.ring.width), darkScale)
		return true
	end)

	return function()
		stopped = true
		tell.anchor.Parent = nil
	end
end

return TellView
