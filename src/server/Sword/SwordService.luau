--!strict
-- Puts the sword on characters and moves it between back and hand. The rules live in SwordState.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Sword)
local SwordBuilder = require(script.Parent.SwordBuilder)
local SwordState = require(script.Parent.SwordState)

local SwordService = {}

local PART_TIMEOUT = 10 -- seconds to wait for a new character's parts

local STYLE = (Config.styles :: { [string]: SwordState.Style })[Config.style]

-- The sword on one character, and the two places it can be
type Sword = {
	character: Model,
	blade: SwordBuilder.Blade,
	hand: SwordBuilder.Grip,
	back: SwordBuilder.Grip,
}

type Record = { state: SwordState.State, sword: Sword? }

local records: { [Player]: Record } = {}

local function getRecord(player: Player): Record
	local record = records[player]
	if not record then
		record = { state = SwordState.new() }
		records[player] = record
	end
	return record
end

local function isAlive(player: Player, record: Record): boolean
	local sword = record.sword
	if not sword or sword.character ~= player.Character then
		return false
	end
	local humanoid = sword.character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- Puts the sword in the hand or in its place. Changes no state.
local function attach(sword: Sword, inHand: boolean)
	if inHand then
		SwordBuilder.attach(sword.blade, sword.hand, sword.blade.grip)
	else
		SwordBuilder.attach(sword.blade, sword.back, sword.blade.sheath)
	end
end

-- The attribute follows drawn at once; the joint follows inHand, after the pending swap's delay
local function apply(player: Player, record: Record, state: SwordState.State)
	local previous = record.state
	record.state = state
	local sword = record.sword
	if not sword then
		return
	end
	if state.drawn ~= previous.drawn then
		sword.character:SetAttribute(Config.drawnAttribute, state.drawn)
	end
	if state.inHand ~= previous.inHand then
		attach(sword, state.inHand)
		sword.character:SetAttribute(Config.inHandAttribute, state.inHand)
	end

	local pending = state.pending
	if not pending or pending == previous.pending then
		return
	end
	local function swap()
		if records[player] == record then -- the player has not left
			apply(player, record, SwordState.swap(record.state, pending, isAlive(player, record)))
		end
	end
	if pending.delay > 0 then
		task.delay(pending.delay, swap)
	else
		swap()
	end
end

-- Gives the player's current character a sheathed sword. May wait for the character to finish loading.
function SwordService.give(player: Player): boolean
	local character = player.Character
	if not character then
		return false
	end

	local hand = SwordBuilder.findGrip(character, Config.handPart, Config.attachments.hand, PART_TIMEOUT)
	local back = SwordBuilder.findGrip(character, Config.backPart, Config.attachments.back, PART_TIMEOUT)
	-- The player may have respawned or left during the waits
	if player.Character ~= character or player.Parent ~= Players then
		return false
	end
	if not hand or not back then
		warn(`{character.Name} has no place to hold a sword. See docs/systems/sword.md`)
		return false
	end

	local record = getRecord(player)
	if record.sword and record.sword.character == character then
		return true
	end
	local blade = SwordBuilder.create()
	if not blade then
		return false
	end
	local sword: Sword = { character = character, blade = blade, hand = hand, back = back }
	attach(sword, false) -- before parenting, so the sword never appears at the template's position
	blade.part.Parent = character
	record.sword = sword
	record.state = SwordState.give(record.state)
	character:SetAttribute(Config.drawnAttribute, record.state.drawn)
	character:SetAttribute(Config.inHandAttribute, record.state.inHand)
	return true
end

-- True if the sword is now drawn as asked. It may still be on its way there.
function SwordService.setDrawn(player: Player, drawn: boolean): boolean
	local record = records[player]
	if not record or not isAlive(player, record) then
		return false
	end
	apply(player, record, SwordState.setDrawn(record.state, drawn, true, os.clock(), STYLE))
	return record.state.drawn == drawn
end

-- True if the living character holds the sword and is not putting it away
function SwordService.isReady(player: Player): boolean
	local record = records[player]
	return record ~= nil and isAlive(player, record) and SwordState.isReady(record.state)
end

local function onCharacterAdded(player: Player)
	local record = getRecord(player)
	record.sword = nil -- it goes away with the old character
	record.state = SwordState.respawn(record.state)
	SwordService.give(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function()
		onCharacterAdded(player)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player)
	end
end

local function createRemotes()
	local folder = Instance.new("Folder")
	folder.Name = Config.remotes.folder

	local setDrawn = Instance.new("RemoteEvent")
	setDrawn.Name = Config.remotes.setDrawn
	setDrawn.Parent = folder

	local setInDialogue = Instance.new("RemoteEvent")
	setInDialogue.Name = Config.remotes.setInDialogue
	setInDialogue.Parent = folder

	setDrawn.OnServerEvent:Connect(function(player: Player, value: unknown)
		local record = records[player]
		if record then
			local alive = isAlive(player, record)
			local state = SwordState.requestDrawn(record.state, value, alive, os.clock(), Config.drawCooldown, STYLE)
			apply(player, record, state)
		end
	end)
	setInDialogue.OnServerEvent:Connect(function(player: Player, value: unknown)
		local record = records[player]
		if record then
			apply(player, record, SwordState.requestInDialogue(record.state, value, os.clock(), STYLE))
		end
	end)

	folder.Parent = ReplicatedStorage
end

function SwordService.start()
	createRemotes()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return SwordService
