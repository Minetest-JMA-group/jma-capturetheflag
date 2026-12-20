-- Christmas event for JMA CTF.

xmas_event = {}

-- luacheck: ignore month day
local month = tonumber(os.date("%m"))
local day = tonumber(os.date("%d"))

if not ((month == 12 and day >= 20) or (month == 1 and day <= 10)) then
	return
end

xmas_event.is_event_active = true

local REWARD = 1

xmas_event.COLORS = { "red", "green", "blue", "violet", "orange" }
xmas_event.COIN_KEY = "xmas_event:coins:" .. os.date("%Y")

-- Per-player event state: the delivered counter, the carried presents and the
-- match token that ensures presents carried from a previous match are not
-- delivered in the current one. Kept in memory only, never persisted.
local player_ctx = {}

-- Only treasures at or below this spawn rarity count as rare loot.
local RARE_TREASURE_RARITY = 0.2
-- Cooldowns for opening delivered trophies. State is kept in memory by the
-- ctf_core cooldown tables (not in player metadata).
local OWN_TROPHY_COOLDOWN_TIME = 3
local OTHER_TROPHY_COOLDOWN_TIME = 15
local OWN_TROPHY_COOLDOWN = ctf_core.init_cooldowns()
local OTHER_TROPHY_COOLDOWN = ctf_core.init_cooldowns()

-- A fresh wave of ordinary presents appears periodically during an active
-- match. Delivered trophy presents are left untouched.
local GIFT_RESPAWN_INTERVAL = 5 * 60
local MAX_CARRY = 8

local hud = mhud.init()
local CARRY_HUD = "xmas_event:carry"
local tree_positions = {}
local gift_positions = {}
local gift_respawn_generation = 0

--- @param player ObjectRef
--- @return integer
function xmas_event.get_coins(player)
	return player:get_meta():get_int(xmas_event.COIN_KEY)
end

--- Awards coins and returns the new total.
--- @param player ObjectRef
--- @param amount integer
--- @return integer
function xmas_event.give_coins(player, amount)
	local meta = player:get_meta()
	local total = meta:get_int(xmas_event.COIN_KEY) + amount

	meta:set_int(xmas_event.COIN_KEY, total)
	return total
end

--- @param player ObjectRef
--- @return { delivered: integer, carrying: table[] }
local function get_player_ctx(player)
	local pname = player:get_player_name()
	local ctx = player_ctx[pname]

	if not ctx then
		ctx = { delivered = 0, carrying = {} }
		player_ctx[pname] = ctx
	end

	return ctx
end

--- @param player ObjectRef
--- @return integer
function xmas_event.get_delivered(player)
	return get_player_ctx(player).delivered
end

--- @param color string
--- @return string
function xmas_event.gift_node(color)
	return "xmas_event:gift_" .. color
end

local function clear_carry(player)
	get_player_ctx(player).carrying = {}
end

--- Returns the list of presents the player is currently carrying. Each entry
--- stores the origin team, the node name and the position it was taken from,
--- so it can be restored if the player dies before delivering it.
--- @param player ObjectRef
--- @return { team: string, node: string, pos: Vector, delivered_by: string }[]
local function get_carry(player)
	return get_player_ctx(player).carrying
end

-- Prevent taking an enemy flag while the player is carrying stolen presents.
-- flag_on_punch is the central entry point used by all flag nodes, so wrapping
-- it here keeps the restriction in one place without changing CTF core.
local old_flag_on_punch = ctf_modebase.flag_on_punch

local function flag_on_punch_with_presents(puncher, nodepos, node)
	if ctf_modebase.match_started and puncher and puncher:is_player() and node and node.name then
		local top = node.name:find("top_")
		local pteam = ctf_teams.get(puncher)

		if top and pteam then
			local target_team = node.name:sub(top + 4)

			if target_team ~= pteam and #get_carry(puncher) > 0 then
				hud_events.new(puncher:get_player_name(), {
					text = "You can't take the flag while carrying stolen presents! "
						.. "Deliver them first.",
					color = "warning",
					quick = true,
				})
				return
			end
		end
	end

	return old_flag_on_punch(puncher, nodepos, node)
end

rawset(ctf_modebase, "flag_on_punch", flag_on_punch_with_presents)

