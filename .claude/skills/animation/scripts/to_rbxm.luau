-- The upload takes only Roblox's binary format. Run: lune run to_rbxm.luau <in.rbxmx> <out.rbxm>
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local from, to = process.args[1], process.args[2]
assert(from and to, "usage: lune run to_rbxm.luau <in.rbxmx> <out.rbxm>")
fs.writeFile(to, roblox.serializeModel(roblox.deserializeModel(fs.readFile(from))))
print("WROTE", to)
