server_cosmetics = {
	no_entity_attach = {},
	cosmetics = {
		default_cosmetics = {
			hair = {
				brown  = "#472E16",
				black  = "#222"   ,
				grey   = "#AAA"   ,
				blonde = "#E6CC7C",
			},
			eyes = {
				blue  = "#2859C5",
				green = "#477C47",
				brown = "#2D1400",
			},
			skin = {
				_prefix = "Modify ",
				tan      = "#cca586",
				dark_tan = "#6d4832",
				brown    = "#412d1b",
			}
		},
		headwear = {
			sunglasses = {
				_prefix = "Wear ",
				_description = "Sunglasses",
				_texture = "server_cosmetics_sunglasses.png",
				blue = {
					append = true,
					color = "#0056ff^server_cosmetics_sunglasses_shine.png",
				},
				red = {
					append = true,
					color = "#ff2222^server_cosmetics_sunglasses_shine.png",
				},
				green = {
					append = true,
					color = "#22ff22^server_cosmetics_sunglasses_shine.png",
				},
				black = {
					append = true,
					color = "#000000^server_cosmetics_sunglasses_shine.png",
				},
				tournament = {
					append = true,
					color = "#000000^(server_cosmetics_sunglasses_shine.png^[multiply:#ffe346)",
				},
				blue_classic = {
					append = false,
					color = "#000000ff^server_cosmetics_new_year_sunglasses.png",
				},
			},
		},
		entity_cosmetics = {
			santa_hat = {
				_prefix = "Wear ",
				_description = "Christmas Hat",
				_model = "server_cosmetics_hat.b3d",
				_preview_rot = {350, 345},
				_preview_rot_offset = {y = 180},
				_preview_shift = {x = 0, y = -1.6},
				_preview_scale = 0.65,
				_anims = {
					idle = {x = 1, y = 1},
					bumpy = {x = 1, y = 14},
					falling = {x = 15, y = 23},
				},
                _date_start = 2021,
				_combine = "christmas",
				["2021"] = {"server_cosmetics_santa_hat.png"},
				["2022"] = {"server_cosmetics_santa_hat.png^(server_cosmetics_santa_hat_overlay.png^[multiply:green)"},
				["2023"] = {"server_cosmetics_santa_hat.png^(server_cosmetics_santa_hat_overlay.png^[multiply:purple)"},
				["2024"] = {"server_cosmetics_santa_hat.png^(server_cosmetics_santa_hat_overlay.png^[multiply:blue)"},
				["2025"] = {"server_cosmetics_santa_hat.png^(server_cosmetics_santa_hat_overlay.png^[multiply:blue)"},
				["2026"] = { "server_cosmetics_santa_hat_2026.png" },
			},

			reindeer_antlers = {
				_prefix = "Wear ",
				_description = "Reindeer Antlers",
				_model = "server_cosmetics_reindeer_antlers.obj",
				_static = true,
				_combine = "christmas",
				_preview_rot = {350, 345},
				_preview_rot_offset = {y = 180},
				_preview_shift = {x = 0, y = -1.6},
				_preview_scale = 0.72,
				_anims = {
					idle = {x = 1, y = 1},
				},
				["normal"] = {"server_cosmetics_reindeer_antlers.png"},
			},

			map_creator_helmet = {
				_prefix = "Wear ",
				_description = "Map creator helmet",
				_model = "server_cosmetics_hat.b3d",
				_preview_rot = {350, 345},
				_preview_rot_offset = {y = 180},
				_preview_shift = {x = 0, y = -1.5},
				_preview_scale = 0.69,
				_anims = {
					idle = {x = 24, y = 24},
					bumpy = {x = 40, y = 40},
					falling = {x = 24, y = 40},

				},
				["normal"] = {"server_cosmetics_map_creator_helmet.png"},
			},

			hallows_hat = {
				_prefix = "Wear ",
				_description = "Hallows Hat",
				_model = "server_cosmetics_hat.b3d",
				_preview_rot = {350, 345},
				_preview_rot_offset = {y = 180},
				_preview_shift = {x = 0, y = -1.5},
				_preview_scale = 0.69,
				_anims = {
					idle = {x = 24, y = 27},
					bumpy = {x = 24, y = 32},
					falling = {x = 33, y = 41},
				},
				_date_start = 2022,
				_combine = "halloween",
				["2022"] = {"server_cosmetics_hallows_hat.png^(server_cosmetics_hallows_hat_overlay.png^[multiply:#333)"},
				["2023"] = {"server_cosmetics_hallows_hat.png^(server_cosmetics_hallows_hat_overlay.png^[multiply:purple)"},
				["2024"] = {"server_cosmetics_hallows_hat.png^(server_cosmetics_hallows_hat_overlay.png^[multiply:red)"},
				["2025"] = {"server_cosmetics_hallows_hat.png^(server_cosmetics_hallows_hat_overlay.png^[multiply:#00d2ff)"},
				["2026"] = {
					_model = "server_cosmetics_hallows_hat2026.obj",
					_static = true,
					"server_cosmetics_hallows_hat2026.png",
					"blank.png",
				},
			},
			crown = {
				_prefix = "Wear ",
				_description = "Crown",
				_model = "server_cosmetics_hat.b3d",
				_preview_rot = {350, 15},
				_preview_rot_offset = {y = 180},
				_preview_shift = {x = 0, y = -1.6},
				_preview_scale = 0.61,
				_anims = {
					idle = {x = 1, y = 1},
				},
				["normal"] = {"server_cosmetics_crown.png"},
			},
			party_hat = {
				_prefix = "Wear ",
				_description = "Party Hat",
				_model = "server_cosmetics_hat.b3d",
				_preview_rot = {350, 345},
				_preview_rot_offset = {y = 180},
				_preview_shift = {x = 0, y = -1.5},
				_preview_scale = 0.69,
				_anims = {
					idle = {x = 1, y = 1},
				},
				["anniversary"] = {"blank.png", "server_cosmetics_party_hat.png"},
			},
			straw_hat = {
				_prefix = "Wear ",
				_description = "Straw Hat",
				_model = "server_cosmetics_straw_hat.obj",
				_static = true,
				-- _preview_rot = {350, 315},
				_preview_rot_offset = {y = 180},
				_preview_shift = {x = -0.35, y = -1.05},
				_preview_scale = 0.88,
				_anims = {
					idle = {x = 1, y = 1},
				},
				["normal"] = {"server_cosmetics_straw_hat.png"},
			},
			penguin_hat = {
				_prefix = "Wear ",
				_description = "Penguin Hat",
				_model = "server_cosmetics_hat.b3d",
				_preview_rot = { 350, 15 },
				_preview_rot_offset = { y = 180 },
				_preview_shift = { x = 0, y = -1.6 },
				_preview_scale = 0.61,
				_anims = {
					idle = { x = 1, y = 1 },
				},
				["normal"] = { "server_cosmetics_penguin_hat.png" },
			},
		}
	}
}

