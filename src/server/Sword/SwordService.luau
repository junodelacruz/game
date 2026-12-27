--!strict
-- Puts the sword on characters and moves it between back and hand. The rules live in SwordState.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.Sword)
local OutlineConfig = require(ReplicatedStorage.Shared.Config.Outline)
local SwordState = require(script.Parent.SwordState)

local SwordService = {}

local PART_TIMEOUT = 10 -- seconds to wait for a new character's parts

type Grip = { part: BasePart, attachment: Attachment }

-- The sword on one character, and the two places it can be
type Sword = {
	character: Model,
	joint: Motor6D,
	hand: Grip,
	back: Grip,
	grip: Attachment,
	sheath: Attachment,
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

-- Moves the sword to where drawn says. Changes no state, so an animation can later choose when to call it.
local function attach(sword: Sword, drawn: boolean)
	local body = if drawn then sword.hand else sword.back
	local point = if drawn then sword.grip else sword.sheath
	sword.joint.Part0 = body.part
	sword.joint.C0 = body.attachment.CFrame
	sword.joint.C1 = point.CFrame
end

local function apply(record: Record, state: SwordState.State)
	local changed = state.drawn ~= record.state.drawn
	record.state = state
	local sword = record.sword
	if sword and changed then
		sword.character:SetAttribute(Config.drawnAttribute, state.drawn)
		attach(sword, state.drawn)
	end
end

local function findTemplate(): BasePart?
	for _, instance in CollectionService:GetTagged(Config.templateTag) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(ServerStorage) then
			return instance
		end
	end
	return nil
end

local function findGrip(character: Model, partName: string, attachmentName: string): Grip?
	local part = character:WaitForChild(partName, PART_TIMEOUT)
	if not part or not part:IsA("BasePart") then
		return nil
	end
	local attachment = part:WaitForChild(attachmentName, PART_TIMEOUT)
	if not attachment or not attachment:IsA("Attachment") then
		return nil
	end
	return { part = part, attachment = attachment }
end

local function build(character: Model, hand: Grip, back: Grip): Sword?
	local template = findTemplate()
	if not template then
		warn(`No part tagged {Config.templateTag} in ServerStorage. See docs/systems/sword.md`)
		return nil
	end

	local part = template:Clone()
	local grip = part:FindFirstChild(Config.attachments.grip)
	local sheath = part:FindFirstChild(Config.attachments.sheath)
	if not grip or not grip:IsA("Attachment") or not sheath or not sheath:IsA("Attachment") then
		warn(`The sword template is missing an attachment. See docs/systems/sword.md`)
		part:Destroy()
		return nil
	end

	CollectionService:RemoveTag(part, Config.templateTag)
	CollectionService:RemoveTag(part, OutlineConfig.tag) -- the character's outline covers it
	part.Anchored = false
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false

	local joint = Instance.new("Motor6D")
	joint.Name = "SwordJoint"
	joint.Part1 = part
	joint.Parent = part

	local sword: Sword = {
		character = character,
		joint = joint,
		hand = hand,
		back = back,
		grip = grip,
		sheath = sheath,
	}
	attach(sword, false) -- before parenting, so the sword never appears at the template's position
	part.Parent = character
	return sword
end

-- Gives the player's current character a sheathed sword. May wait for the character to finish loading.
function SwordService.give(player: Player): boolean
	local character = player.Character
	if not character then
		return false
	end

	local hand = findGrip(character, Config.handPart, Config.attachments.hand)
	local back = findGrip(character, Config.backPart, Config.attachments.back)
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
	local sword = build(character, hand, back)
	if not sword then
		return false
	end
	record.sword = sword
	record.state = SwordState.give(record.state)
	character:SetAttribute(Config.drawnAttribute, record.state.drawn)
	return true
end

-- True if the sword is now where asked
function SwordService.setDrawn(player: Player, drawn: boolean): boolean
	local record = records[player]
	if not record or not isAlive(player, record) then
		return false
	end
	apply(record, SwordState.setDrawn(record.state, drawn, true))
	return record.state.drawn == drawn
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
			apply(record, SwordState.requestDrawn(record.state, value, alive, os.clock(), Config.drawCooldown))
		end
	end)
	setInDialogue.OnServerEvent:Connect(function(player: Player, value: unknown)
		local record = records[player]
		if record then
			apply(record, SwordState.requestInDialogue(record.state, value))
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
