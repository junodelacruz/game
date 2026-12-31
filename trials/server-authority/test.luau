-- From this folder: lune run test
local tests = require("./src/shared/Judge.spec")
local count = 0
for _, test in tests do
	test()
	count += 1
end
print(`{count} passed`)
