local rankings = ctf_rankings.init()
local recent_rankings = ctf_modebase.recent_rankings(rankings)
local features = ctf_modebase.features(rankings, recent_rankings)
local old_bounty_reward_func = ctf_modebase.bounties.bounty_reward_func
local old_get_next_bounty = ctf_modebase.bounties.get_next_bounty

local storage = core.get_mod_storage()
local STORAGE_KEY = "rush_weekend_mode"

local MAX_REVIVES = 2
local LAST_SURVIVOR_MAX_HP = 80

local modpath = core.get_modpath(core.get_current_modname())
local timer = dofile(modpath .. "/timer.lua")
local spectator = dofile(modpath .. "/spectator.lua")

ctf_mode_rush = {}
local rush_api = ctf_mode_rush

local state = {
	revives_left = {},
	eliminated = {},
	initial_team = {},
	participants = {},
	alive_players = {},
	team_defeated = {},
	vanish_active = {},
	last_survivor = {},
	hp_modified = {},
	winner_announced = false,
	match_id = nil,
	round_time_left = 0,
	round_timer_active = false,
}

local function reset_state()
	state.revives_left = {}
	state.eliminated = {}
	state.initial_team = {}
	state.participants = {}
	state.alive_players = {}
	state.team_defeated = {}
	state.vanish_active = {}
	state.last_survivor = {}
	state.hp_modified = {}
	state.winner_announced = false
	state.match_id = nil

	timer.reset()
end

spectator.setup({
	state = state,
	timer = timer,
	rankings = rankings,
	recent_rankings = recent_rankings,
})

local function update_flag_huds()
	for _, player in ipairs(core.get_connected_players()) do
		ctf_modebase.flag_huds.update_player(player)
	end
end

local function announce_team_defeat(team)
	if state.team_defeated[team] then
		return
	end

	state.team_defeated[team] = true
	ctf_modebase.flag_captured[team] = true
	ctf_modebase.flag_taken[team] = nil

	local color = ctf_teams.team[team] and ctf_teams.team[team].color or "white"
	local message =
		core.colorize(color, HumanReadable(team) .. " base has been defeated!")
	core.chat_send_all(message)
	update_flag_huds()
end

local function new_match_id()
	return tostring(core.get_us_time())
end

local function store_initial_team(pname, team)
	if not team or team == "" then
		state.initial_team[pname] = nil
		return
	end

	if state.initial_team[pname] and state.eliminated[pname] then
		return
	end

	state.initial_team[pname] = team
end

local function is_elysium_player(name)
	return ctf_jma_elysium and ctf_jma_elysium.get_player(name) ~= nil
end

local function get_alive_counts()
	local counts = {}
	for team, players in pairs(state.alive_players) do
		local count = 0
		for pname in pairs(players) do
			local p = core.get_player_by_name(pname)
			if p and p:get_hp() > 0 and not is_elysium_player(pname) then
				count = count + 1
			end
		end
		counts[team] = count
	end
	return counts
end

-- Returns the only living player of `team`, or nil when the count differs
local function get_team_alive_survivor(team)
	local alive = state.alive_players[team]
	if not alive then return end

	local survivor, count
	for pname in pairs(alive) do
		local p = core.get_player_by_name(pname)
		if p and p:get_hp() > 0 and not is_elysium_player(pname) then
			count = (count or 0) + 1
			if count > 1 then return end
			survivor = pname
		end
	end

	return survivor
end

-- The last living player of a team gets a lower health pool and is notified
local function announce_last_survivor(team)
	if not team or state.team_defeated[team] then return end
	if state.last_survivor[team] then return end

	local pname = get_team_alive_survivor(team)
	if not pname then return end

	local player = core.get_player_by_name(pname)
	if not player then return end

	-- remember the original maximum so it can be restored after the match
	if state.hp_modified[pname] == nil then
		state.hp_modified[pname] = true
	end
	state.last_survivor[team] = pname

	core.log("action", string.format(
		"[ctf_mode_rush] match %s: %s is the last survivor of %s",
		tostring(state.match_id), pname, team
	))

	player:set_properties({ hp_max = LAST_SURVIVOR_MAX_HP })
	player:set_hp(LAST_SURVIVOR_MAX_HP)

	hud_events.new(pname, {
		text = string.format(
			"You are the last %s survivor! Health set to %d.",
			HumanReadable(team),
			LAST_SURVIVOR_MAX_HP
		),
		color = "warning",
	})

	core.chat_send_all(core.colorize(
		"orange",
		string.format(
			"%s is the last survivor of %s! Health set to %d.",
			pname, HumanReadable(team), LAST_SURVIVOR_MAX_HP
		)
	))
