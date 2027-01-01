--!strict
-- Which players are in a finisher, during which they cannot act and enemies cannot hurt them. A module of its own, so
-- that the services can ask without a circle of requires. Times are in os.clock time.

local Finishing = {}

type Span = { from: number, to: number }

local spans: { [any]: Span } = setmetatable({}, { __mode = "k" }) :: any

function Finishing.set(who: any, from: number, duration: number)
	spans[who] = { from = from, to = from + duration }
end

-- Also true of a blow that landed during one but is judged afterwards
function Finishing.isActive(who: any, at: number): boolean
	local span = spans[who]
	return span ~= nil and at >= span.from and at < span.to
end

function Finishing.clear(who: any)
	spans[who] = nil
end

return Finishing
