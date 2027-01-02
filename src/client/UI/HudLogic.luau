--!strict
-- What each HUD widget shows. Plain values only, so it can be tested without Roblox.

local HudLogic = {}

export type View = {
	visible: boolean, -- unless the element asks to stay
	share: number, -- 0 to 1, for a fill
	state: string,
	text: string,
}

function HudLogic.share(value: number, max: number): number
	return if max > 0 then math.clamp(value / max, 0, 1) else 0
end

local function view(visible: boolean, share: number, state: string, text: string): View
	return { visible = visible, share = share, state = state, text = text }
end

-- Nil health means there is no living character to read
function HudLogic.health(health: number?, max: number?): View
	if not health or not max then
		return view(false, 0, "none", "")
	end
	local share = HudLogic.share(health, max)
	local state = if health <= 0 then "dead" elseif share < 1 then "hurt" else "full"
	-- Rounded up, so that a sliver of health does not read 0
	return view(state == "hurt", share, state, tostring(math.ceil(math.max(health, 0))))
end

function HudLogic.stamina(value: number, max: number): View
	local share = HudLogic.share(value, max)
	local spent = share < 1
	return view(spent, share, if spent then "spent" else "full", tostring(math.floor(value)))
end

-- value and brokenAt are the Player's attributes, nil until the server sets them
function HudLogic.stagger(
	inCombat: boolean,
	value: unknown,
	brokenAt: unknown,
	now: number,
	max: number,
	breakCooldown: number
): View
	if type(value) ~= "number" then
		return view(false, 0, "none", "")
	end
	local broken = type(brokenAt) == "number" and now < brokenAt + breakCooldown
	local state = if broken then "broken" elseif value > 0 then "filling" else "empty"
	return view(inCombat and state ~= "empty", HudLogic.share(value, max), state, tostring(math.floor(value)))
end

-- left is the cooldown left, ready whether a click now would dash, label what DashRules says about them
function HudLogic.dash(left: number, ready: boolean, cooldown: number, label: string?): View
	local state = if left > 0 then "cooldown" elseif ready then "ready" else "idle"
	return view(state ~= "idle", HudLogic.share(left, cooldown), state, label or "")
end

-- label is what CombatModeLogic says, nil out of combat
function HudLogic.combat(label: string?, leaveAt: number?, now: number, leaveDelay: number): View
	if not label then
		return view(false, 0, "out", "")
	end
	if not leaveAt then
		return view(true, 1, "combat", label)
	end
	return view(true, HudLogic.share(leaveAt - now, leaveDelay), "leaving", label)
end

-- The size of a fill at share, from the size it was built with, which is its size when full
function HudLogic.fillSize(
	share: number,
	axis: unknown,
	xScale: number,
	xOffset: number,
	yScale: number,
	yOffset: number
): (number, number, number, number)
	if axis == "Y" then
		return xScale, xOffset, yScale * share, math.round(yOffset * share)
	end
	return xScale * share, math.round(xOffset * share), yScale, yOffset
end

return HudLogic
