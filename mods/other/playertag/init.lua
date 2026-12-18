local TYPE_BUILTIN = 0
local TYPE_ENTITY = 1
local TYPE_NONE = 2

local DEFAULT_NAMETAG_COLOR = "#EEFFFFDD"
local DEFAULT_NAMETAG_BGCOLOR = "#0000002D"

--- @alias NametagType 0 | 1 | 2
--- @alias NametagSettings { prefix: string?, type: NametagType?, color: (string | table)?,
--- symbol_entity_observers: table?, nametag_entity_observers: table?, entity: table?,
--- symbol_entity: table?, nametag_entity: table?, timer: table? }

--- @type { [PlayerName]: NametagSettings }
local players = {}
local ATTACH_POSITION = core.rgba and { x = 0, y = 20, z = 0 } or { x = 0, y = 10, z = 0 }

playertag = {
	TYPE_BUILTIN = TYPE_BUILTIN,
	TYPE_ENTITY = TYPE_ENTITY,
	TYPE_NONE = TYPE_NONE,
	no_entity_attach = {},
}

local codepoint = utf8_simple.codepoint
local function add_entity_tag(player, old_observers, readded)
	local player_name = player:get_player_name()
	if playertag.no_entity_attach[player_name] then
		return
	end

	-- Hide fixed nametag
	player:set_nametag_attributes({
		color = { a = 0, r = 0, g = 0, b = 0 },
	})

	local ent = core.add_entity(player:get_pos(), "playertag:tag")
	if not ent then
		return
	end
	local ent2
	local ent3

	local prefix = players[player_name].prefix or ""
	if ent.set_observers then
		ent2 = core.add_entity(player:get_pos(), "playertag:tag")
		if ent2 then
			ent2:set_observers(old_observers.nametag_entity or {})
			ent2:set_properties({
				nametag = prefix .. player_name,
				nametag_color = DEFAULT_NAMETAG_BGCOLOR,
				nametag_bgcolor = DEFAULT_NAMETAG_BGCOLOR,
			})
		end

		ent3 = core.add_entity(player:get_pos(), "playertag:tag")
		if ent3 then
			ent3:set_observers(old_observers.symbol_entity or {})
			ent3:set_properties({
				collisionbox = { 0, 0, 0, 0, 0, 0 },
				nametag = "V",
				nametag_color = "#EEFFFFDD",
				nametag_bgcolor = "#0000002D",
			})
		end
	end

	-- Build name from font texture
	local texture = "npcf_tag_bg.png"
	local x = math.floor(134 - ((utf8_simple.len(player_name) * 11) / 2))
	local i = 0
	for idx, char, bidx in utf8_simple.chars(player_name) do
		local n = "_"
		if #char > 1 then
			local code = codepoint(char)
			n = "U-" .. string.format("%04X", code)
		elseif
			char:byte() > 96 and char:byte() < 123
			or char:byte() > 47 and char:byte() < 58
			or char == "-"
		then
			n = char
		elseif char:byte() > 64 and char:byte() < 91 then
			n = "U" .. char
		end
		texture = texture
			.. "^[combine:84x14:"
			.. (x + i + 1)
			.. ",1=(W_"
			.. n
			.. ".png\\^[multiply\\:#000):"
			.. (x + i)
			.. ",0=W_"
			.. n
			.. ".png"
		i = i + 11
	end
	ent:set_properties({ textures = { texture } })

	-- Attach to player
	ent:set_attach(player, "", ATTACH_POSITION, { x = 0, y = 0, z = 0 })

	if ent2 and ent3 then
		ent2:set_attach(player, "", ATTACH_POSITION, { x = 0, y = 0, z = 0 })
		ent3:set_attach(player, "", ATTACH_POSITION, { x = 0, y = 0, z = 0 })
	end

	-- Store
	players[player_name].entity = ent:get_luaentity()
	players[player_name].nametag_entity = ent2 and ent2:get_luaentity()
	players[player_name].symbol_entity = ent3 and ent3:get_luaentity()

	if readded then
		return
	end
	players[player_name].timer = core.after(5, function()
		if core.get_player_by_name(player_name) ~= nil then -- check if the player is still online
			if
				not ent:get_luaentity()
				or (
					ent.set_observers
					and not (
						(ent2 and ent2:get_luaentity()) or (ent3 and ent3:get_luaentity())
					)
				)
			then
				core.log("warning", "playertag: respawning entity for " .. player_name)
				add_entity_tag(player, old_observers, true)
			end
		end
	end)
end

function playertag.remove_entity_tag(player)
	local tag = players[player:get_player_name()]
	if not tag then return end

	for _, field in ipairs({"entity", "nametag_entity", "symbol_entity"}) do
		if tag[field] then
			tag[field].object:remove()
			tag[field] = nil
		end
	end

	if tag.timer then
		tag.timer:cancel()
		tag.timer = nil
	end
end

