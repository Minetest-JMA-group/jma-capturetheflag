local S = core.get_translator(core.get_current_modname())

local function get_gamemode(param)
	local opt_param, mode_param = ctf_modebase.match_mode(param)

	if mode_param then
		local mode = ctf_modebase.modes[mode_param]
		if mode_param == "all" then
			return "all", nil, opt_param
		elseif not mode then
			return false, "No such game mode: " .. mode_param
		end

		return mode_param, mode, opt_param
	else
		local current_mode = ctf_modebase:get_current_mode()
		if not current_mode then
			return false, "The game isn't running"
		end

		return ctf_modebase.current_mode, current_mode, opt_param
	end
end

local function rank(name, mode_name, mode_data, pname)
	if not mode_name then
		return false, mode_data
	end

	if not pname then
		pname = name
	end
	local prank = mode_data.rankings:get(pname) -- [p]layer [rank]

	if not prank then
		return false, S("Player @1 has no rankings in mode @2\n", pname, mode_name)
	end

	local return_str = string.format(
		"\tRankings for player %s in mode %s:\n\t",
		core.colorize("#ffea00", pname),
		mode_name
	)

	for _, irank in ipairs(mode_data.summary_ranks) do
		return_str = string.format(
			"%s%s: %s,\n\t",
			return_str,
			core.colorize("#63d437", HumanReadable(irank)),
			core.colorize("#ffea00", tostring(math.round(prank[irank] or 0)))
		)
	end

	for _, pair in pairs({ { "kills", "deaths" }, { "score", "kills" } }) do
		return_str = string.format(
			"%s%s: %s,\n\t",
			return_str,
			core.colorize("#63d437", HumanReadable(pair[1] .. "/" .. pair[2])),
			core.colorize(
				"#ffea00",
				tostring(
					0.1
						* math.round(
							10
								* (
									(prank[pair[1]] or 0)
									/ math.max(prank[pair[2]] or 0, 1)
								)
						)
				)
			)
		)
	end

	local place = mode_data.rankings.top:get_place(pname)

	return_str = string.format(
		"%s%s: %s",
		return_str,
		core.colorize("#63d437", "Place"),
		core.colorize("#ffea00", place)
	)

	if place and place > 1 then
		local above = mode_data.rankings.top:get_top(place - 1)
		local next_pname = above[place - 1]
		local next_rank = mode_data.rankings:get(next_pname)
		if next_rank and next_rank.score then
			local needed = next_rank.score - (prank.score or 0)
			if needed < 0 then
				needed = 0
			end
			return_str = string.format("%s\n\t%s: ~%s",
				return_str,
				core.colorize("#63d437",
					"Score to next rank (" .. next_pname .. ")"),
				core.colorize("#ffea00", math.round(needed))
			)
		end
	end

	return true, return_str
end

ctf_core.register_chatcommand_alias("rank", "r", {
	description = S("Get the rank of yourself or a player"),
	params = "[ mode:all | mode:technical modename] <playername>",
	func = function(name, param)
		local mode_name, mode_data, pname = get_gamemode(param)
		if mode_name == "all" then
			local return_str = string.format(
				"Rankings for player %s in all modes:\n",
				core.colorize("#ffea00", pname or name),
				mode_name
			)

			for _, mode in ipairs(ctf_modebase.modelist) do
				mode_data = ctf_modebase.modes[mode]
				return_str = return_str .. select(2, rank(name, mode, mode_data, pname))
			end
			return true, return_str
		else
			return rank(name, mode_name, mode_data, pname)
		end
	end,
})

ctf_core.register_chatcommand_alias("capcoin", "cc", {
	description = "Get capcoins of a player or yourself in all modes [EXPERIMENTAL]",
	params = "[playername]",
	func = function(name, param)
		local player = name
		if param and param ~= "" then
			player = param
		end
		core.debug("doing it for " .. player)
		local return_str = ""
		for mode_name, mode_data in pairs(ctf_modebase.modes) do
			local capoints = mode_data.rankings:get(player).capture_points or 0
			return_str = return_str .. string.format("%s: %f\n", mode_name, capoints)
		end
		core.debug(return_str)
		return true, return_str
	end,
})

local donate_timer = {}
local previous

