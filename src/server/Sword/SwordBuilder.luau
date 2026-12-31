--!strict
-- Makes copies of the sword and joins them to a body, for players and enemies.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.Sword)
local OutlineConfig = require(ReplicatedStorage.Shared.Config.Outline)

local SwordBuilder = {}

-- A place on a body that a sword can be joined to
export type Grip = { part: BasePart, attachment: Attachment }
-- A sword, and the points on it that go in the hand and on the back
export type Blade = { part: BasePart, joint: Motor6D, grip: Attachment, sheath: Attachment }

-- With a timeout it waits that many seconds for each, for a character that is still loading
function SwordBuilder.findGrip(character: Model, partName: string, attachmentName: string, timeout: number?): Grip?
	local function find(parent: Instance, name: string): Instance?
		return if timeout then parent:WaitForChild(name, timeout) else parent:FindFirstChild(name)
	end
	local part = find(character, partName)
	if not part or not part:IsA("BasePart") then
		return nil
	end
	local attachment = find(part, attachmentName)
	if not attachment or not attachment:IsA("Attachment") then
		return nil
	end
	return { part = part, attachment = attachment }
end

local function findTemplate(): BasePart?
	for _, instance in CollectionService:GetTagged(Config.templateTag) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(ServerStorage) then
			return instance
		end
	end
	return nil
end

-- A new sword, not in the world yet. Attach it, then parent it to the character. Warns and returns nil without a
-- usable template.
function SwordBuilder.create(): Blade?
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
	joint.Name = "SwordJoint" -- the attack clips turn the sword by this name
	joint.Part1 = part
	joint.Parent = part

	return { part = part, joint = joint, grip = grip, sheath = sheath }
end

-- Joins a point of the sword, its grip or sheath, to a place on the body
function SwordBuilder.attach(blade: Blade, body: Grip, point: Attachment)
	blade.joint.Part0 = body.part
	blade.joint.C0 = body.attachment.CFrame
	blade.joint.C1 = point.CFrame
end

return SwordBuilder