local function copy_texture_list(src)
	local out = {}
	for i = 1, #src do
		out[i] = src[i]
	end
	for k, v in pairs(src) do
		if type(k) == "string" and k:sub(1, 1) == "_" then
			out[k] = v
		end
	end

	return out
end

--- Returns the model + static flag effective for a worn entity cosmetic.
function server_cosmetics.get_variant_visual(cdef, worn)
	local model = cdef._model
	local static = cdef._static
	if type(worn) == "table" then
		if worn._model then model = worn._model end
		if worn._static ~= nil then static = worn._static end
	end
	return model, static
end

--- Returns true if the given name refers to a head-area cosmetic (entity model or headwear overlay).
local function is_head_cosmetic(name)
	return server_cosmetics.cosmetics.entity_cosmetics[name] ~= nil or
		server_cosmetics.cosmetics.headwear[name] ~= nil
end

--- Returns the list of combine groups for a worn cosmetic entry.
-- The flag `_combine` holds either a single group name or a list/set of group
-- names. Cosmetics sharing AT LEAST ONE group name may be worn together. The
-- flag is looked up on the worn variant first (so it can be set per variant),
-- falling back to the cosmetic's registration table entry.
local function get_combine_groups(name, entry)
	local value
	if type(entry) == "table" and entry._combine ~= nil then
		value = entry._combine
	else
		local cdef = server_cosmetics.cosmetics.entity_cosmetics[name] or
			server_cosmetics.cosmetics.headwear[name]
		value = cdef and cdef._combine
	end

	local groups, seen = {}, {}

	local function add(group)
		if group == nil or group == false then return end
		group = tostring(group)
		if not seen[group] then
			seen[group] = true
			groups[#groups + 1] = group
		end
	end

	if type(value) == "table" then
		for key, flag in pairs(value) do
			if type(key) == "number" then
				-- Array form: { "christmas", "winter" }
				add(flag)
			elseif flag == true then
				-- Set form: { christmas = true, winter = true }
				add(key)
			end
		end
	else
		-- Single group name: "christmas"
		add(value)
	end

	return groups
end

--- Two cosmetics may be worn together only if they share at least one `_combine` group.
function server_cosmetics.can_combine(name_a, entry_a, name_b, entry_b)
	local groups_a = get_combine_groups(name_a, entry_a)
	local groups_b = get_combine_groups(name_b, entry_b)

	if #groups_a == 0 or #groups_b == 0 then
		return false
	end

	for _, group_a in ipairs(groups_a) do
		for _, group_b in ipairs(groups_b) do
			if group_a == group_b then
				return true
			end
		end
	end

	return false
end

--- Collects all combine groups declared for a registered cosmetic (definition + variants).
local function get_cosmetic_combine_groups(name)
	local cdef = server_cosmetics.cosmetics.entity_cosmetics[name] or
		server_cosmetics.cosmetics.headwear[name]
	if not cdef then
		return {}
	end

	local groups, seen = {}, {}

	local function merge(entry)
		for _, group in ipairs(get_combine_groups(name, entry)) do
			if not seen[group] then
				seen[group] = true
				groups[#groups + 1] = group
			end
		end
	end

	merge(cdef)
	for key, variant in pairs(cdef) do
		if key:sub(1, 1) ~= "_" and type(variant) == "table" then
			merge(variant)
		end
	end

	return groups
end

--- Returns a sorted list of cosmetic names that can be combined with `name`.
function server_cosmetics.get_combinable_items(name)
	local my_groups = get_cosmetic_combine_groups(name)
	if #my_groups == 0 then
		return {}
	end

	local mine = {}
	for _, group in ipairs(my_groups) do
		mine[group] = true
	end

	local result = {}
	for _, category in ipairs({"entity_cosmetics", "headwear"}) do
		for other in pairs(server_cosmetics.cosmetics[category]) do
			if other ~= name and other:sub(1, 1) ~= "_" then
				for _, group in ipairs(get_cosmetic_combine_groups(other)) do
					if mine[group] then
						result[#result + 1] = other
						break
					end
				end
			end
		end
	end

	table.sort(result)

	return result
end

--- Returns the list of worn entity cosmetics that should be rendered together.
-- Cosmetics sharing at least one `_combine` group form a connected component and
-- are rendered together. Items without any group are exclusive, and only one
-- component is rendered when several incompatible ones are present (legacy data).
function server_cosmetics.get_worn_entity_hats(current)
	local worn = {}
	local exclusive

	for key, entry in pairs(current) do
		if server_cosmetics.cosmetics.entity_cosmetics[key] then
			if #get_combine_groups(key, entry) == 0 then
				exclusive = exclusive or key
			else
				worn[#worn + 1] = key
			end
		end
	end

	if exclusive then
		return {exclusive}
	end

	-- Union-find: join items that share at least one combine group.
	local parent = {}
	for _, name in ipairs(worn) do
		parent[name] = name
	end

	local function find(name)
		while parent[name] ~= name do
			parent[name] = parent[parent[name]]
			name = parent[name]
		end
		return name
	end

	for i = 1, #worn do
		for j = i + 1, #worn do
			if server_cosmetics.can_combine(worn[i], current[worn[i]], worn[j], current[worn[j]]) then
				local root_i = find(worn[i])
				local root_j = find(worn[j])
				if root_i ~= root_j then
					parent[root_j] = root_i
				end
			end
		end
	end

	local components = {}
	for _, name in ipairs(worn) do
		local root = find(name)
		components[root] = components[root] or {}
		table.insert(components[root], name)
	end

	-- Prefer the largest component; tie-break by the smallest member name.
	local best
	for _, members in pairs(components) do
		table.sort(members)
		if not best or #members > #best or
				(#members == #best and members[1] < best[1]) then
			best = members
		end
	end

	return best or {}
end

do
	local current_year_num = tonumber(os.date("%Y"))
	local current_year_key = tostring(current_year_num)

	for name, data in pairs(server_cosmetics.cosmetics.entity_cosmetics) do
		local date_start = data._date_start
		if date_start and current_year_num >= date_start and not data[current_year_key] then
			local fallback_year = current_year_num - 1

			while fallback_year >= date_start do
				local fallback = data[tostring(fallback_year)]
				if fallback then
					data[current_year_key] = copy_texture_list(fallback)
					core.log("warning",
						string.format(
							"[server_cosmetics] Missing %s variant for %d; reusing %d textures",
							name,
							current_year_num,
							fallback_year
						)
					)
					break
				end
				fallback_year = fallback_year - 1
			end
		end
	end
end

if os.date("%m/%d") == "04/01" then
	server_cosmetics.cosmetics.default_cosmetics.skin.smurf = "#0085e8"
end

core.after(0, function()
	for category, contents in pairs(server_cosmetics.cosmetics) do
		for ctype, cosmetics in pairs(contents) do
			for name, info in pairs(cosmetics) do
				if name:sub(1, 1) ~= "_" then
					if type(info) == "table" then
						if info[1] then
							server_cosmetics.cosmetics[category][ctype][name].color = {
								[1] = info[1],
								[2] = info[2] or "blank.png",
							}
						end

						server_cosmetics.cosmetics[category][ctype][name]._key = name
					elseif type(info) == "string" then
						server_cosmetics.cosmetics[category][ctype][name] = {
							_key = name,
							color = info,
						}
					end
				end
			end
		end
	end
end)

local function include(file)
	dofile(core.get_modpath(core.get_current_modname()).."/"..file)
end

include("hat.lua")
include("commands.lua")

-- pname -> { ObjectRef, ... } (one entity per worn entity cosmetic)
local hatted = {}
function server_cosmetics.update_entity_cosmetics(player, current)
	player = PlayerObj(player)
	if not player then return end

	local pname = player:get_player_name()
	if server_cosmetics.no_entity_attach[pname] then return end

	server_cosmetics.remove_entity_cosmetics(player)

	local entities = {}
	for _, hatname in ipairs(server_cosmetics.get_worn_entity_hats(current)) do
		local cdef = server_cosmetics.cosmetics.entity_cosmetics[hatname]
		local worn = current[hatname]
		local model, is_static = server_cosmetics.get_variant_visual(cdef, worn)

		local hat = core.add_entity(player:get_pos(), "server_cosmetics:hat")
		hat:set_attach(player, "Head", vector.new(0, 2, 0))
		hat:set_properties({textures = worn.color, mesh = model})

		local lent = hat:get_luaentity()
		if lent then
			if is_static then
				lent.animr = nil
			else
				lent.animr = cdef._anims
			end
		end

		entities[#entities + 1] = hat
	end

	if #entities > 0 then
		hatted[pname] = entities
	else
		hatted[pname] = nil
	end
end

function server_cosmetics.remove_entity_cosmetics(player)
	player = PlayerObj(player)
	if not player then return end

	local pname = player:get_player_name()
	local list = hatted[pname]
	if not list then return end

	if type(list) ~= "table" then -- tolerate the old single-entity format
		list = {list}
	end

	for _, ent in ipairs(list) do
		if ent and ent:get_pos() then
			ent:remove()
		end
	end

	hatted[pname] = nil
end

--- Removes already-worn head cosmetics that are incompatible with newly worn ones.
-- Two head cosmetics may co-exist only if BOTH share the same `_combine` group.
function server_cosmetics.resolve_cosmetic_conflicts(player, extra_clothing)
	local current = ctf_cosmetics.get_extra_clothing(player)

	local additions = {}
	for key in pairs(extra_clothing) do
		if key:sub(1, 1) ~= "_" and is_head_cosmetic(key) then
			additions[#additions + 1] = key
		end
	end

	if #additions == 0 then return end

	local remove = extra_clothing._remove
	if type(remove) ~= "table" then
		remove = {}
		extra_clothing._remove = remove
	end

	local marked = {}
	for _, key in ipairs(remove) do
		marked[key] = true
	end

	for _, new_key in ipairs(additions) do
		local new_entry = extra_clothing[new_key]

		for worn_key, worn_entry in pairs(current) do
			if worn_key:sub(1, 1) ~= "_" and worn_key ~= new_key and
					is_head_cosmetic(worn_key) and
					not server_cosmetics.can_combine(new_key, new_entry, worn_key, worn_entry) then
				if not marked[worn_key] then
					remove[#remove + 1] = worn_key
					marked[worn_key] = true
				end
			end
		end
	end
end

local old_set_extra_clothing = ctf_cosmetics.set_extra_clothing
function ctf_cosmetics.set_extra_clothing(player, extra_clothing, ...)
	if type(extra_clothing) == "table" then
		server_cosmetics.resolve_cosmetic_conflicts(player, extra_clothing)
	end

	local ret = old_set_extra_clothing(player, extra_clothing, ...)

	server_cosmetics.remove_entity_cosmetics(player)

	server_cosmetics.update_entity_cosmetics(player, ctf_cosmetics.get_extra_clothing(player))

	return ret
end

local old_get_clothing_texture = ctf_cosmetics.get_clothing_texture
function ctf_cosmetics.get_clothing_texture(player, texture, ...)
	if texture == "skin" then
		return "server_cosmetics_skin.png"
	end

	for cosmetic in pairs(server_cosmetics.cosmetics.entity_cosmetics) do
		if texture == cosmetic then
			return false
		end
	end

	for cosmetic in pairs(server_cosmetics.cosmetics.headwear) do
		if texture == cosmetic then
			return server_cosmetics.cosmetics.headwear[cosmetic]._texture
		end
	end

	return old_get_clothing_texture(player, texture, ...)
end

core.register_on_joinplayer(function(player)
	local current = ctf_cosmetics.get_extra_clothing(player)

	if current._unset then
		ctf_cosmetics.set_extra_clothing(player, {
			hair = server_cosmetics.cosmetics.default_cosmetics.hair["brown"],
			eyes = server_cosmetics.cosmetics.default_cosmetics.eyes["blue"],
		})

		player_api.set_texture(player, 1, ctf_cosmetics.get_skin(player))
	end

	if server_cosmetics.no_entity_attach[player:get_player_name()] then
		return
	end
	core.after(1, server_cosmetics.update_entity_cosmetics, player:get_player_name(), current)
end)

core.register_on_leaveplayer(function(player)
	local pname = player:get_player_name()
	if hatted[pname] then
		hatted[pname]:remove()
		hatted[pname] = nil
	end
	server_cosmetics.no_entity_attach[pname] = nil
	server_cosmetics.remove_entity_cosmetics(player)
end)

ctf_api.register_on_new_match(function()
	core.after(5, function()
		for _, player in ipairs(core.get_connected_players()) do
			local pname = player:get_player_name()
			if not server_cosmetics.no_entity_attach[pname] then
				local worn = server_cosmetics.get_worn_entity_hats(
					ctf_cosmetics.get_extra_clothing(player))
				local entities = hatted[pname]

				local needs_refresh = #worn > 0 and
					(not entities or #entities ~= #worn)

				if not needs_refresh and entities then
					for _, ent in ipairs(entities) do
						if not ent or not ent:get_pos() then
							needs_refresh = true
							break
						end
					end
				end

				if needs_refresh then
					server_cosmetics.update_entity_cosmetics(player, ctf_cosmetics.get_extra_clothing(player))
					core.log("action", "server_cosmetics: Hat entity for player " .. player:get_player_name() .. " unloaded. Re-adding... (on new match)")
				end
			end
		end
	end)
end)

-- Used for testing with //lua
-- Put through https://mothereff.in/lua-minifier before running
-- local ocu = server_cosmetics.can_use
-- function server_cosmetics.can_use(p, ...)
-- 	if p:get_player_name() == "LandarVargan" then
-- 		return true
-- 	else
-- 		return ocu(p, ...)
-- 	end
-- end

function server_cosmetics.can_use(player, clothing, color)
	if type(color) ~= "string" or color:sub(1, 1) == "_" then return false end

	-- Default (skin/hair/eyes) cosmetics are always available, but only if the
	-- requested colour is actually registered.
	local defaults = server_cosmetics.cosmetics.default_cosmetics[clothing]
	if defaults then
		return defaults[color] ~= nil
	end

	-- Entity/headwear cosmetics must be registered, including the worn variant.
	-- This also prevents stale metadata (e.g. after a cosmetic was renamed or
	-- removed) from being attached to the player.
	local cdef = server_cosmetics.cosmetics.entity_cosmetics[clothing] or
		server_cosmetics.cosmetics.headwear[clothing]
	if not cdef or cdef[color] == nil then
		return false
	end

	local meta = player:get_meta()

	return meta:get_int("server_cosmetics:entity:"..clothing..":"..color) ~= 0 or
		meta:get_int("server_cosmetics:headwear:"..clothing..":"..color) ~= 0
end

-- Legacy cosmetic format conversion
local old_get_extra_clothing = ctf_cosmetics.get_extra_clothing
function ctf_cosmetics.get_extra_clothing(player, ...)
	local pmeta = PlayerObj(player):get_meta()
	local meta = pmeta:get_string("ctf_cosmetics:extra_clothing")

	if meta ~= "" then
		meta = core.deserialize(meta)

		if not meta then
			pmeta:set_string("ctf_cosmetics:extra_clothing", "")

			return old_get_extra_clothing(player, ...)
		end

		for costype, color in pairs(meta) do

			-- Add compat for two entity materials
			if meta[costype] and costype == "santa_hat" or costype == "hallows_hat" then
				if type(color.color) == "string" then
					color.color = {color.color, "blank.png"}
					meta[costype] = color
				elseif type(color.color) == "table" and color.color[1] and color.color[1][1] then
					local temp = color.color

					repeat
						temp = temp[1]
					until not temp[1][1]

					color.color = temp
					meta[costype].color = temp
				end
			end

			if type(color) == "string" then
				local breakout = false

				for category, contents in pairs(server_cosmetics.cosmetics) do
					for ctype, cosmetics in pairs(contents) do
						for name, info in pairs(cosmetics) do
							if name:sub(1, 1) ~= "_" then
								if info.color == color then
									meta[costype] = info
									color = info
									breakout = true
									break
								end
							end
						end
						if breakout then break end
					end
					if breakout then break end
				end

				if not breakout then -- couldn't find the cosmetic, but it's in the wrong format, so remove it
					meta[costype] = nil
				end
			end

			-- Remove cosmetics players can no longer use
			if meta[costype] and not server_cosmetics.can_use(player, costype, color._key) then
				meta[costype] = nil
			end
		end

		pmeta:set_string("ctf_cosmetics:extra_clothing", core.serialize(meta))
	end

	return old_get_extra_clothing(player, ...)
end

include("inv_tab.lua")
include("graves.lua")
include("ranking_reset.lua")
include("birthday.lua")
