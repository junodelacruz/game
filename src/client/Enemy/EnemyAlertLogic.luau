--!strict
-- What to draw over an enemy for its detection meter. Plain values only.

local EnemyAlertLogic = {}

export type Kind = "suspicious" | "investigating" | "alerted"
export type Look = {
	kind: Kind, -- picks the colour
	fill: number, -- share of the bar, from 0 to 1
	sign: string,
}

-- awareness and meter are the model's attributes. alertedFor is how long it has been alerted, and signTime how long
-- the alert sign stays. Nil means draw nothing.
function EnemyAlertLogic.look(awareness: unknown, meter: unknown, alertedFor: number, signTime: number): Look?
	local fill = if type(meter) == "number" and meter == meter then math.clamp(meter, 0, 1) else 0
	if awareness == "alerted" then
		-- Once the fight is on, the sign has done its job
		return if alertedFor < signTime then { kind = "alerted", fill = 1, sign = "!" } else nil
	elseif awareness == "investigating" or awareness == "searching" then
		return { kind = "investigating", fill = fill, sign = "?" }
	elseif awareness == "suspicious" then
		return { kind = "suspicious", fill = fill, sign = "?" }
	elseif awareness == "unaware" and fill > 0 then
		return { kind = "suspicious", fill = fill, sign = "" }
	end
	return nil
end

return EnemyAlertLogic
