-- From this folder: lune run test
local count = 0
for _, tests in { require("./src/shared/Judge.spec"), require("./src/shared/DuelMath.spec") } :: { any } do
	for _, test in tests do
		test()
		count += 1
	end
end
print(`{count} passed`)