end

timer.setup({
	state = state,
	is_mode_active = function()
		return ctf_modebase.current_mode == "rush"
	end,
	get_alive_counts = get_alive_counts,
})

local function award_score(name, score)
	recent_rankings.add(name, { score = score }, true)
end

local function declare_winner(team)
	if state.winner_announced then
		return
	end
	state.winner_announced = true
	timer.stop_round()

	local connected = core.get_connected_players()
	local winner_text

	if team then
		local color = ctf_teams.team[team] and ctf_teams.team[team].color or "white"
		winner_text = HumanReadable(team) .. " Team Wins!"
		core.chat_send_all(core.colorize(color, winner_text))
	else
		winner_text = "No team survived!"
		core.chat_send_all(core.colorize("orange", winner_text))
	end

	local score_per_survivor = 0
	local survivor_count = 0
	if team then
		for _ in pairs(state.alive_players[team]) do
			survivor_count = survivor_count + 1
		end
		if survivor_count > 0 then
			score_per_survivor = math.floor(100 / survivor_count)
		end
	end

	for name in pairs(state.participants) do
		if
			team
			and state.initial_team[name] == team
			and state.eliminated[name] ~= true
		then
			award_score(name, score_per_survivor)
		else
			award_score(name, 10)
		end
	end

	ctf_modebase.summary.set_winner(winner_text)

	local match_rankings, special_rankings, rank_values, formdef =
		ctf_modebase.summary.get()
	if formdef then
		formdef.title = winner_text
	end

	if match_rankings and rank_values and formdef then
		for _, player in ipairs(connected) do
			ctf_modebase.summary.show_gui(
				player:get_player_name(),
				match_rankings,
				special_rankings,
				rank_values,
				formdef
			)
		end
	end

	ctf_modebase.start_new_match(5)
end

local function check_for_winner(team)
	-- Check if team has any alive players (HP > 0)
	local has_alive = false
	local players = state.alive_players[team]
	if players then
		for pname in pairs(players) do
			local p = core.get_player_by_name(pname)
			if p and p:get_hp() > 0 and not is_elysium_player(pname) then
				has_alive = true
				break
			end
		end
	end

	if has_alive then
		return
	end

	announce_team_defeat(team)
	spectator.reassign_team_spectators(team)
	timer.update_round_huds()

	-- Check if only one or zero teams remain undefeated
	local undefeated_count = 0
	local last_undefeated = nil
	for tname, defeated in pairs(state.team_defeated) do
		if not defeated then
			undefeated_count = undefeated_count + 1
			last_undefeated = tname
		end
	end

	if undefeated_count <= 1 then
		declare_winner(last_undefeated)
	end
end

local function end_round_due_to_time()
	if state.winner_announced then
		return
	end

	local counts = timer.get_alive_counts()
	local best_team = nil
	local best_count = -1
	local tie = false

	for _, team_name in ipairs(ctf_teams.teamlist) do
		local count = counts[team_name]
		if count then
			if count > best_count then
				best_team = team_name
				best_count = count
				tie = false
			elseif count == best_count then
				tie = true
			end
		end
	end

	if not best_team or best_count <= 0 or tie then
		declare_winner(nil)
	else
		declare_winner(best_team)
	end
end

timer.set_timeout_handler(end_round_due_to_time)

ctf_api.register_on_match_start(function()
	if
		ctf_modebase.current_mode ~= "rush"
		or not state.match_id
		or state.round_timer_active
	then
		return
	end

	timer.start_round(timer.ROUND_DURATION)
end)

local function remove_flags()
	if not ctf_map.current_map then
		return
	end

	for _, teamdef in pairs(ctf_map.current_map.teams or {}) do
		if teamdef.flag_pos then
			local base_pos = vector.new(teamdef.flag_pos)
			local top_pos = vector.add(base_pos, { x = 0, y = 1, z = 0 })

			local node = core.get_node_or_nil(base_pos)
			if node and node.name ~= "air" then
				core.swap_node(base_pos, { name = "air" })
			end

			local top_node = core.get_node_or_nil(top_pos)
			if top_node and top_node.name ~= "air" then
				core.swap_node(top_pos, { name = "air" })
			end
		end
	end
