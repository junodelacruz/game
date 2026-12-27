--!strict
local TopDownCamera = require(script.Camera.TopDownCamera)
local ClickToMove = require(script.Movement.ClickToMove)
local NoJump = require(script.Movement.NoJump)
local NpcInteraction = require(script.Interaction.NpcInteraction)
local CustomAnimations = require(script.Animation.CustomAnimations)

NoJump.start()
CustomAnimations.start()
TopDownCamera.start()
ClickToMove.start()
NpcInteraction.start()
