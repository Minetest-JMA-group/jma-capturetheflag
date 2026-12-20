-- Placement of the Christmas tree and presents on the current CTF map.

-- Presents per tree scale with the number of connected players: 1 players
-- maps to GIFT_COUNT_MIN presents and 30 players to GIFT_COUNT_MAX.
local GIFT_COUNT_PLAYERS_MIN = 1
local GIFT_COUNT_PLAYERS_MAX = 30
local GIFT_COUNT_MIN = 4
local GIFT_COUNT_MAX = 25
local GIFT_RADIUS = 7
local TREE_SEARCH_MIN_RADIUS = 5
local TREE_SEARCH_MAX_RADIUS = 20
local TREE_CLEARANCE = 4
-- Nothing may be placed inside this cube around the flag.
local FLAG_DEAD_ZONE_RADIUS = 1
-- Presents must stay at least this far (horizontally) from the flag.
local GIFT_MIN_FLAG_DISTANCE = 5

xmas_event.GIFTS_MIN = GIFT_COUNT_MIN
xmas_event.GIFTS_MAX = GIFT_COUNT_MAX

--- @param radius integer
--- @return table[] offsets on the square ring at the given radius
local function ring_offsets(radius)
	local offsets = {}

	for dx = -radius, radius do
		for dz = -radius, radius do
			if math.max(math.abs(dx), math.abs(dz)) == radius then
				offsets[#offsets + 1] = { dx = dx, dz = dz }
			end
		end
	end

	return offsets
end

--- Offsets around the tree, ordered by distance, used both for spawning the
--- initial presents and for placing delivered presents.
local GIFT_OFFSETS = {}

do
	for dx = -GIFT_RADIUS, GIFT_RADIUS do
		for dz = -GIFT_RADIUS, GIFT_RADIUS do
			local dist_sq = dx * dx + dz * dz

			if dist_sq >= 1 and dist_sq <= GIFT_RADIUS * GIFT_RADIUS then
				GIFT_OFFSETS[#GIFT_OFFSETS + 1] = {
					dx = dx,
					dz = dz,
					dist_sq = dist_sq,
				}
			end
		end
	end

	table.sort(GIFT_OFFSETS, function(a, b)
		return a.dist_sq < b.dist_sq
	end)
end

-- Used only when the 1-2 node area is completely blocked.
local GIFT_FALLBACK_OFFSETS = ring_offsets(GIFT_RADIUS + 1)

-- Delivered trophies may use a few extra rings if the area around the tree is
-- already full, so successful deliveries are always placed next to the tree.
local DELIVERY_OFFSET_GROUPS = {
	GIFT_OFFSETS,
	GIFT_FALLBACK_OFFSETS,
	ring_offsets(GIFT_RADIUS + 2),
	ring_offsets(GIFT_RADIUS + 3),
}

-- Tree candidate offsets grouped by distance from the flag. Using an Euclidean
-- radius keeps the tree inside a 10 node circle while still preferring spots
-- closest to the base.
local TREE_OFFSETS_BY_DISTANCE = {}
local TREE_DISTANCES = {}

do
	local min_dist_sq = TREE_SEARCH_MIN_RADIUS * TREE_SEARCH_MIN_RADIUS
	local max_dist_sq = TREE_SEARCH_MAX_RADIUS * TREE_SEARCH_MAX_RADIUS

	for dx = -TREE_SEARCH_MAX_RADIUS, TREE_SEARCH_MAX_RADIUS do
		for dz = -TREE_SEARCH_MAX_RADIUS, TREE_SEARCH_MAX_RADIUS do
			local dist_sq = dx * dx + dz * dz

			if dist_sq >= min_dist_sq and dist_sq <= max_dist_sq then
				if not TREE_OFFSETS_BY_DISTANCE[dist_sq] then
					TREE_OFFSETS_BY_DISTANCE[dist_sq] = {}
					TREE_DISTANCES[#TREE_DISTANCES + 1] = dist_sq
				end

				table.insert(
					TREE_OFFSETS_BY_DISTANCE[dist_sq],
					{ dx = dx, dz = dz }
				)
			end
		end
	end

	table.sort(TREE_DISTANCES)
end

local function is_air(pos)
	local name = core.get_node(pos).name

	if name == "air" then
		return true
	end

	local def = core.registered_nodes[name]
	return def ~= nil and def.drawtype == "airlike"
end

local function is_solid_ground(pos)
	local name = core.get_node(pos).name

	if name == "air" or name == "ignore" then
		return false
	end

	-- Never treat our own nodes (or base furniture) as ground.
	if name:find("chest", 1, true)
		or name:find("flag", 1, true)
		or name:find("barrier", 1, true)
	then
		return false
	end

	local def = core.registered_nodes[name]

	if not def or def.walkable == false then
		return false
	end

	if def.drawtype == "airlike" or def.drawtype == "liquid"
		or def.drawtype == "flowingliquid"
	then
		return false
	end

	local groups = def.groups or {}

	return not groups.water and not groups.lava
end

--- Scans downwards for a solid ground node with enough air above it.
--- @param x integer
--- @param z integer
--- @param y_start integer
--- @param y_min integer
--- @param clearance integer
--- @return Vector?
local function find_ground(x, z, y_start, y_min, clearance)
	for y = y_start, y_min, -1 do
		local base = { x = x, y = y, z = z }

		if is_solid_ground(base) then
			for i = 1, clearance do
				if not is_air({ x = x, y = y + i, z = z }) then
					return nil
				end
			end

			return base
		end
	end

	return nil
end

--- The 3x3x3 cube around the flag where nothing may be placed.
--- @param pos Vector
--- @param flag_pos Vector
--- @return boolean
local function is_in_flag_dead_zone(pos, flag_pos)
	return math.abs(pos.x - flag_pos.x) <= FLAG_DEAD_ZONE_RADIUS
		and math.abs(pos.y - flag_pos.y) <= FLAG_DEAD_ZONE_RADIUS
		and math.abs(pos.z - flag_pos.z) <= FLAG_DEAD_ZONE_RADIUS
end

--- Presents may not be placed in the dead zone or closer than
--- GIFT_MIN_FLAG_DISTANCE nodes to the flag.
--- @param pos Vector
--- @param flag_pos Vector
--- @return boolean
local function is_gift_too_close_to_flag(pos, flag_pos)
	if is_in_flag_dead_zone(pos, flag_pos) then
		return true
	end

	local dx = pos.x - flag_pos.x
	local dz = pos.z - flag_pos.z

	return dx * dx + dz * dz < GIFT_MIN_FLAG_DISTANCE * GIFT_MIN_FLAG_DISTANCE
end

--- @param team string
--- @return Vector?
local function get_flag_pos(team)
	local map = ctf_map.current_map
	local team_def = map and map.teams and map.teams[team]

	return team_def and team_def.flag_pos or nil
end

--- Finds a free spot for the team's Christmas tree close to the flag.
--- @param flag_pos Vector
--- @return Vector?
local function search_tree_spot(flag_pos, clearance)
	-- Try the closest possible distance first so the tree always ends up as
	-- near to the base as the terrain allows.
	for _, dist_sq in ipairs(TREE_DISTANCES) do
		local offsets = table.copy(TREE_OFFSETS_BY_DISTANCE[dist_sq])
		table.shuffle(offsets)

		for _, offset in ipairs(offsets) do
			local x = flag_pos.x + offset.dx
			local z = flag_pos.z + offset.dz

			local map = ctf_map.current_map
			if map and map.pos1 and map.pos2
				and ctf_core.pos_inside({ x = x, y = flag_pos.y, z = z }, map.pos1, map.pos2)
			then
				local ground = find_ground(
					x,
					z,
					flag_pos.y + 4,
					flag_pos.y - 10,
					clearance
				)

				if ground then
					local tree_pos = { x = x, y = ground.y + 1, z = z }

					if not is_in_flag_dead_zone(tree_pos, flag_pos) then
						return tree_pos
					end
				end
			end
		end
	end

	return nil
end

function xmas_event.find_tree_spot(flag_pos)
	return search_tree_spot(flag_pos, TREE_CLEARANCE)
		or search_tree_spot(flag_pos, 2)
end

--- Places the team's Christmas tree.
--- @param team string
--- @return Vector?
function xmas_event.place_tree(team)
	local map = ctf_map.current_map
	local team_def = map and map.teams and map.teams[team]

	if not team_def or not team_def.flag_pos then
		return nil
	end

	local tree_pos = xmas_event.find_tree_spot(team_def.flag_pos)

	if not tree_pos then
		core.log("warning", "[xmas_event] No free spot for the " .. team .. " tree.")
		return nil
	end

	core.set_node(tree_pos, {
		name = "xmas_event:tree",
		param2 = math.random(0, 3),
	})
	core.get_meta(tree_pos):set_string("team", team)

	return tree_pos
end

--- Tries to put a gift near the tree at the given offset.
--- @param tree_pos Vector
--- @param offset table
--- @param team string
--- @param node_name string
--- @return Vector?
local function place_gift(tree_pos, offset, team, node_name)
	local x = tree_pos.x + offset.dx
	local z = tree_pos.z + offset.dz
	local ground = find_ground(x, z, tree_pos.y + 2, tree_pos.y - 5, 1)

	if not ground then
		return nil
	end

	local pos = { x = x, y = ground.y + 1, z = z }
	local flag_pos = get_flag_pos(team)

	if not is_air(pos)
		or (flag_pos and is_gift_too_close_to_flag(pos, flag_pos))
	then
		return nil
	end

	core.set_node(pos, { name = node_name })
	core.get_meta(pos):set_string("team", team)

	return pos
end

--- Number of presents to spawn per tree for the given player count. Maps the
--- [0, 30] player range linearly onto [5, 28] presents.
--- @param players integer
--- @return integer
local function gift_count_for_players(players)
	players = math.max(
		GIFT_COUNT_PLAYERS_MIN,
		math.min(GIFT_COUNT_PLAYERS_MAX, players)
	)

	local ratio = (players - GIFT_COUNT_PLAYERS_MIN)
		/ (GIFT_COUNT_PLAYERS_MAX - GIFT_COUNT_PLAYERS_MIN)

	return math.floor(
		GIFT_COUNT_MIN + (GIFT_COUNT_MAX - GIFT_COUNT_MIN) * ratio + 0.5
	)
end

--- Spawns a player-scaled number of random coloured presents around the tree.
--- @param tree_pos Vector
--- @param team string
--- @return integer count
function xmas_event.spawn_gifts(tree_pos, team)
	local count = gift_count_for_players(#core.get_connected_players())
	local palette = table.copy(xmas_event.COLORS)
	table.shuffle(palette)
	local placed = {}
	local positions = {}

	local function try_offsets(offsets)
		local shuffled = table.copy(offsets)
		table.shuffle(shuffled)

		for _, offset in ipairs(shuffled) do
			if #placed >= count then
				return
			end

			-- Cycle through the shuffled palette so a group of presents is
			-- always visibly multicoloured instead of relying on pure chance.
			local color = palette[#placed % #palette + 1]
			local pos = place_gift(tree_pos, offset, team, xmas_event.gift_node(color))

			if pos then
				placed[#placed + 1] = true
				positions[#positions + 1] = pos
			end
		end
	end

	try_offsets(GIFT_OFFSETS)

	if #placed < count then
		try_offsets(GIFT_FALLBACK_OFFSETS)
	end

	return #placed, positions
end

--- Places a trophy present of the "stolen" variety near the tree.
--- @param tree_pos Vector
--- @param team string
--- @param delivered_by string
--- @return Vector?
function xmas_event.place_delivered_gift(tree_pos, team, delivered_by)
	for _, offsets in ipairs(DELIVERY_OFFSET_GROUPS) do
		local shuffled = table.copy(offsets)
		table.shuffle(shuffled)

		for _, offset in ipairs(shuffled) do
			local pos = place_gift(tree_pos, offset, team, "xmas_event:gift_stolen")

			if pos then
				core.get_meta(pos):set_string("delivered_by", delivered_by or "")
				return pos
			end
		end
	end

	return nil
end
