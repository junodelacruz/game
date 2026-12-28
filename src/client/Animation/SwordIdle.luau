--!strict
-- Plays the sword idle on the local character while the sword is drawn and it stands still.
-- Its own track, over Animate's idle. Roblox shows it to other players, so there is no remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Animation)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local SwordIdleLogic = require(script.Parent.SwordIdleLogic)

local SwordIdle = {}

local settings = Config.swordIdle

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator

	local track: AnimationTrack? = nil
	local playing = false
	local speed = 0

	-- Loaded at the first draw: the character is in the world by then
	local function load(): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = settings.id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority = (Enum.AnimationPriority :: any)[settings.priority]
		loaded.Looped = true
		return loaded
	end

	local function update()
		local wanted = SwordIdleLogic.shouldPlay(
			character:GetAttribute(SwordConfig.drawnAttribute),
			humanoid:GetState().Name,
			speed,
			humanoid.Health,
			settings.movingSpeed
		)
		if wanted == playing then
			return
		end
		playing = wanted
		if wanted then
			local current = track or load()
			track = current
			current:Play(settings.fadeTime)
		elseif track then
			track:Stop(settings.fadeTime)
		end
	end

	character:GetAttributeChangedSignal(SwordConfig.drawnAttribute):Connect(update)
	humanoid.Running:Connect(function(newSpeed)
		speed = newSpeed
		update()
	end)
	humanoid.StateChanged:Connect(update)
	humanoid.Died:Connect(update)
	update()
end

function SwordIdle.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return SwordIdle