--- @param player PlayerRef
--- @param settings NametagSettings
local function update(player, settings)
	local pname = player:get_player_name()
	local old_observers = {}

	if player.get_observers and players[pname] then
		local nametag_entity = players[pname].nametag_entity
		if nametag_entity and nametag_entity.object:get_pos() then
			old_observers.nametag_entity = nametag_entity.object:get_observers()
		end

		local symbol_entity = players[pname].symbol_entity
		if symbol_entity and symbol_entity.object:get_pos() then
			old_observers.symbol_entity = symbol_entity.object:get_observers()
		end
	end

	if settings.nametag_entity_observers then
		old_observers.nametag_entity = table.copy(settings.nametag_entity_observers)
		settings.nametag_entity_observers = nil
	end

	if settings.symbol_entity_observers then
		old_observers.symbol_entity = table.copy(settings.symbol_entity_observers)
		settings.symbol_entity_observers = nil
	end

	playertag.remove_entity_tag(player)
	players[pname] = settings

	if settings.type == TYPE_BUILTIN then
		player:set_nametag_attributes({
			color = settings.color or { a = 255, r = 255, g = 255, b = 255 },
			bgcolor = { a = 0, r = 0, g = 0, b = 0 },
		})
		if settings.prefix then
			player:set_nametag_attributes({
				text = settings.prefix .. player:get_player_name(),
			})
		end
	elseif settings.type == TYPE_ENTITY then
		add_entity_tag(player, old_observers)
	elseif settings.type == TYPE_NONE then
		player:set_nametag_attributes({
			color = { a = 0, r = 0, g = 0, b = 0 },
			bgcolor = { a = 0, r = 0, g = 0, b = 0 },
		})
	end
end

--- @param player PlayerRef
--- @param type NametagType
--- @param color (table | string)?
--- @param settings NametagSettings?
--- @return NametagSettings?
function playertag.set(player, type, color, settings)
	local oldset = players[player:get_player_name()]
	if not oldset then
		return
	end

	-- update it anyway
	settings = settings or {}
	settings.type = type
	settings.color = color

	update(player, settings)

	return players[player:get_player_name()]
end

--- @param player PlayerRef
--- @return NametagSettings
function playertag.get(player)
	return players[player:get_player_name()]
end

--- @param player PlayerRef
--- @param prefix string?
function playertag.set_nametag_prefix(player, prefix)
	local pname = player:get_player_name()
	prefix = prefix or ""
	players[pname].prefix = prefix
	--- @type NametagType
	local nametag_type = players[pname].type
	if nametag_type == TYPE_BUILTIN then
		player:set_properties({
			nametag = prefix .. pname,
		})
	else
		--- @type ObjectRef?
		local obj = players[pname].nametag_entity and players[pname].nametag_entity.object
		if obj then
			obj:set_properties({
				nametag = prefix .. pname,
			})
		end
	end
end

--- Effective only for entity nametag(not symbol!)
--- @param player PlayerRef
--- @param color (string | table)?
function playertag.set_nametag_color(player, color)
	color = color or DEFAULT_NAMETAG_COLOR
	local pname = player:get_player_name()
	if players[pname].type == TYPE_ENTITY then
		players[pname].color = color
		--- @type ObjectRef?
		local obj = players[pname].nametag_entity and players[pname].nametag_entity.object
		if obj then
			obj:set_properties({
				nametag_color = color,
			})
		end
	else
		core.log(
			"warning",
			string.format(
				"Setting nametag color for player %s while their nametag is not entity",
				pname
			)
		)
	end
end
--- Effective only for entity nametag(not symbol!)
--- @param player PlayerRef
--- @param color (string | table)?
function playertag.set_nametag_bgcolor(player, color)
	color = color or DEFAULT_NAMETAG_BGCOLOR
	local pname = player:get_player_name()
	if players[pname].type == TYPE_ENTITY then
		--- @type ObjectRef?
		local obj = players[pname].nametag_entity and players[pname].nametag_entity.object
		if obj then
			obj:set_properties({
				nametag_bgcolor = color,
			})
		end
	else
		core.log(
			"warning",
			string.format(
				"Setting nametag bgcolor for player %s while their nametag is not entity",
				pname
			)
		)
	end
end
--- @return {[PlayerName]: NametagSettings}
function playertag.get_all()
	return players
end

core.register_entity("playertag:tag", {
	initial_properties = {
		visual = "sprite",
		visual_size = { x = 2.16, y = 0.18, z = 2.16 }, --{x=1.44, y=0.12, z=1.44},
		textures = { "blank.png" },
		collisionbox = { 0, -0.2, 0, 0, -0.2, 0 },
		physical = false,
		makes_footstep_sound = false,
		backface_culling = false,
		static_save = false,
		pointable = false,
	},
	on_punch = function(
		self,
		puncher,
		time_from_last_punch,
		tool_capabilities,
		dir,
		damage
	)
		if puncher and core.is_player(puncher) then
			---@cast puncher PlayerRef
			puncher:set_hp(puncher:get_hp() - damage, { type = "punch", from = "mod" }) --cause damage to yourself.
			core.log(
				"warning",
				puncher:get_player_name()
					.. ' is trying to damage non-pointable entity "playertag:tag".'
			)
		end
		return true
	end,
})

core.register_on_joinplayer(function(player)
	local name = player:get_player_name()
	if playertag.no_entity_attach[name] then
		return
	end
	players[name] =
		{ type = TYPE_BUILTIN, color = { a = 255, r = 255, g = 255, b = 255 } }
end)

core.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	playertag.remove_entity_tag(player)
	players[name] = nil
	-- Do not let a vanished-state flag survive the player's session.
	playertag.no_entity_attach[name] = nil
end)