end

local function init_alive_players()
	state.alive_players = {}
	state.team_defeated = {}

	if not ctf_map.current_map then
		return
	end

	for team in pairs(ctf_map.current_map.teams) do
		state.alive_players[team] = {}
		state.team_defeated[team] = false
		ctf_modebase.flag_captured[team] = nil
		ctf_modebase.flag_taken[team] = nil
	end
end

local function restore_player_max_hp(player)
	local name = player:get_player_name()
	local original = state.hp_modified[name]
	if original == nil then return end

	state.hp_modified[name] = nil
	player:set_properties({ hp_max = 20 })
end

-- Undo every spectator-only change (vanish, attachment, meta, max hp) so that
-- the player becomes visible again. state.eliminated is intentionally kept so
-- that spectating can be restored when the player joins back during the match.
local function reset_player_spectator_state(player, pname)
	spectator.restore_state(player)
	spectator.disable_vanish(player)
	restore_player_max_hp(player)
	state.vanish_active[pname] = nil
end

local function restore_all_players()
	for name, _ in pairs(state.participants) do
		if is_elysium_player(name) then
			state.participants[name] = nil
			state.eliminated[name] = nil

			local team = ctf_teams.get(name)
			if team then
				state.alive_players[team] = nil
			end
		end
	end
	for _, player in ipairs(core.get_connected_players()) do
		local name = player:get_player_name()
		-- Do not touch Elysium player.
		if not is_elysium_player(name) then
			spectator.restore_state(player)
			spectator.disable_vanish(player)
			restore_player_max_hp(player)
			if state.initial_team[name] then
				ctf_teams.non_team_players[name] = nil
			end
		end
		state.eliminated[name] = nil
		state.revives_left[name] = nil
		timer.clear_round_hud(name)
	end
	state.match_id = nil

	timer.reset()
end

local function is_rush_active()
	return ctf_modebase.current_mode == "rush"
end

