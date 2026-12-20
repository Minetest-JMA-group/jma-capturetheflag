local modpath = core.get_modpath("winterize")
local texture_prefix = "winterize_xmas_"
local texture_cache = {}

local function replace_texture(texture)
	if type(texture) ~= "string" then
		return texture
	end

	return texture:gsub("[%w_%-]+%.[pj][pn]g", function(filename)
		if texture_cache[filename] == nil then
			local file = io.open(modpath .. "/textures/" .. texture_prefix .. filename, "rb")
			texture_cache[filename] = file ~= nil
			if file then
				file:close()
			end
		end

		if texture_cache[filename] then
			return texture_prefix .. filename
		end

		return filename
	end)
end

local function replace_tile_textures(tiles)
	local changed = false

	for index, tile in ipairs(tiles or {}) do
		if type(tile) == "string" then
			local replacement = replace_texture(tile)
			if replacement ~= tile then
				tiles[index] = replacement
				changed = true
			end
		elseif type(tile) == "table" then
			for _, key in ipairs({"name", "image"}) do
				if tile[key] then
					local replacement = replace_texture(tile[key])
					if replacement ~= tile[key] then
						tile[key] = replacement
						changed = true
					end
				end
			end
		end
	end

	return changed
end

core.register_on_mods_loaded(function()
	for name, def in pairs(core.registered_items) do
		local update = {}
		local changed = false

		for _, field in ipairs({"tiles", "special_tiles"}) do
			if replace_tile_textures(def[field]) then
				update[field] = def[field]
				changed = true
			end
		end

		for _, field in ipairs({"inventory_image", "wield_image"}) do
			if def[field] then
				local replacement = replace_texture(def[field])
				if replacement ~= def[field] then
					update[field] = replacement
					changed = true
				end
			end
		end

		if changed then
			core.override_item(name, update)
		end
	end

	texture_cache = nil
end)

core.register_on_joinplayer(function(player)
	player:hud_set_hotbar_image(texture_prefix .. "gui_hotbar.png")
	player:hud_set_hotbar_selected_image(texture_prefix .. "gui_hotbar_selected.png")
end)
