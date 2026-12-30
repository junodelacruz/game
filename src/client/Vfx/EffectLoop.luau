--!strict
-- Runs every effect that is showing, once a frame before it is drawn. Does nothing while there are none.

local RunService = game:GetService("RunService")

local EffectLoop = {}

type Effect = { time: number, update: (time: number) -> boolean }

local active: { Effect } = {}
local connection: RBXScriptConnection? = nil

local function step(dt: number)
	for index = #active, 1, -1 do
		local effect = active[index]
		effect.time += dt
		if not effect.update(effect.time) then
			table.remove(active, index)
		end
	end
	if #active == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

-- Calls update with the seconds since now, until it returns false
function EffectLoop.add(update: (time: number) -> boolean)
	table.insert(active, { time = 0, update = update })
	if not connection then
		connection = RunService.PreRender:Connect(step)
	end
end

return EffectLoop