ctf_modebase.register_mode("rush", {
	vote_label = core.colorize("orange", "One Revive, Last Team Standing"),
	hp_regen = 0.3,
	physics = { sneak_glitch = true, new_move = true },
	flag_hud_labels = {
		noun = "base",
		captured = "defeated",
	},
	is_bound_item = function(_, name)
		if name == "spectator_teleport:item" or name == "teleport_coin:coin" then
			return true
		end
	end,
	-- Spectators may observe every living player, not only their own team
	spectator_observe_all = true,
	get_respawn_immunity_duration = function(player)
		if state.eliminated[player:get_player_name()] then
			return false
		end
	end,
	vote_title_suffix = " (Test Phase)",
	on_prevote = function()
		-- Active only on weekends (Saturday and Sunday), unless overridden
		-- with /wannarush. Values: 0 = weekend only, 1 = every day, 2 = disabled.
		local setting = storage:get_int(STORAGE_KEY)
		if setting == 2 then
			return false
		end
		if setting == 1 then
			return true
		end
		local today = tonumber(os.date("%w"))
		return today == 0 or today == 6
	end,
	vote_max_rounds = 5,
	treasures = {
		["default:cobble"] = {
			min_count = 30,
			max_count = 99,
			rarity = 0.25,
			max_stacks = 2,
		},
		["default:wood"] = {
			min_count = 20,
			max_count = 80,
			rarity = 0.25,
			max_stacks = 2,
		},
		["default:ladder_wood"] = {
			max_count = 16,
			rarity = 0.35,
			max_stacks = 4,
		},
		["default:torch"] = {
			max_count = 20,
			rarity = 0.3,
			max_stacks = 4,
		},
		["default:pick_steel"] = { rarity = 0.35, max_stacks = 2 },
		["ctf_melee:sword_steel"] = { rarity = 0.25, max_stacks = 2 },
		["ctf_melee:sword_mese"] = { rarity = 0.08, max_stacks = 1 },
		["ctf_ranged:pistol_loaded"] = { rarity = 0.25, max_stacks = 2 },
		["ctf_ranged:rifle_loaded"] = { rarity = 0.2, max_stacks = 1 },
		["ctf_ranged:shotgun_loaded"] = { rarity = 0.1, max_stacks = 1 },
		["ctf_ranged:assault_rifle_loaded"] = { rarity = 0.08, max_stacks = 1 },
		["ctf_ranged:ammo"] = {
			min_count = 3,
			max_count = 12,
			rarity = 0.3,
			max_stacks = 2,
		},
		["ctf_healing:bandage"] = { rarity = 0.35, max_stacks = 2 },
		["ctf_healing:medkit"] = { rarity = 0.07, max_stacks = 1 },
		["grenades:frag"] = { rarity = 0.18, max_stacks = 2 },
		["grenades:smoke"] = { rarity = 0.2, max_stacks = 2 },
		["wind_charges:wind_charge"] = {
			min_count = 3,
			max_count = 6,
			rarity = 0.25,
			max_stacks = 1,
		},
		["default:apple"] = {
			min_count = 4,
			max_count = 12,
			rarity = 0.25,
			max_stacks = 2,
		},
		["ctf_landmine:landmine"] = {
			min_count = 1,
			max_count = 4,
			rarity = 0.12,
			max_stacks = 1,
		},
	},
	team_chest_items = {
		"default:cobble 80",
		"default:wood 80",
		"default:torch 30",
		"ctf_teams:door_steel 2",
		"ctf_healing:heal_block",
	},
	rankings = rankings,
	recent_rankings = recent_rankings,
	summary_ranks = {
		_sort = "score",
		"score",
		"kills",
		"kill_assists",
		"deaths",
		"hp_healed",
	},
	build_timer = 50,
	stuff_provider = function()
		return {
			"default:sword_steel",
			"default:pick_steel",
			"default:torch 20",
			"teleport_coin:coin",
		}
	end,
	initial_stuff_item_levels = features.initial_stuff_item_levels,
	get_ranking = features.get_ranking,
	get_recent_ranking = features.get_recent_ranking,
	get_player_label = features.get_player_label,
	get_player_nametag_color = features.get_player_nametag_color,
	get_player_nametag_bgcolor = features.get_player_nametag_bgcolor,
	on_mode_start = function()
		ctf_modebase.bounties.bounty_reward_func =
			ctf_modebase.bounty_algo.kd.bounty_reward_func
		ctf_modebase.bounties.get_next_bounty =
			ctf_modebase.bounty_algo.kd.get_next_bounty
		reset_state()
	end,
	on_mode_end = function()
		ctf_modebase.bounties.bounty_reward_func = old_bounty_reward_func
		ctf_modebase.bounties.get_next_bounty = old_get_next_bounty
		restore_all_players()
	end,
	on_new_match = function()
		reset_state()
		features.on_new_match()

		state.match_id = new_match_id()
		init_alive_players()

		core.after(0, function()
			remove_flags()
			update_flag_huds()
			timer.update_round_huds()
		end)
		for team in pairs(state.alive_players) do
			for pname in pairs(state.alive_players[team]) do
				if is_elysium_player(pname) then
					state.alive_players[team][pname] = nil
				end
			end
		end
	end,
	on_match_end = function()
		restore_all_players()
		reset_state()
		features.on_match_end()
	end,
	team_allocator = function(player)
		local name
		if type(player) == "string" then
			name = player
		elseif player and player.is_player and player:is_player() then
			name = player:get_player_name()
		end
		if not name or is_elysium_player(name) then
			return
		end
		if state.eliminated[name] then
			return
		end
		return features.team_allocator(player)
	end,
	on_allocplayer = function(player, new_team, old_team, force, team_unchanged)
		local pname = player and player:get_player_name()
		if not pname or is_elysium_player(pname) then
			return
		end
		state.participants[pname] = true
		-- If old_team is nil (e.g., player leaving elysium), find and remove from any team
		if not old_team then
			for team, players in pairs(state.alive_players) do
				if players[pname] then
					old_team = team
					team_unchanged = old_team == new_team
					break
				end
			end
		end

		if old_team and not team_unchanged and state.alive_players[old_team] then
			state.alive_players[old_team][pname] = nil
			announce_last_survivor(old_team)

			if
				not state.team_defeated[old_team]
				and not next(state.alive_players[old_team])
			then
				check_for_winner(old_team)
			else
				timer.update_round_huds()
			end
			spectator.reassign_team_spectators(old_team)
		end
		store_initial_team(pname, new_team)

		if state.eliminated[pname] then
			core.after(0, function()
				local current = core.get_player_by_name(pname)
				if current then
					spectator.make_spectator(current)
					hud_events.new(pname, {
						text = "You have no revives left and are spectating this round.",
						color = "warning",
						quick = true,
					})
				end
			end)
			return
		end

		local revives = state.revives_left[pname]
		if revives == nil then
			revives = MAX_REVIVES
		end
		state.revives_left[pname] = revives

		state.alive_players[new_team] = state.alive_players[new_team] or {}
		state.alive_players[new_team][pname] = true

		spectator.restore_state(player)
		spectator.disable_vanish(player)
		spectator.reassign_team_spectators(new_team)
		timer.update_round_huds()

		features.on_allocplayer(player, new_team, old_team, force, team_unchanged)
	end,
	on_leaveplayer = function(player)
		local pname = player and player:get_player_name()
		if not pname then
			return
		end
		local team = state.initial_team[pname]
		if is_elysium_player(pname) then
			if team and state.alive_players[team] then
				state.alive_players[team][pname] = nil
				if not next(state.alive_players[team]) then
					check_for_winner(team)
				end
			end
			state.participants[pname] = nil
			return
		end

		if team and state.alive_players[team] then
			state.alive_players[team][pname] = nil
		end

		reset_player_spectator_state(player, pname)
		timer.clear_round_hud(pname)

		if team then
			announce_last_survivor(team)
			spectator.reassign_team_spectators(team)
		end

		if team and state.alive_players[team] and not state.team_defeated[team] then
			if not next(state.alive_players[team]) then
				check_for_winner(team)
			end
		end

		timer.update_round_huds()
		features.on_leaveplayer(player)
	end,
	on_dieplayer = function(player, reason)
		if not ctf_modebase.match_started then
			return
		end

		local pname = player:get_player_name()
		local team = ctf_teams.get(pname)

		local revives = state.revives_left[pname]
		if revives == nil then
			revives = MAX_REVIVES
			state.revives_left[pname] = revives
		end

		revives = revives - 1
		state.revives_left[pname] = revives

		if revives >= 0 then
			if revives == 0 then
				hud_events.new(pname, {
					text = "Last life! Stay alive!",
					color = "warning",
					quick = true,
				})
			else
				hud_events.new(pname, {
					text = string.format("%d revives remaining", revives),
					color = "info",
					quick = true,
				})
			end
		else
			state.eliminated[pname] = true
			if team and state.alive_players[team] then
				state.alive_players[team][pname] = nil
				announce_last_survivor(team)
				spectator.reassign_team_spectators(team)
			end
			hud_events.new(pname, {
				text = "You are out of revives! Spectating after respawn...",
				color = "warning",
				quick = true,
			})
		end

		if revives < 0 then
			timer.update_round_huds()
		end

		features.on_dieplayer(player, reason)

		if revives < 0 and team then
			check_for_winner(team)
		end
	end,
	on_respawnplayer = function(player)
		local pname = player:get_player_name()

		if state.eliminated[pname] then
			core.after(0, function()
				local p = core.get_player_by_name(pname)
				if not p then
					return
				end
				spectator.make_spectator(p)
				hud_events.new(pname, {
					text = "Spectating — thanks for playing!",
					color = "info",
					quick = true,
				})
			end)
			return
		end

		features.on_respawnplayer(player)

		local revives = state.revives_left[pname]
		if revives then
			local text
			local color = "info"

			if revives == 0 then
				text = "Last life! No revives remaining."
				color = "warning"
			else
				text = string.format("%d revives remaining", revives)
			end

			hud_events.new(pname, {
				text = text,
				color = color,
				quick = true,
			})
		end
	end,
	on_healplayer = features.on_healplayer,
	can_punchplayer = features.can_punchplayer,
	on_punchplayer = features.on_punchplayer,
	player_is_pro = features.player_is_pro,
	can_take_flag = function()
		return false
	end,
	on_flag_take = function() end,
	on_flag_drop = function() end,
	on_flag_capture = function() end,
	on_flag_rightclick = function() end,
	get_item_value = features.get_item_value,
	get_chest_access = features.get_chest_access,
})

