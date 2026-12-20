unused_args = false

globals = {
	"snow", "winterize", "xmas_event",
	"minetest", "core", "throwable_snow", "default",
	"ctf_teams", "hud_events", "skybox", "mhud",
	"ctf_settings", "seasonal_shop", "ctf_jma_elysium",
	"ctf_core", "skins", "algorithms",
}

read_globals = {
	string = {fields = {"split", "trim"}},
	table = {fields = {"copy", "getn", "shuffle"}},

	"dump", "DIR_DELIM",
	"sfinv", "creative",
	"VoxelArea", "ItemStack",
	"Settings",
	"prometheus", "hb",
	"awards",
	"vector",

	"VoxelArea",
	"VoxelManip",
	"PseudoRandom",
	"ctf_map",
	"ctf_api",
	"ctf_modebase",

	-- Testing
	"describe",
	"it",
	"assert",
}