ctf_api.register_on_match_end(function()
	donate_timer = {}

	local current_mode = ctf_modebase:get_current_mode()
	if not current_mode then
		return
	end

	previous = {
		teams = ctf_teams.player_team,
		rankings = current_mode.rankings,
		recent_rankings = current_mode.recent_rankings.players()
	}
end)

ctf_api.register_on_match_start(function()
	--if a player donate score right after the match end, the score is taken from the previous match and not the match
	--that just ended because the above callback hasnt run yet. prevent this by clearing the old ranks on match start.
	previous = nil
end)

core.register_chatcommand("donate", {
	description = S(
		"Donate your match score to your teammate\nCan be used only once in 5 minutes"
	),
	params = "<playername> <score> [message]",
	func = function(name, param)
		local current_mode = ctf_modebase:get_current_mode()

		--allow donating score from the previous match during build time
		local donate_old_score = not ctf_modebase.match_started

		if not donate_old_score and not current_mode then
			return false, S("The match hasn't started yet!")
		end

		if donate_old_score and not previous then
			return false, S("Rankings from the previous match are not available yet!")
		end

		local pname, score, dmessage = string.match(param, "^(%S*) (%S*)(.*)$")

		dmessage = (dmessage and dmessage ~= "") and (":" .. dmessage) or ""

		if dmessage and filter then
			local result, violation_type = filter.check_message(dmessage)
			if not result then
				filter.on_violation(name, dmessage, violation_type)
				return false, ""
			end
		end

		if not pname then
			return false, S("You should provide the player name!")
		end

		local cur_score
		if not donate_old_score then
			cur_score = current_mode.recent_rankings.get(name).score or 0
		else
			cur_score = (previous.recent_rankings[name] or {}).score or 0
		end

		if score == "-1" then
			score = "50%"
		end

		if type(score) == "string" then -- string.match will crash if it's not a string so better safe than sorry
			if string.match(score, "%%$") then -- The player is requesting a percentage of their score
				local pc = ctf_core.to_number(score:sub(1, -2))
				if pc then
					score = (cur_score / 100) * pc
				end
			end
		end

		score = ctf_core.to_number(score)
		if not score then
			return false, S("You should provide score amount!")
		end

		score = math.floor(score)

		if score < 5 then
			return false, S("You should donate at least 5 score!")
		end

		if score > 400 then
			return false, S("You can donate no more than 400 score!")
		end

		if pname == name then
			return false, S("You cannot donate to yourself!")
		end

		local team
		if not donate_old_score then
			team = ctf_teams.get(pname)
		else
			team = previous.teams[pname]
		end

		if not team then
			return false, S("Player @1 is not online or not in a team!", pname)
		end

		if not donate_old_score then
			if team ~= ctf_teams.get(name) then
				return false, S("Player @1 is not on your team!", pname)
			end
		else
			if team ~= previous.teams[name] then
				return false, S("Player @1 is not on your team!", pname)
			end
		end

		if score > cur_score / 2 then
			return false, S("You can donate only half of your match score!")
		end

		if donate_timer[name] and donate_timer[name] + 300 > os.time() then
			local time_diff = donate_timer[name] + 300 - os.time()
			return false,
				S(
					"You can donate only once in 5 minutes! You can donate again in @1m @2s.",
					math.floor(time_diff / 60),
					time_diff % 60
				)
		end

		if not donate_old_score then
			current_mode.recent_rankings.add(pname, { score = score }, true)
			current_mode.recent_rankings.add(name, { score = -score }, true)
		else
			previous.rankings:add(pname, { score = score }, true)
			previous.rankings:add(name, { score = -score }, true)

			--update recent_rankings to prevent from infinite score donations
			previous.recent_rankings[pname].score = previous.recent_rankings[pname].score +
				score
			previous.recent_rankings[name].score = previous.recent_rankings[name].score -
				score
		end

		if
			dmessage ~= ""
			and core.global_exists("simplemod")
			and simplemod.is_muted(name)
		then
			core.chat_send_player(
				name,
				S(
					"You're muted, you can't send donate messages. Check /sblog for details. Bypassing the mute through any way will result in a ban."
				)
			)
			dmessage = ""
		end

		donate_timer[name] = os.time()
		local donate_text = S("@1 donated @2 score to @3@4", name, score, pname, dmessage)
		core.chat_send_all(core.colorize("#00EEFF", donate_text))
		ctf_modebase.announce(donate_text)

		core.log(
			"action",
			string.format(
				"Player '%s' donated %s score to player '%s'",
				name,
				score,
				pname
			)
		)
		return true
	end,
})