-- Spectators have no team, so ctf_modebase skips the mode's on_leaveplayer
-- callback for them. Reset their spectator-only state on leave regardless,
-- but keep state.eliminated so spectating is restored on rejoin.
core.register_on_leaveplayer(function(player)
	if ctf_modebase.current_mode ~= "rush" then
		return
	end
	local pname = player:get_player_name()
	if
		not state.eliminated[pname]
		and not state.vanish_active[pname]
		and not spectator.get_spectator_state(player)
	then
		return
	end
	reset_player_spectator_state(player, pname)
	timer.clear_round_hud(pname)
end)

-- Register elysium callbacks if elysium module is available
if ctf_jma_elysium then
	ctf_jma_elysium.register_on_prejoin(function(player)
		if ctf_modebase.current_mode ~= "rush" then
			return
		end
		local name = player:get_player_name()

		-- Spectators may enter Elysium: detach them from the observed player and
		-- restore a normal visible state so no vanish/attachment state carries
		-- over. state.eliminated is kept so they still spectate the round and
		-- cannot leave Elysium until the match ends.
		if state.eliminated[name] or state.vanish_active[name] then
			player:set_detach()
			player:set_camera({ mode = "first" })
			player:set_camera({ mode = "any" })
			reset_player_spectator_state(player, name)
		end

		-- Remove player from their team in rush mode first so we don't reattach to them
		local player_team = ctf_teams.get(name)
		for team, players in pairs(state.alive_players) do
			if players[name] then
				player_team = player_team or team
				state.alive_players[team][name] = nil
				-- Check if team is now empty
				if not next(state.alive_players[team]) then
					check_for_winner(team)
				else
					-- Update HUDs to reflect player left team
					timer.update_round_huds()
				end
				break
			end
		end

		-- Reassign spectators (detaches them if no anchor remains)
		if player_team then
			spectator.reassign_team_spectators(player_team)
		end
	end)

	ctf_jma_elysium.register_on_leave(function(player, elysium_data)
		if ctf_modebase.current_mode ~= "rush" then
			return
		end

		-- When leaving elysium, check if player should rejoin their team
		-- The player will be reallocated via normal team allocation flow
		-- Just ensure HUD is updated
		timer.update_round_huds()
	end)
