--!strict
-- Pure rules for which shot to use and when to change it. Plain numbers only, so it runs under Lune.
-- A cost of 0 is a clear shot. Shots are listed in order of preference.

local GlideLogic = require("../Camera/GlideLogic")

local ShotSelector = {}

export type CostSettings = { terrainCost: number, unframedCost: number }
export type TimingSettings = { blockedDelay: number, minShotTime: number, minImprovement: number }

export type State = {
	heldFor: number, -- seconds since this shot was chosen
	blockedFor: number, -- seconds it has been blocked without a break
}

-- Blockers can be made transparent, so they cost little. Terrain cannot, and neither can a bad angle.
function ShotSelector.cost(blockers: number, terrain: boolean, framed: boolean, settings: CostSettings): number
	return blockers + (if terrain then settings.terrainCost else 0) + (if framed then 0 else settings.unframedCost)
end

-- The first clear shot, or the best one if none is clear
function ShotSelector.first(costs: { number }): number
	return GlideLogic.cheapest(costs)
end

-- A first shot that is already blocked was the best there is, so it counts as blocked for long enough
function ShotSelector.start(cost: number, settings: TimingSettings): State
	return { heldFor = 0, blockedFor = if cost > 0 then settings.blockedDelay else 0 }
end

function ShotSelector.step(state: State, deltaTime: number, cost: number): State
	return {
		heldFor = state.heldFor + deltaTime,
		blockedFor = if cost > 0 then state.blockedFor + deltaTime else 0,
	}
end

-- Blocked long enough to do something about it, so something passing by quickly is ignored
function ShotSelector.isBlocked(state: State, settings: TimingSettings): boolean
	return state.blockedFor > 0 and state.blockedFor >= settings.blockedDelay
end

function ShotSelector.maySwitch(state: State, settings: TimingSettings): boolean
	return ShotSelector.isBlocked(state, settings) and state.heldFor >= settings.minShotTime
end

-- After a search that found nothing better: wait as long as after a change, because searching casts many rays
function ShotSelector.stay(state: State): State
	return { heldFor = 0, blockedFor = state.blockedFor }
end

-- Index of the shot to change to, or nil to stay. A shot that is also blocked must be clearly better.
-- A clear shot is never left, not even for one earlier in the list, so the camera does not go back and forth.
function ShotSelector.better(current: number, costs: { number }, settings: TimingSettings): number?
	if current <= 0 then
		return nil
	end
	local best = GlideLogic.cheapest(costs)
	if costs[best] == 0 or current - costs[best] >= settings.minImprovement then
		return best
	end
	return nil
end

return ShotSelector