local allow_reset = {}
core.register_chatcommand("reset_rankings", {
	description = core.colorize(
		"red",
		S("Resets rankings of you or another player to nothing")
	),
	params = "[mode:technical modename] <playername>",
	func = function(name, param)
		local mode_name, mode_data, pname = get_gamemode(param)
		if not mode_name or not mode_data then
			---@cast mode_data string?
			return false, mode_data
		end

		if pname then
			if core.check_player_privs(name, { ctf_admin = true }) then
				mode_data.rankings:set(pname, {}, true)

				core.log(
					"action",
					string.format(
						"[ctf_admin] %s reset rankings for player '%s' in mode %s",
						name,
						pname,
						mode_name
					)
				)
				return true,
					S("Rankings reset for player '@1' in mode @2", pname, mode_name)
			else
				return false,
					S(
						"The ctf_admin priv is required to reset the rankings of other players!"
					)
			end
		else
			local key = string.format("%s:%s", mode_name, name)
			if not allow_reset[key] then
				allow_reset[key] = true

				core.after(30, function()
					allow_reset[key] = nil
				end)

				return true,
					"This will reset your stats and rankings for "
						.. mode_name
						.. " mode completely."
						.. " You will lose access to any special privileges such as the"
						.. " team chest or userlimit skip. This is irreversable. If you're"
						.. " sure, re-type /reset_rankings within 30 seconds to reset."
			end
			mode_data.rankings:set(name, {}, true)
			allow_reset[key] = nil

			core.log(
				"action",
				string.format(
					"Player '%s' reset their rankings in mode %s",
					name,
					mode_name
				)
			)
			return true, S("Your rankings have been reset")
		end
	end,
})

local allow_reset_mode = {}
core.register_chatcommand("reset_mode_rankings", {
	description = core.colorize(
		"red",
		"Resets rankings for all players in a specific mode"
	),
	params = "mode:technical modename",
	privs = { ctf_admin = true },
	func = function(name, param)
		local mode_name, mode_data, opt_param = get_gamemode(param)
		if not mode_name or not mode_data then
			---@cast mode_data string?
			return false, mode_data
		end
		if mode_name == "all" then
			return false, "Please specify a single mode (not all)."
		end
		if opt_param then
			return false, "This command does not take a player name."
		end
		local key = string.format("%s:%s", mode_name, name)
		if not allow_reset_mode[key] then
			allow_reset_mode[key] = true

			core.after(30, function()
				allow_reset_mode[key] = nil
			end)

			return true,
				"This will reset ALL rankings for mode "
					.. mode_name
					.. ". This is irreversible. Re-type /reset_mode_rankings within 30 seconds to confirm."
		end

		allow_reset_mode[key] = nil
		local count = 0
		mode_data.rankings.op_all(function(pname, _)
			mode_data.rankings:del(pname)
			count = count + 1
		end)

		core.log(
			"action",
			string.format(
				"[ctf_admin] %s reset ALL rankings for mode %s (%d players)",
				name,
				mode_name,
				count
			)
		)
		return true,
			string.format("Reset rankings for mode %s (%d players).", mode_name, count)
	end,
})

core.register_chatcommand("top50", {
	description = S("Show the top 50 players"),
	params = "[mode:technical modename]",
	func = function(name, param)
		local mode_name, mode_data = get_gamemode(param)
		if not mode_name or not mode_data then
			---@cast mode_data string?
			return false, mode_data
		end

		local top50 = {}

		for i, pname in ipairs(mode_data.rankings.top:get_top(50)) do
			local t = table.copy(mode_data.rankings:get(pname) or {})
			t.pname = pname
			table.insert(top50, t)
		end

		local own_pos = mode_data.rankings.top:get_place(name)
		if own_pos > 50 then
			local t = table.copy(mode_data.rankings:get(name) or {})
			t.pname = name
			t.number = own_pos
			table.insert(top50, t)
		end

		mode_data.summary_ranks._sort = "score"
		ctf_modebase.summary.show_gui_sorted(name, top50, {}, mode_data.summary_ranks, {
			title = S("Top 50 Players"),
			gamemode = mode_name,
			disable_nonuser_colors = true,
		})
	end,
})

