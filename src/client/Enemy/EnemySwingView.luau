--!strict
-- Plays each enemy's swing clip from the server's clock, so the blade arrives on this screen when the server says it
-- does, however long the news took to get here. The server plays no attack clips. See docs/systems/enemy.md.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local ClipSpeed = require(ReplicatedStorage.Shared.Enemy.ClipSpeed)
local EnemyRegistry = require(ReplicatedStorage.Shared.Enemy.EnemyRegistry)
local EnemyTypes = require(ReplicatedStorage.Shared.Enemy.Types)

local TellView = require(script.Parent.Parent.Vfx.TellView)

local EnemySwingView = {}

local SMOOTH_TIME = 0.1 -- seconds over which the measured speed settles; replicated positions arrive unevenly

local watched: { [Instance]: () -> () } = {} -- per enemy, what stops watching it

local function load(animator: Animator, clip: string): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = clip
	local track = animator:LoadAnimation(animation)
	track.Priority = (Enum.AnimationPriority :: any)[Config.clips.attackPriority]
	track.Looped = false
	return track
end

-- Follows one enemy's swings. Returns the function that stops it.
local function follow(
	model: Instance,
	animator: Animator,
	root: BasePart,
	definition: EnemyTypes.EnemyDefinition
): () -> ()
	local tracks: { AnimationTrack } = {}
	local legTracks: { [number]: AnimationTrack } = {}
	for index, attack in definition.attacks do
		tracks[index] = load(animator, attack.clip)
		if attack.legs then
			legTracks[index] = load(animator, attack.legs)
		end
	end
	local playing: { AnimationTrack } = {} -- the swing's clip, and its legs
	local step: RBXScriptConnection? = nil
	local waiting: thread? = nil -- for a swing announced before it starts
	local stopTell: (() -> ())? = nil

	local function stop()
		if waiting then
			task.cancel(waiting)
			waiting = nil
		end
		if step then
			step:Disconnect()
			step = nil
		end
		if stopTell then
			stopTell()
			stopTell = nil
		end
		for _, track in playing do
			track:Stop(Config.clips.attackFadeOutTime)
		end
		playing = {}
	end

	local function start()
		stop()
		local startedAt = model:GetAttribute(Config.swingStartedAtAttribute)
		local index = model:GetAttribute(Config.swingAttackAttribute)
		local hold = model:GetAttribute(Config.swingHoldAttribute)
		if type(startedAt) ~= "number" or type(index) ~= "number" or type(hold) ~= "number" then
			return -- not swinging
		end
		local attack = definition.attacks[index]
		local current, legs = tracks[index], legTracks[index]
		local windUp = model:GetAttribute(Config.swingWindUpAttribute)
		if not attack or not current or type(windUp) ~= "number" then
			return
		end
		local strikeTime = definition.swing.strikeTime
		local speed = 1
		local legsShown = false

		-- The legs of its run until it has come close enough, by its change of position, which covers every way it is moved
		local last, moved = root.Position, 0
		local function showLegs(deltaTime: number)
			if not legs or deltaTime <= 0 then
				return
			end
			local offset = (root.Position - last) * Vector3.new(1, 0, 1)
			last = root.Position
			moved += (offset.Magnitude / deltaTime - moved) * math.min(1, deltaTime / SMOOTH_TIME)
			local untilHit = startedAt + windUp + hold - Workspace:GetServerTimeNow()
			local shown = ClipSpeed.legsShow(untilHit, definition.swing.lungeTime, moved, Config.clips.legsSpeed)
			if shown == legsShown then
				return
			end
			legsShown = shown
			-- Stopped and played again, as a track whose weight has reached 0 does not come back with AdjustWeight
			if shown then
				legs:Play(Config.clips.legsFadeTime, 1, speed)
				legs.TimePosition = current.TimePosition
			else
				legs:Stop(Config.clips.legsFadeTime)
			end
		end

		local function sync()
			local elapsed = Workspace:GetServerTimeNow() - startedAt
			local wanted = ClipSpeed.swing(elapsed, windUp, hold, strikeTime, attack.hitTime)
			if wanted ~= speed then
				speed = wanted
				for _, track in playing do
					track:AdjustSpeed(wanted)
				end
			end
			-- After the hit the clip plays out by itself
			if elapsed >= windUp + hold then
				if step then
					step:Disconnect()
					step = nil
				end
				return
			end
			local position = ClipSpeed.position(elapsed, windUp, hold, strikeTime, attack.hitTime)
			-- The length is 0 until the clip has loaded
			for _, track in playing do
				if track.Length > 0 and math.abs(track.TimePosition - position) > Config.clips.syncTolerance then
					track.TimePosition = position
				end
			end
		end

		local function begin()
			playing = if legs then { current, legs } else { current }
			current:Play(Config.clips.attackFadeInTime, 1, speed)
			last = root.Position
			moved = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			step = RunService.PreAnimation:Connect(function(deltaTime: number)
				showLegs(deltaTime)
				sync()
			end)
			sync()
			local tell: string? = attack.kind
				or (if attack.breaksGuard and Config.guardBreaks then "breaksGuard" else nil)
			if tell then
				stopTell = TellView.play(model, tell, startedAt, startedAt + windUp + hold)
			end
		end

		local lead = startedAt - Workspace:GetServerTimeNow()
		if lead > 0 then
			waiting = task.delay(lead, function()
				waiting = nil
				begin()
			end)
		else
			begin()
		end
	end

	local changed = model:GetAttributeChangedSignal(Config.swingStartedAtAttribute):Connect(start)
	start() -- it may be in the middle of a swing

	return function()
		changed:Disconnect()
		stop()
	end
end

local function add(model: Instance)
	local id = model:GetAttribute(Config.typeAttribute)
	local definition = if type(id) == "string" then EnemyRegistry.get(id) else nil
	if not definition or watched[model] then
		return
	end
	local stop: (() -> ())? = nil
	-- In a thread of its own, because the parts can arrive after the model
	local waiting = task.spawn(function()
		local humanoid = model:WaitForChild("Humanoid", math.huge) :: Humanoid
		local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
		local root = model:WaitForChild("HumanoidRootPart", math.huge) :: BasePart
		stop = follow(model, animator, root, definition)
	end)
	watched[model] = function()
		if stop then
			stop()
		else
			task.cancel(waiting)
		end
	end
end

local function remove(model: Instance)
	local stop = watched[model]
	if stop then
		watched[model] = nil
		stop()
	end
end

function EnemySwingView.start()
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(remove)
	for _, model in CollectionService:GetTagged(Config.tag) do
		add(model)
	end
end

return EnemySwingView
