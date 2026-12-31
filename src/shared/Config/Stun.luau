--!strict
-- A stagger is a stun (issue #173): no rolling, attacking, guarding or moving until it ends. Times in seconds. A parry
-- and a broken guard have their own lengths, in Config/Guard and each enemy type.

return {
	heavyHit = 0.8, -- a blow of Config/Reactions heavyDamage or more, for players and enemies
	-- After any stun ends, a heavy hit cannot stun again this long, so stuns do not chain. A parry and a broken guard
	-- still do: the stunned one has to attack or guard to earn them
	immunity = 2,
	attribute = "StunnedAt", -- on the player, set by the server for a heavy hit, in Workspace:GetServerTimeNow() time
	-- On a stunned character's or enemy's model, when its stun ends, in Workspace:GetServerTimeNow() time
	untilAttribute = "StunnedUntil",
	outcome = "stun", -- sent over GuardRemotes to every client, for the sound
}