--- Refreshes the "you are carrying a present" HUD indicator.
--- @param player ObjectRef
function xmas_event.update_hud(player)
	if not player or not player:is_player() then
		return
	end

	local carrying = get_carry(player)

	if #carrying > 0 then
		local teams = {}
		local seen = {}

		for _, item in ipairs(carrying) do
			local team = item.team or "?"

			if not seen[team] then
				seen[team] = true
				teams[#teams + 1] = team
			end
		end

		local text = string.format(
			"Carrying %d/%d stolen present(s) from the %s team! "
				.. "Left-click your Christmas tree to deliver.",
			#carrying,
			MAX_CARRY,
			table.concat(teams, ", ")
		)

		if hud:exists(player, CARRY_HUD) then
			hud:change(player, CARRY_HUD, { text = text })
		else
			hud:add(player, CARRY_HUD, {
				type = "text",
				position = { x = 0.5, y = 0.6 },
				alignment = { x = 0, y = 1 },
				offset = { x = 0, y = 0 },
				text = text,
				color = 0xFFFFFF,
			})
		end
	elseif hud:exists(player, CARRY_HUD) then
		hud:remove(player, CARRY_HUD)
	end
end

--- Called from the gift node's can_dig callback.
--- @param pos Vector
--- @param player ObjectRef
--- @return boolean
function xmas_event.can_dig_gift(pos, player)
	if not player or not player:is_player() then
		return false
	end

	if not ctf_modebase.match_started then
		hud_events.new(player:get_player_name(), {
			text = "Match is not started yet",
			color = "warning",
			quick = true,
		})
		return false
	end

	local pteam = ctf_teams.get(player)

	if not pteam then
		return false
	end

	if ctf_modebase.taken_flags[player:get_player_name()] then
		hud_events.new(player:get_player_name(), {
			text = "You can't take presents while carrying a flag! Capture or return it first.",
			color = "warning",
			quick = true,
		})
		return false
	end

	local gift_team = core.get_meta(pos):get_string("team")

	-- Unclaimed nodes may be cleaned up by admins.
    if gift_team == "" then
		return true
	end

	if gift_team == pteam then
		hud_events.new(player:get_player_name(), {
			text = "You can only destroy enemy presents!",
			color = "warning",
			quick = true,
		})
		return false
	end

	local carrying = get_carry(player)

	if #carrying >= MAX_CARRY then
		hud_events.new(player:get_player_name(), {
			text = string.format(
				"You can carry at most %d presents at once! Deliver them first.",
				MAX_CARRY
			),
			color = "warning",
			quick = true,
		})
		return false
	end

	return true
end

--- Spawns a short burst of sparkle particles at the given position.
--- @param pos Vector
--- @param color string
local function spawn_gift_particles(pos, color)
	core.add_particlespawner({
		amount = 12,
		time = 0.001,
		minpos = { x = pos.x - 0.5, y = pos.y - 0.5, z = pos.z - 0.5 },
		maxpos = { x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5 },
		minvel = vector.new(-1, -1, -1),
		maxvel = vector.new(1, 1, 1),
		minacc = { x = 0, y = -0.5, z = 0 },
		maxacc = { x = 0, y = -1, z = 0 },
		minexptime = 1,
		maxexptime = 1.5,
		minsize = 1.5,
		maxsize = 2.5,
		collisiondetection = true,
		vertical = false,
		glow = 5,
		texture = "random_gifts_spark.png^[multiply:" .. (color or "white"),
	})
end

--- Called from the gift node's on_dig callback. Marks the present as stolen.
--- @param pos Vector
--- @param node table
--- @param digger ObjectRef
--- @return boolean
function xmas_event.on_dig_gift(pos, node, digger)
	if not digger or not digger:is_player() then
		return false
	end

	if not ctf_modebase.match_started then
		hud_events.new(digger:get_player_name(), {
			text = "Match is not started yet",
			color = "warning",
			quick = true,
		})
		return false
	end

	local pteam = ctf_teams.get(digger)

	if not pteam then
		return false
	end

	local node_meta = core.get_meta(pos)
	local gift_team = node_meta:get_string("team")
	local delivered_by = node_meta:get_string("delivered_by")

    if gift_team == "" or gift_team == pteam then
		hud_events.new(digger:get_player_name(), {
			text = "Your team's presents cannot be stolen!",
			color = "warning",
			quick = true,
		})
		return false
	end

	local carrying = get_carry(digger)

	if #carrying >= MAX_CARRY then
		return false
	end

	-- Remove the node first. core.node_dig() calls can_dig() again, so the
	-- carried list must not be updated before that check, otherwise the second
	-- present fails the carry limit check and would not be removed.
	if not core.node_dig(pos, node, digger) then
		return false
	end

	carrying[#carrying + 1] = {
		team = gift_team,
		node = node.name,
		pos = { x = pos.x, y = pos.y, z = pos.z },
		delivered_by = delivered_by,
	}
	xmas_event.update_hud(digger)

	local color = node.name:sub(#"xmas_event:gift_" + 1)
	spawn_gift_particles(pos, color == "stolen" and "yellow" or color)

	hud_events.new(digger:get_player_name(), {
		text = "Stole a present from the " .. gift_team
			.. " team! Return to your Christmas tree and left-click it.",
		color = "success",
		quick = true,
	})

	return true
end

--- Called when a player punches (left-clicks) a Christmas tree.
--- @param pos Vector
--- @param node table
--- @param puncher ObjectRef
--- @return boolean
function xmas_event.deliver_gift(pos, node, puncher)
	if not ctf_modebase.match_started or not puncher or not puncher:is_player() then
		return false
	end

	local pname = puncher:get_player_name()
	local pteam = ctf_teams.get(puncher)

	if not pteam then
		return false
	end

	local tree_team = core.get_meta(pos):get_string("team")

	if tree_team == "" then
		return false
	end

	if tree_team ~= pteam then
		hud_events.new(puncher:get_player_name(), {
			text = "This is not your team's Christmas tree!",
			color = "warning",
			quick = true,
		})
		return false
	end

	local carrying = get_carry(puncher)
	local deliverable = {}

	for _, item in ipairs(carrying) do
		if item.team and item.team ~= pteam then
			deliverable[#deliverable + 1] = item
		end
	end

	if #deliverable == 0 then
		return false
	end

	local delivered = #deliverable
	local rewarded = delivered * REWARD
	local trophies_placed = 0
	local teams = {}
	local seen = {}

	for _, item in ipairs(deliverable) do
		if xmas_event.place_delivered_gift(pos, pteam, pname) then
			trophies_placed = trophies_placed + 1
		end

		if not seen[item.team] then
			seen[item.team] = true
			teams[#teams + 1] = item.team
		end
	end

	local ctx = get_player_ctx(puncher)
	ctx.carrying = {}
	ctx.delivered = ctx.delivered + delivered

	local total = xmas_event.give_coins(puncher, rewarded)
	local missing = delivered - trophies_placed

	xmas_event.update_hud(puncher)

	hud_events.new(puncher:get_player_name(), {
		text = string.format(
			"Delivered %d present(s)! +%d Xmas coin(s) (total %d)%s",
			delivered,
			rewarded,
			total,
			missing > 0
					and string.format(" - %d trophy spot(s) unavailable", missing)
				or ""
		),
		color = "success",
		quick = true,
	})

	spawn_gift_particles(pos, "yellow")

	ctf_teams.hud_events_broadcast(teams, {
		text = string.format(
			"%s stealed %d of your present(s)!",
			pname,
			delivered
		),
		color = "danger",
		scroll = true
	})

	return true
end

--- Builds a weighted list of rare items available in the current CTF mode.
--- Treasures at or below RARE_TREASURE_RARITY are used first. If a mode has
--- none, its rarest treasure tier is used instead. Modes without a treasure
--- table (for example Chaos) fall back to their team chest items.
--- @return table[] pool
--- @return number total_weight
local function get_mode_item_pool()
	local mode = ctf_modebase:get_current_mode()

	if not mode then
		return {}, 0
	end

	local treasures = {}

	for name, def in pairs(mode.treasures or {}) do
		if type(def) == "table" then
			treasures[name] = table.copy(def)
		end
	end

	if ctf_map.treasure and ctf_map.treasure.treasure_from_string
		and ctf_map.current_map
	then
		for name, def in pairs(
			ctf_map.treasure.treasure_from_string(ctf_map.current_map.treasures)
		) do
			treasures[name] = def
		end
	end

	local pool = {}
	local total_weight = 0

	--- @param name string
	--- @param min_count integer?
	--- @param max_count integer?
	--- @param weight number?
	local function add(name, min_count, max_count, weight)
		local stack = ItemStack(name)
		local item_name = stack:get_name()
		local item_def = core.registered_items[item_name]

		if item_name == "" or not item_def or not weight or weight <= 0 then
			return
		end

		min_count = math.max(1, tonumber(min_count) or 1)
		max_count = math.max(min_count, tonumber(max_count) or min_count)
		max_count = math.min(max_count, math.max(1, item_def.stack_max or max_count))
		min_count = math.min(min_count, max_count)

		pool[#pool + 1] = {
			name = item_name,
			min_count = min_count,
			max_count = max_count,
			weight = weight,
		}
		total_weight = total_weight + weight
	end

	--- @param max_rarity number
	local function add_rare_treasures(max_rarity)
		for name, def in pairs(treasures) do
			local rarity = def.rarity or 0.5

			if rarity <= max_rarity then
				add(name, def.min_count, def.max_count, 1)
			end
		end
	end

	add_rare_treasures(RARE_TREASURE_RARITY)

	if #pool == 0 and next(treasures) then
		-- No treasure matches the global rare threshold; use the rarest tier
		-- this particular mode provides instead.
		local min_rarity

		for _, def in pairs(treasures) do
			local rarity = def.rarity or 0.5

			if not min_rarity or rarity < min_rarity then
				min_rarity = rarity
			end
		end

		if min_rarity then
			add_rare_treasures(min_rarity + 1e-9)
		end
	end

	if #pool == 0 then
		-- Team chest items use the "<item> <count>" itemstring format.
		for _, itemstring in ipairs(mode.team_chest_items or {}) do
			local stack = ItemStack(itemstring)

			add(stack:get_name(), stack:get_count(), stack:get_count(), 1)
		end
	end

	return pool, total_weight
end

--- Picks a random rare item available in the current CTF mode.
--- @return ItemStack?
function xmas_event.pick_mode_item()
	local pool, total_weight = get_mode_item_pool()

	if #pool == 0 or total_weight <= 0 then
		return nil
	end

	local roll = math.random() * total_weight
	local chosen = pool[#pool]

	for _, entry in ipairs(pool) do
		roll = roll - entry.weight

		if roll <= 0 then
			chosen = entry
			break
		end
	end

	local stack = ItemStack(chosen.name)
	stack:set_count(math.random(chosen.min_count, chosen.max_count))

	return stack
end

--- @param pos Vector
--- @param node table
--- @param clicker ObjectRef
--- @param itemstack ItemStack?
--- @return ItemStack?
function xmas_event.open_gift(pos, node, clicker, itemstack)
    if not clicker or not clicker:is_player() then
        return
    end

	if not ctf_modebase.match_started then
		hud_events.new(clicker:get_player_name(), {
			text = "Match is not started yet",
			color = "warning",
			quick = true,
		})
	end

	if node.name ~= xmas_event.gift_node("stolen") then
		return
	end

	local pname = clicker:get_player_name()
	local pteam = ctf_teams.get(clicker)

	if not pteam then
		return
	end

	local node_meta = core.get_meta(pos)
	local gift_team = node_meta:get_string("team")

	if gift_team == "" or gift_team ~= pteam then
		return
	end

	local delivered_by = node_meta:get_string("delivered_by")
	local is_own = delivered_by ~= "" and delivered_by == pname
	local cooldown = is_own and OWN_TROPHY_COOLDOWN or OTHER_TROPHY_COOLDOWN
	local cooldown_time = is_own and OWN_TROPHY_COOLDOWN_TIME or OTHER_TROPHY_COOLDOWN_TIME
	local active = cooldown:get(clicker)

	if active then
		local remaining = active._time - (os.clock() - active.start_time)

		if remaining > 0 then
			hud_events.new(clicker:get_player_name(), {
				text = string.format(
					"You can open %s again in %s.",
					is_own and "your own trophies"
						or "trophies delivered by other team members",
					algorithms.time_to_string(remaining)
				),
				color = "warning",
				quick = true,
			})
			return
		end
	end

	local stack = xmas_event.pick_mode_item()

	if not stack then
		hud_events.new(clicker:get_player_name(), {
			text = "This stolen present contains no rare loot for the current mode.",
			color = "warning",
			quick = true,
		})
		return
	end

	local inv = clicker:get_inventory()
	local leftover = inv:add_item("main", stack)
	local added = stack:get_count() - leftover:get_count()
	if added > 0 then
		core.debug(added .. "x " .. stack:get_name() .. " added to " .. pname .. "'s inventory.")
	end
	if not leftover:is_empty() then
		core.add_item(pos, leftover)
	end

	local def = core.registered_nodes[node.name]

	if def and def.sounds and def.sounds.dug then
		core.sound_play(def.sounds.dug, {
			pos = pos,
		}, true)
	end

	local item_def = core.registered_items[stack:get_name()]
	local count = stack:get_count()
	local label = item_def and item_def.description or stack:get_name()

	hud_events.new(clicker:get_player_name(), {
		text = string.format(
			"You opened a stolen present and found: %s%s!",
			count > 1 and (count .. "x ") or "",
			label
		),
		color = "success",
		quick = true,
	})

	core.remove_node(pos)
	cooldown:set(clicker, cooldown_time)

	-- on_rightclick replaces the player's wielded itemstack with whatever this
	-- function returns. inv:add_item() may have placed the reward into the
	-- (previously empty) wield slot, so we must return the CURRENT wielded
	-- itemstack, not the stale `itemstack` argument taken before add_item().
	return clicker:get_wielded_item()
end

--- Returns carried presents to the positions they were taken from when the
--- player dies before delivering them.
--- @param player ObjectRef
local function restore_carried_gifts(player)
	if not ctf_modebase.match_started or not player or not player:is_player() then
		return
	end

	local carrying = get_carry(player)

	if #carrying == 0 then
		return
	end

	local restored = 0

	for _, item in ipairs(carrying) do
		local p = item.pos
		local node_name = item.node

		if node_name and core.registered_nodes[node_name] then
			local return_pos = { x = p.x, y = p.y, z = p.z }

			core.set_node(return_pos, { name = node_name })
			local return_meta = core.get_meta(return_pos)
			return_meta:set_string("team", item.team or "")
			return_meta:set_string("delivered_by", item.delivered_by or "")
			restored = restored + 1
		end
	end

	clear_carry(player)
	xmas_event.update_hud(player)

	if restored > 0 then
		hud_events.new(player:get_player_name(), {
			text = string.format(
				"You died while carrying %d present(s); "
					.. "they were returned to their original spots.",
				restored
			),
			color = "warning",
			quick = true,
		})
	end
end

local function remove_placed_gifts(positions)
	for _, gift_pos in ipairs(positions) do
		local name = core.get_node(gift_pos).name

		if name:find("xmas_event:gift", 1, true) then
			core.remove_node(gift_pos)
		end
	end
end

--- Ordinary presents are the coloured, stealable gift nodes. Delivered
--- trophies (xmas_event:gift_stolen) must survive regeneration.
--- @param name string
--- @return boolean
local function is_ordinary_gift(name)
	return name ~= xmas_event.gift_node("stolen")
		and name:find("xmas_event:gift_", 1, true) ~= nil
end

--- Restores every ordinary present around the tree to a fresh one in the same
--- spot. Slots whose present was stolen or delivered/consumed (now air) are
--- refilled; delivered trophies (xmas_event:gift_stolen) are left untouched.
--- @param team string
--- @param positions Vector[]
--- @return integer respawned
local function regenerate_ordinary_gifts(team, positions)
	local respawned = 0

	for _, pos in ipairs(positions) do
		local name = core.get_node(pos).name

		if name == "air" or is_ordinary_gift(name) then
			local color = xmas_event.COLORS[math.random(#xmas_event.COLORS)]

			core.set_node(pos, { name = xmas_event.gift_node(color) })
			core.get_meta(pos):set_string("team", team)
			respawned = respawned + 1
		end
	end

	return respawned
end

--- Replaces the ordinary presents around every tree with a fresh wave, in place.
--- @return integer spawned
local function regenerate_gifts()
	local spawned = 0

	for team, tree_pos in pairs(tree_positions) do
		if core.get_node(tree_pos).name == "xmas_event:tree" then
			spawned = spawned + regenerate_ordinary_gifts(team, gift_positions[team] or {})
		else
			gift_positions[team] = nil
		end
	end

	if spawned > 0 then
		core.chat_send_all(core.colorize(
			"orange",
			"[Event] Fresh presents have appeared around the Christmas trees!"
		))
	end

	core.log("action", string.format(
		"[xmas_event] Respawned %d presents after %d minutes.",
		spawned,
		math.floor(GIFT_RESPAWN_INTERVAL / 60)
	))

	return spawned
end

--- Starts the recurring present-respawn timer for the current match.
local function schedule_gift_respawn()
	gift_respawn_generation = gift_respawn_generation + 1

	local generation = gift_respawn_generation

	local function tick()
		if generation ~= gift_respawn_generation or not ctf_modebase.match_started then
			return
		end

		regenerate_gifts()
		core.after(GIFT_RESPAWN_INTERVAL, tick)
	end

	core.after(GIFT_RESPAWN_INTERVAL, tick)
end

ctf_api.register_on_new_match(function()
	tree_positions = {}
	gift_positions = {}
	gift_respawn_generation = gift_respawn_generation + 1

	for _, player in ipairs(core.get_connected_players()) do
		clear_carry(player)
		xmas_event.update_hud(player)
	end

	local map = ctf_map.current_map

	if not map or not map.teams then
		return
	end

	local placements = {}
	local failed_team

	for team, team_def in pairs(map.teams) do
		if team_def.enabled ~= false then
			local tree_pos = xmas_event.place_tree(team)

			if not tree_pos then
				failed_team = team
				break
			end

			local gifts, spawned_positions = xmas_event.spawn_gifts(tree_pos, team)

			if gifts < xmas_event.GIFTS_MIN then
				-- Not enough room for the required number of presents.
				remove_placed_gifts(spawned_positions)
				core.remove_node(tree_pos)

				core.log("warning", string.format(
					"[xmas_event] No room for presents near the %s tree (%d/%d).",
					team,
					gifts,
					xmas_event.GIFTS_MIN
				))

				failed_team = team
				break
			end

			placements[#placements + 1] = {
				team = team,
				tree_pos = tree_pos,
				gift_positions = spawned_positions,
			}
		end
	end

	if failed_team then
		for _, placement in ipairs(placements) do
			remove_placed_gifts(placement.gift_positions)
			core.remove_node(placement.tree_pos)
		end

		core.log("warning", string.format(
			"[xmas_event] Event skipped: could not set up the %s team.",
			failed_team
		))
		return
	end

	if #placements == 0 then
		core.log("warning", "[xmas_event] Event skipped: no active teams.")
		return
	end

	local gift_count = 0

	for _, placement in ipairs(placements) do
		tree_positions[placement.team] = placement.tree_pos
		gift_positions[placement.team] = placement.gift_positions
		gift_count = gift_count + #placement.gift_positions
	end

	core.log("action", string.format(
		"[xmas_event] Placed %d tree(s) and %d present(s).",
		#placements,
		gift_count
	))
end)

ctf_api.register_on_match_start(function()
	if not next(tree_positions) then
		return
	end

	schedule_gift_respawn()

	for _, player in ipairs(core.get_connected_players()) do
		xmas_event.update_hud(player)
	end

	core.chat_send_all(core.colorize(
		"orange",
		"[Event] The present hunt begins! You can only destroy ENEMY presents. "
			.. "Deliver a stolen present to your own Christmas tree (left-click) "
			.. "to earn 1 Xmas coin. Spend coins with /seasonal_shop. "
			.. "Fresh presents appear every " .. algorithms.time_to_string(GIFT_RESPAWN_INTERVAL) .. "!"
	))
end)

ctf_api.register_on_match_end(function()
	gift_respawn_generation = gift_respawn_generation + 1

	for _, player in ipairs(core.get_connected_players()) do
		clear_carry(player)
		xmas_event.update_hud(player)
	end

	tree_positions = {}
	gift_positions = {}
end)

ctf_api.register_on_respawnplayer(function(player)
	-- HUD elements are cleared on respawn, so drop mhud's stale record
	-- and create the element again.
	if hud:exists(player, CARRY_HUD) then
		hud:remove(player, CARRY_HUD)
	end

	xmas_event.update_hud(player)
end)

core.register_on_dieplayer(function(player)
	restore_carried_gifts(player)
end)

core.register_on_leaveplayer(function(player)
	player_ctx[player:get_player_name()] = nil
end)

dofile(core.get_modpath("xmas_event") .. "/nodes.lua")
dofile(core.get_modpath("xmas_event") .. "/shop.lua")
dofile(core.get_modpath("xmas_event") .. "/placement.lua")
