--!strict
-- Which player an enemy goes after. Plain values only.

local TargetChoice = {}

export type TargetId = number -- the player's UserId
-- A living player; dx, dy, dz go from the enemy to them
export type Candidate = {
	id: TargetId,
	dx: number,
	dy: number,
	dz: number,
	running: boolean?, -- moving fast enough to be heard
	fighting: boolean?, -- has just swung or rolled
	rolledAgo: number?, -- seconds since their latest roll began
	attackedAgo: number?, -- seconds since their latest swing began
	guardedFor: number?, -- seconds their guard has been up
	staggered: boolean?,
}

function TargetChoice.find(id: TargetId?, players: { Candidate }): Candidate?
	for _, player in players do
		if player.id == id then
			return player
		end
	end
	return nil
end

-- The current target for as long as it is among the living players, noticed or not. Otherwise the nearest noticed one.
-- notices is asked from the nearest player on, only until it says yes, because the answer can cost a ray.
function TargetChoice.choose(
	current: TargetId?,
	players: { Candidate },
	notices: (player: Candidate) -> boolean
): Candidate?
	local kept = TargetChoice.find(current, players)
	if kept then
		return kept
	end

	local function distanceSquared(player: Candidate): number
		return player.dx * player.dx + player.dy * player.dy + player.dz * player.dz
	end
	local nearestFirst = table.clone(players)
	table.sort(nearestFirst, function(a, b)
		local distanceA, distanceB = distanceSquared(a), distanceSquared(b)
		return if distanceA == distanceB then a.id < b.id else distanceA < distanceB
	end)
	for _, player in nearestFirst do
		if notices(player) then
			return player
		end
	end
	return nil
end

return TargetChoice
