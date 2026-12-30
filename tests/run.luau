--!strict
-- Unit test runner. From the repo root: lune run tests/run
-- A spec is any *.spec.luau under src that returns a table of name -> test function.

local fs = require("@lune/fs")
local process = require("@lune/process")

local function findSpecs(directory: string, found: { string })
	for _, name in fs.readDir(directory) do
		local path = `{directory}/{name}`
		if fs.isDir(path) then
			findSpecs(path, found)
		elseif string.match(name, "%.spec%.luau$") then
			table.insert(found, path)
		end
	end
end

local specs: { string } = {}
findSpecs("src", specs)
table.sort(specs)

local passed, failed = 0, 0

for _, path in specs do
	local tests = (require)("../" .. string.gsub(path, "%.luau$", "")) :: { [string]: () -> () }

	local names: { string } = {}
	for name in tests do
		table.insert(names, name)
	end
	table.sort(names)

	for _, name in names do
		local ok, message = pcall(tests[name])
		if ok then
			passed += 1
		else
			failed += 1
			print(`FAIL {path}: {name}\n  {message}`)
		end
	end
end

-- Lune follows a file path from client or server into shared, but in Studio those are different services and the
-- require fails at startup. Only specs, which run here alone, may do it.
local function findCrossingRequires(directory: string)
	for _, name in fs.readDir(directory) do
		local path = `{directory}/{name}`
		if fs.isDir(path) then
			findCrossingRequires(path)
		elseif not string.match(name, "%.spec%.luau$") then
			if string.match(fs.readFile(path), 'require%("[./]*/shared/') then
				failed += 1
				print(`FAIL {path}: requires shared by file path; use ReplicatedStorage.Shared`)
			end
		end
	end
end

findCrossingRequires("src/client")
findCrossingRequires("src/server")

print(`{passed} passed, {failed} failed`)

-- Finding nothing means the runner is broken, not that the code is fine
if failed > 0 or passed == 0 then
	process.exit(1)
end
