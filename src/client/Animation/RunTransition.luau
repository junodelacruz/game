--!strict
-- The start and stop of a run: plays their clips, which are not the same with the sword sheathed and drawn. For a
-- clicked run TransitionLogic decides and this slows the character; for WASD in combat CombatMovement does both.
-- Roblox shows the clips to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimationConfig = require(ReplicatedStorage.Shared.Config.Animation)
local Config = require(ReplicatedStorage.Shared.Config.Movement)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AnimateRuns = require(script.Parent.AnimateRuns)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local ClickToMove = require(script.Parent.Parent.Movement.ClickToMove)
local CombatMovement = require(script.Parent.Parent.Movement.CombatMovement)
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

	local function load(id: string, priority: string): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = (Enum.AnimationPriority :: any)[priority]
		loaded.Looped = false
		return loaded
	end
	local sheathedClips = { start = load(CLIPS.start, CLIPS.priority), stop = load(CLIPS.stop, CLIPS.priority) }
	local drawnClips = {
		start = load(CLIPS.startDrawn, CLIPS.drawnPriority),
		stop = load(CLIPS.stopDrawn, CLIPS.drawnPriority),
	}
	local clips = sheathedClips
	local wasDrawn = false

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
		local drawn = character:GetAttribute(SwordConfig.drawnAttribute) == true
		local swapped = drawn ~= wasDrawn
		wasDrawn = drawn
		local nextState, share, event = TransitionLogic.step(state, {
			allowed = not CombatModeClient.isInCombat()
				and not swapped -- drawing or sheathing ends a transition, whose clips are the other set's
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
		local reached = state.share
		if CombatMovement.isEnabled() then
			event, reached = CombatMovement.takeTransition()
			if swapped or humanoid.Health <= 0 then
				event = "cancel"
			end
		end

		if event == "start" then
			end_(clips.stop)
			clips = if drawn then drawnClips else sheathedClips
			end_(clips.stop)
			clips.start:Play(CLIPS.fadeTime)
		elseif event == "run" then
			-- The clip ends with the left foot planted, which is where the run begins
			for _, track in AnimateRuns(animator) do
				track.TimePosition = 0
			end
			end_(clips.start)
		elseif event == "stop" then
			end_(clips.start)
			clips = if drawn then drawnClips else sheathedClips
			clips.stop:Play(CLIPS.fadeTime)
			clips.stop.TimePosition = TransitionLogic.stopClipStart(reached, Config.transition)
		elseif event == "cancel" then
			end_(clips.start)
			end_(clips.stop)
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