core.register_chatcommand("make_pro", {
	description = S("Make yourself or another player a pro"),
	params = "[mode:technical modename] <playername>",
	privs = { ctf_admin = true },
	func = function(name, param)
		local mode_name, mode_data, pname = get_gamemode(param)
		if not mode_name or not mode_data then
			---@cast mode_data string?
			return false, mode_data
		end

		if not pname then
			return false, S("You should provide the player name!")
		end

		local old_ranks = mode_data.rankings:get(pname)
		if not old_ranks then
			return false, S("Player '@1' has no rankings!", pname)
		end

		mode_data.rankings:add(
			pname,
			{ score = 8000, kills = 7, flag_captures = 5 }
		)

		core.log(
			"action",
			string.format(
				"[ctf_admin] %s made player '%s' a pro in mode %s: %s",
				name,
				pname,
				mode_name,
				dump(old_ranks)
			)
		)
		return true, S("Player '@1' is now a pro!", pname)
	end,
})

core.register_chatcommand("add_score", {
	description = "Add score to player",
	params = "[mode:technical modename] <playername> <score>",
	privs = { ctf_admin = true },
	func = function(name, param)
		local mode_name, mode_data, opt_param = get_gamemode(param)
		if not mode_name or not mode_data then
			---@cast mode_data string?
			return false, mode_data
		end

		local pname, score = string.match(opt_param or "", "^(.*) (.*)$")

		if not pname then
			return false, "You should provide the player name!"
		end

		score = ctf_core.to_number(score)
		if not score then
			return false, "You should provide score amount!"
		end

		local old_ranks = mode_data.rankings:get(pname)
		if not old_ranks then
			return false, string.format("Player '%s' has no rankings!", pname)
		end

		local old_score = old_ranks.score or 0
		mode_data.rankings:set(pname, { score = old_score + score })

		core.log(
			"action",
			string.format(
				"[ctf_admin] %s added %s score to player '%s' in mode %s",
				name,
				score,
				pname,
				mode_name
			)
		)
		return true, string.format("Added %s score to player '%s'", score, pname)
	end,
})

core.register_chatcommand("transfer_rankings", {
	description = "Transfer rankings of one player to another.",
	params = "<src> <dest>",
	privs = { ctf_admin = true },
	func = function(name, param)
		local src, dst = param:trim():match("^(.*) (.*)$")

		if not src then
			return false, "You should provide source player name!"
		end
		if not dst then
			return false, "You should provide destination player name!"
		end

		local src_rankings = {}
		local dst_rankings = {}
		local src_exists = false
		local dst_exists = false

		for mode_name, mode in pairs(ctf_modebase.modes) do
			local src_rank = mode.rankings:get(src)
			src_rankings[mode_name] = src_rank or {}
			if src_rank then
				src_exists = true
			end

			local dst_rank = mode.rankings:get(dst)
			dst_rankings[mode_name] = dst_rank or {}
			if dst_rank then
				dst_exists = true
			end
		end

		if not src_exists then
			return false, string.format("Source player '%s' has no rankings!", src)
		end
		if not dst_exists then
			return false, string.format("Destination player '%s' has no rankings!", dst)
		end

		if src == dst then
			return false, "Source name and destination name cannot be the same!"
		end

		for mode_name, mode in pairs(ctf_modebase.modes) do
			mode.rankings:add(dst, src_rankings[mode_name])
		end

		for _, mode in pairs(ctf_modebase.modes) do
			mode.rankings:set(src, {}, true)
		end

		core.log(
			"action",
			string.format(
				"[ctf_admin] %s transferred rankings from '%s' to '%s': %s -> %s",
				name,
				src,
				dst,
				dump(src_rankings),
				dump(dst_rankings)
			)
		)
		return true,
			string.format("Rankings of '%s' have been transferred to '%s'", src, dst)
	end,
})
