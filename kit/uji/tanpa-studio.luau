-- Runs the tests in murni.luau with the plain luau program: luau tanpa-studio.luau
local PLACES = { shared = "../src/shared/Shared/Kit/", server = "../src/server/Server/Kit/" }
local tests = require("./murni")(function(name)
	local side, file = string.match(name, "^(%w+)/(%w+)$")
	return require(PLACES[side] .. file)
end)
local failed = 0
for _, test in tests do
	local worked, problem = pcall(test.run)
	if not worked then
		failed += 1
		print(`GAGAL  {test.name}: {problem}`)
	end
end
print(`{#tests - failed} dari {#tests} tes logika lulus`)
assert(failed == 0)
