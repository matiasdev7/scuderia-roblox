--!strict

local BuildInfo = require("../src/shared/BuildInfo")

export type TestCase = {
	name: string,
	run: () -> (),
}

local cases: { TestCase } = {
	{
		name = "BuildInfo exposes frozen baseline metadata",
		run = function()
			assert(BuildInfo.APP_NAME == "SCUDERIA", "Expected APP_NAME to be SCUDERIA")
			assert(BuildInfo.SCHEMA_VERSION >= 1, "Expected SCHEMA_VERSION >= 1")
			assert(BuildInfo.TARGET_MAX_GRID == 20, "Expected TARGET_MAX_GRID to be 20")
			assert(table.isfrozen(BuildInfo), "Expected BuildInfo module table to be frozen")
		end,
	},
	{
		name = "BuildInfo.formatBanner formats Studio and Live runtimes",
		run = function()
			local studioBanner = BuildInfo.formatBanner("Server", true)
			assert(
				studioBanner == "[SCUDERIA] Server bootstrap ready (Studio | schema v1)",
				`Unexpected Studio banner: {studioBanner}`
			)

			local liveBanner = BuildInfo.formatBanner("Client", false)
			assert(
				liveBanner == "[SCUDERIA] Client bootstrap ready (Live | schema v1)",
				`Unexpected Live banner: {liveBanner}`
			)
		end,
	},
}

return cases
