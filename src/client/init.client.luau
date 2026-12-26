--!strict
local TopDownCamera = require(script.Camera.TopDownCamera)
local ClickToMove = require(script.Movement.ClickToMove)
local NoJump = require(script.Movement.NoJump)
local CustomIdle = require(script.Animation.CustomIdle)

NoJump.start()
CustomIdle.start()
TopDownCamera.start()
ClickToMove.start()
