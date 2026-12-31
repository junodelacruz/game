--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Trial = ReplicatedStorage:WaitForChild("Trial")

local authority = workspace.AuthorityMode == Enum.AuthorityMode.Server
local run = require(Trial:WaitForChild(if authority then "Authority" else "Classic")) :: any
run.server()