end

core.register_globalstep(function(dtime)
	if ctf_modebase.current_mode ~= "rush" then
		return
	end
	timer.on_globalstep(dtime)
end)

core.register_on_joinplayer(function(player)
	local name = player:get_player_name()
	if is_elysium_player(name) then
		spectator.restore_state(player)
		spectator.disable_vanish(player)
		state.eliminated[name] = nil
		state.participants[name] = nil
		return
	end
	local spec_state = spectator.get_spectator_state(player)
	if spec_state and spec_state.match then
		if
			not is_rush_active()
			or not state.match_id
			or spec_state.match ~= state.match_id
		then
			spectator.restore_state(player)
			return
		end
	elseif state.eliminated[name] and is_rush_active() and state.match_id then
		-- Player left mid-match while spectating; restore the spectator state.
		spec_state = {
			match = state.match_id,
			team = state.initial_team[name],
		}
	else
		return
	end

	if spec_state.team then
		state.initial_team[name] = spec_state.team
	end

	state.participants[name] = true
	state.vanish_active[name] = nil
	state.eliminated[name] = true
	ctf_teams.remove_online_player(name)
	ctf_teams.player_team[name] = nil

	local match_id = spec_state.match

	core.after(0, function()
		if
			not is_rush_active()
			or state.match_id ~= match_id
			or not state.eliminated[name]
		then
			return
		end

		local current = core.get_player_by_name(name)
		if not current then
			return
		end

		spectator.make_spectator(current)
	end)

	hud_events.new(name, {
		text = "You have no revives left and are spectating this round.",
		color = "warning",
		quick = true,
	})
end)

rush_api.is_spectator = spectator.is_spectator
rush_api.for_each_spectator = spectator.for_each_spectator
rush_api.get_match_id = function()
	return state.match_id
end
rush_api._state = state

ctf_core.include_files("chat.lua")

core.register_chatcommand("wannarush", {
	privs = { dev = true },
	func = function(name, param)
		local args = param:split(" ")
		local mode = args[1] or ""

		if mode == "on" then
			storage:set_int(STORAGE_KEY, 1)
			return true, "Every day mode"
		end
		if mode == "off" then
			storage:set_int(STORAGE_KEY, 0)
			return true, "Weekend mode"
		end
		if mode == "disable" then
			storage:set_int(STORAGE_KEY, 2)
			return true, "Rush mode disabled"
		end

		local setting = storage:get_int(STORAGE_KEY)
		local status
		if setting == 2 then
			status = "Disabled"
		elseif setting == 1 then
			status = "Every day"
		else
			status = "Weekend only"
		end

		return true, "Rush mode is currently: " .. status
			.. ".\n" .. "Usage: /wannarush [on|off|disable]"
	end,
})
