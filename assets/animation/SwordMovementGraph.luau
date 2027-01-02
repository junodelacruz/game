--!strict
-- Builds the "Sword movement" animation graph: the four sword running clips, blended by direction.
-- The game plays the published copy (swordMove in src/shared/Config/Animation.luau), not this file. To change it, edit
-- this, run it in Studio's Command Bar and publish the result under A6 Atelier: from the Graph Editor, or save the bytes
-- of SerializationService:SerializeInstancesAsync({ graph }) as an .rbxm and upload that as an Animation.
--
-- MoveX is right (1) or left (-1) and MoveY forward (1) or back (-1). Their sizes add up to 1, so 0.5 and 0.5 is an even
-- mix. The blend is "Synced" by default, which keeps clips of different lengths in step. Speed is the playback speed:
-- AnimationTrack:AdjustSpeed does nothing to a graph in the game.

local CLIPS = {
	{ name = "Run", id = "rbxassetid://120148504804234", x = 0, y = 1 },
	{ name = "Back", id = "rbxassetid://97433619056434", x = 0, y = -1 },
	{ name = "Left", id = "rbxassetid://107483149717886", x = -1, y = 0 },
	{ name = "Right", id = "rbxassetid://104662000343005", x = 1, y = 0 },
}

local graph = Instance.new("AnimationGraphDefinition")
graph.Name = "Sword movement"
graph.Loop = true
graph.Priority = Enum.AnimationPriority.Movement
-- Parameters are attributes of the graph, holding their defaults
graph:SetAttribute("MoveX", 0)
graph:SetAttribute("MoveY", 1)
graph:SetAttribute("Speed", 1)

local function createNode(name: string, nodeType: Enum.AnimationNodeType): AnimationNodeDefinition
	local node = Instance.new("AnimationNodeDefinition")
	node.Name = name
	node.NodeId = name
	node.NodeType = nodeType
	node.Parent = graph
	return node
end

local function connect(to: Instance, pin: string, from: Instance): ObjectValue
	local wire = Instance.new("ObjectValue")
	wire.Name = pin
	wire.Value = from
	wire.Parent = to
	return wire
end

-- Drives a property of a node with a parameter of the graph
local function drive(node: AnimationNodeDefinition, property: string, parameter: string)
	local value = Instance.new("AnimationValueNodeDefinition")
	value.Name = parameter .. "Value"
	value.NodeId = value.Name
	value.NodeType = Enum.AnimationValueNodeType.Expression
	value:SetAttribute("Expression", parameter)
	local output = Instance.new("AnimationValueOutputDefinition")
	output.Name = "Output"
	output.Parent = value
	value.Parent = graph
	connect(node, property, output)
end

local direction = createNode("Direction", Enum.AnimationNodeType.Blend2DNode)
local stride = createNode("Stride", Enum.AnimationNodeType.SpeedNode)
connect(stride, "Pose", direction)
connect(createNode("GraphOutput", Enum.AnimationNodeType.GraphOutput), "Pose", stride)
for _, clip in CLIPS do
	local node = createNode(clip.name, Enum.AnimationNodeType.ClipNode)
	node:SetAttribute("AnimationId", clip.id)
	direction:AddInputPin(clip.name)
	local wire = connect(direction, clip.name, node)
	wire:SetAttribute("X", clip.x)
	wire:SetAttribute("Y", clip.y)
end
drive(direction, "X", "MoveX")
drive(direction, "Y", "MoveY")
drive(stride, "Speed", "Speed")

graph.Parent = game:GetService("ServerStorage")
return graph
