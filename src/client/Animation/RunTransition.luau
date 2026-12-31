--!strict
-- The start and stop of a clicked run: plays their clips and slows the character during them. Only outside combat
-- with the sword sheathed. TransitionLogic decides. Roblox shows the clips to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimationConfig = require(ReplicatedStorage.Shared.Config.Animation)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AnimateRuns = require(script.Parent.AnimateRuns)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local ClickToMove = require(script.Parent.Parent.Movement.ClickToMove)
local TransitionLogic = require(script.Parent.Parent.Movement.TransitionLogic)

local RunTransition = {}

local CLIPS = AnimationConfig.runTransition
local MOVING_SPEED = 1 -- studs per second; slower than this is standing

local player = Players.LocalPlayer

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	-- LoadAnimation needs the character to be in the world
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end

	local function load(id: string): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = (Enum.AnimationPriority :: any)[CLIPS.priority]
		loaded.Looped = false
		return loaded
	end
	local start, stop = load(CLIPS.start), load(CLIPS.stop)

	local state = TransitionLogic.initial
	local normalSpeed: number? = nil -- the WalkSpeed to go back to, while this has lowered it

	local function end_(track: AnimationTrack)
		if track.IsPlaying then
			track:Stop(CLIPS.fadeTime)
		end
	end

	local function setSpeed(share: number)
		if share < 1 then
			local normal = normalSpeed or humanoid.WalkSpeed
			normalSpeed = normal
			humanoid.WalkSpeed = normal * share
		elseif normalSpeed then
			humanoid.WalkSpeed = normalSpeed
			normalSpeed = nil
		end
	end

	local function step()
		local remaining, held = ClickToMove.getWalk()
		local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local nextState, share, event = TransitionLogic.step(state, {
			allowed = not CombatModeClient.isInCombat()
				and character:GetAttribute(SwordConfig.drawnAttribute) ~= true
				and humanoid.Health > 0
				and not humanoid.Sit
				and humanoid.FloorMaterial ~= Enum.Material.Air,
			remaining = remaining,
			moving = velocity.Magnitude > MOVING_SPEED,
			held = held,
			now = os.clock(),
		}, Config.transition)
		state = nextState
		setSpeed(share)

		if event == "start" then
			end_(stop)
			start:Play(CLIPS.fadeTime)
		elseif event == "run" then
			-- The clip ends with the left foot planted, which is where the run begins
			for _, track in AnimateRuns(animator) do
				track.TimePosition = 0
			end
			end_(start)
		elseif event == "stop" then
			end_(start)
			stop:Play(CLIPS.fadeTime)
		elseif event == "cancel" then
			end_(start)
			end_(stop)
		end
	end

	-- After ClickToMove, so this frame's walk is the one judged
	local name = "RunTransition"
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, step)
	character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(workspace) then
			RunService:UnbindFromRenderStep(name)
		end
	end)
end

function RunTransition.start()
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return RunTransition
