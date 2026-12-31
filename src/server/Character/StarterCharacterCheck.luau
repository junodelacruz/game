--!strict
-- Warns at server start if the StarterCharacter model is missing something.
-- The model lives in the place file, not in git, so this is how a broken one gets noticed.
-- It only reads the model. The rules live in RigCheck.

local StarterPlayer = game:GetService("StarterPlayer")

local RigCheck = require(script.Parent.RigCheck)
local RigReader = require(script.Parent.RigReader)

local StarterCharacterCheck = {}

-- Roblox picks it up by name
local MODEL_NAME = "StarterCharacter"

function StarterCharacterCheck.start()
	local model = StarterPlayer:FindFirstChild(MODEL_NAME)
	if not model or not model:IsA("Model") then
		warn(`No {MODEL_NAME} model in StarterPlayer, so players spawn as their avatar. See docs/systems/character.md`)
		return
	end

	for _, problem in RigCheck.problems(RigReader.read(model)) do
		warn(`{MODEL_NAME}: {problem}. See docs/systems/character.md`)
	end
end

return StarterCharacterCheck
