--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trial = ReplicatedStorage:WaitForChild("Trial")

-- With the attribute Duel on the Trial folder two players fight; without it one player faces a bot enemy
local authority = workspace.AuthorityMode == Enum.AuthorityMode.Server
local name = (if Trial:GetAttribute("Duel") then "Duel" else "") .. (if authority then "Authority" else "Classic")
local run = require(Trial:WaitForChild(name)) :: any
run.client()
