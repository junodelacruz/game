--!strict
-- Plays the sounds of attacks, rolls and the guard where they happen. Every client plays them itself, with the effects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.AttackSound)
local FinisherConfig = require(ReplicatedStorage.Shared.Config.Finisher)
local VoiceLogic = require(script.Parent.VoiceLogic)

local AttackSound = {}

type Voice = { player: AudioPlayer, wire: Wire, emitter: AudioEmitter?, cut: Tween? }
type Sound = { asset: string, volume: number, voices: { Voice }, startedAt: { number } }

local folder = Instance.new("Folder")
folder.Name = "AttackSounds"

local function newVoice(sound: Sound): Voice
	local player = Instance.new("AudioPlayer")
	player.Asset = sound.asset
	player.Volume = sound.volume
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.Parent = player
	player.Parent = folder
	return { player = player, wire = wire, emitter = nil, cut = nil }
end

-- An emitter sounds from its parent. It is new for every play, because it is destroyed along with a character that leaves.
local function moveTo(voice: Voice, at: BasePart)
	if voice.emitter then
		voice.emitter:Destroy()
	end
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [Config.fullVolumeDistance] = 1, [Config.maxDistance] = 0 })
	emitter.Parent = at
	voice.wire.TargetInstance = emitter
	voice.emitter = emitter
end

-- The first voice of every sound is made at once, so that it is loaded before the first attack
local function build(settings: { assets: { string }, volume: number }): { Sound }
	local sounds: { Sound } = {}
	for attack, asset in settings.assets do
		local sound: Sound = { asset = asset, volume = settings.volume, voices = {}, startedAt = {} }
		if asset ~= "" then
			sound.voices[1] = newVoice(sound)
			sound.startedAt[1] = -math.huge
		end
		sounds[attack] = sound
	end
	return sounds
end

local swings: { Sound } = {}
local hits: { Sound } = {}
local rolls: { Sound } = {}
local stuns: { Sound } = {} -- only the variants that have an asset
-- By outcome, only the variants that have an asset
local guards: { [string]: { Sound } } = {}

local finishers: { [string]: Sound } = {}

local function nothing() end

-- Returns the function that cuts the sound short; it does nothing when the voice already plays something newer
local function play(sound: Sound?, at: BasePart): () -> ()
	local camera = Workspace.CurrentCamera
	if not sound or sound.asset == "" or not camera then
		return nothing
	elseif (camera.CFrame.Position - at.Position).Magnitude > Config.maxDistance then
		return nothing
	end
	local now = os.clock()
	local index = VoiceLogic.choose(sound.startedAt, now, Config.voiceTime, Config.maxVoices)
	local voice = sound.voices[index] or newVoice(sound)
	sound.voices[index] = voice
	sound.startedAt[index] = now
	if voice.cut then
		voice.cut:Cancel()
		voice.cut = nil
		voice.player.Volume = sound.volume
	end
	moveTo(voice, at)
	local emitter = voice.emitter
	voice.player.TimePosition = 0
	voice.player:Play()

	return function()
		if voice.emitter ~= emitter or voice.cut then
			return
		end
		-- A sound that ends in the middle clicks, so it fades out quickly
		local cut = TweenService:Create(voice.player, TweenInfo.new(Config.cutTime), { Volume = 0 })
		voice.cut = cut
		cut:Play()
	end
end

-- Returns the function that cuts it short
function AttackSound.swing(root: BasePart, attack: number): () -> ()
	return play(swings[attack], root)
end

function AttackSound.hit(target: BasePart, attack: number)
	play(hits[attack], target)
end

function AttackSound.roll(root: BasePart)
	play(rolls[1], root)
end

-- Plays one of the outcome's variants, "block" or "parry". False if it has none yet.
function AttackSound.guard(root: BasePart, outcome: string): boolean
	local variants = guards[outcome]
	if not variants or #variants == 0 then
		return false
	end
	play(variants[math.random(#variants)], root)
	return true
end

-- The finisher's "hit" or "pull". False if it has no asset yet.
function AttackSound.finisher(target: BasePart, moment: string): boolean
	local sound = finishers[moment]
	if not sound or sound.asset == "" then
		return false
	end
	play(sound, target)
	return true
end

-- Plays one of the stun variants, if any has an asset yet
function AttackSound.stun(root: BasePart)
	if #stuns > 0 then
		play(stuns[math.random(#stuns)], root)
	end
end

local function buildVariants(settings: { assets: { string }, volume: number }): { Sound }
	local variants: { Sound } = {}
	for _, sound in build(settings) do
		if sound.asset ~= "" then
			table.insert(variants, sound)
		end
	end
	return variants
end

function AttackSound.start()
	folder.Parent = SoundService
	swings = build(Config.swings)
	hits = build(Config.hits)
	rolls = build(Config.rolls)
	local finisher = FinisherConfig.sounds
	local built = build({ assets = { finisher.hit, finisher.pull }, volume = finisher.volume })
	finishers = { hit = built[1], pull = built[2] }
	stuns = buildVariants(Config.stuns)
	guards = { block = buildVariants(Config.blocks), parry = buildVariants(Config.parries) }
end

return AttackSound
