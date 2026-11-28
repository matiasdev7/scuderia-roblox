--!strict

export type BuildInfo = {
	APP_NAME: string,
	SCHEMA_VERSION: number,
	TARGET_MAX_GRID: number,
	formatBanner: (runtime: "Server" | "Client", isStudio: boolean) -> string,
}

local APP_NAME = "SCUDERIA"
local SCHEMA_VERSION = 1
local TARGET_MAX_GRID = 20

local function formatBanner(runtime: "Server" | "Client", isStudio: boolean): string
	local envLabel = if isStudio then "Studio" else "Live"
	return string.format(
		"[%s] %s bootstrap ready (%s | schema v%d)",
		APP_NAME,
		runtime,
		envLabel,
		SCHEMA_VERSION
	)
end

local BuildInfo: BuildInfo = table.freeze({
	APP_NAME = APP_NAME,
	SCHEMA_VERSION = SCHEMA_VERSION,
	TARGET_MAX_GRID = TARGET_MAX_GRID,
	formatBanner = formatBanner,
})

return BuildInfo
