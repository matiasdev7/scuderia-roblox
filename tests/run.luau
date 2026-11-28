--!strict

local process = require("@lune/process")

type TestCase = {
	name: string,
	run: () -> (),
}

local suites: { { name: string, cases: { TestCase } } } = {
	{
		name = "BuildInfo",
		cases = require("./BuildInfo.spec"),
	},
}

local passed = 0
local failed = 0

for _, suite in suites do
	for _, testCase in suite.cases do
		local ok, err = pcall(testCase.run)
		if ok then
			passed += 1
			print(`[PASS] {suite.name} :: {testCase.name}`)
		else
			failed += 1
			print(`[FAIL] {suite.name} :: {testCase.name} -> {tostring(err)}`)
		end
	end
end

print(string.format("\nSummary: %d passed, %d failed", passed, failed))

if failed > 0 then
	process.exit(1)
end
