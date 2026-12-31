--!strict
-- Results as lines of text in a StringValue on this side, for reading after a run.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Log = {}

local name = if RunService:IsServer() then "ServerLog" else "ClientLog"
local value: StringValue? = nil

function Log.line(text: string)
	if not value then
		local new = Instance.new("StringValue")
		new.Name = name
		new.Parent = ReplicatedStorage
		value = new
	end
	local log = value :: StringValue
	log.Value ..= text .. "\n"
end

return Log
