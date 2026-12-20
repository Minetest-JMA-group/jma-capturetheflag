local FORMSIZE = {x = 8, y = 4.5}
local SCROLLBAR = {width = 0.3}

-- This Function MIT by Rubenwardy

--- Creates a scrollbaroptions for a scroll_container

--

-- @param visible_l the length of the scroll_container and scrollbar

-- @param total_l length of the scrollable area

-- @param scroll_factor as passed to scroll_container

local function make_scrollbaroptions_for_scroll_container(visible_l, total_l, scroll_factor,arrows)

	assert(total_l >= visible_l)

	arrows = arrows or "default"

	local thumb_size = (visible_l / total_l) * (total_l - visible_l)

	local max = total_l - visible_l

	return ("scrollbaroptions[min=0;max=%f;thumbsize=%f;arrows=%s]"):format(max / scroll_factor, thumb_size / scroll_factor,arrows)

end

sfinv.register_page("server_cosmetics:customize", {
	title = "Customize",
	get = function(self, player, context)
		local pname = player:get_player_name()
		---@type table<string, {_key: string, color: string|string[]}>
		local current = ctf_cosmetics.get_extra_clothing(player)
		local props = player:get_properties()
		local walk_anim = player_api.registered_models[props.mesh].animations.walk
		local cosmetic_forms = ""
		local pos = -0.4
		local pteam = ctf_teams.get(pname)
		local models = {
			{
				mesh = props.mesh,
				texture = {ctf_cosmetics.get_colored_skin(player, pteam and ctf_teams.team[pteam].color), "blank.png"},
				anim_range = walk_anim,
				rotation = {0, 160},
			}
		}
		local overlay_models = {}
		local active_entity_hats = {}

		for _, key in ipairs(server_cosmetics.get_worn_entity_hats(current)) do
			active_entity_hats[key] = true
		end

		for category, contents in pairs(server_cosmetics.cosmetics) do
			for ctype, cosmetics in pairs(contents) do
				local available_cosmetics = {}
				local readable_available_cosmetics = {}
				local convert = {}

				for name, info in pairs(cosmetics) do
					if name:sub(1, 1) ~= "_" and server_cosmetics.can_use(player, ctype, name) then
						table.insert(available_cosmetics, name)
						table.insert(readable_available_cosmetics, HumanReadable(name))
						convert[HumanReadable(name)] = name
					end
				end

				if #available_cosmetics >= 1 then
					local element_name = string.format("%s:%s", category, ctype)
					local tooltip_forms = ""
					if server_cosmetics.cosmetics.entity_cosmetics[ctype] or
							server_cosmetics.cosmetics.headwear[ctype] then
						local combos = server_cosmetics.get_combinable_items(ctype)
						local text
						if #combos > 0 then
							local readable = {}
							for _, other in ipairs(combos) do
								local odef = server_cosmetics.cosmetics.entity_cosmetics[other] or
									server_cosmetics.cosmetics.headwear[other]
								readable[#readable + 1] = (odef and odef._description) or HumanReadable(other)
							end
							text = "Can be combined with: " .. table.concat(readable, ", ")
						else
							text = "No other cosmetics to combine with"
						end
						tooltip_forms = string.format(
							"tooltip[enable_%s;%s]\ntooltip[select_%s;%s]",
							element_name, text, element_name, text
						)
					end

					context["enable_"..element_name] = function(fields, enable)
						if enable == "true" then
							local selected = convert[fields["select_"..element_name]] or available_cosmetics[1]

							local selected_color = cosmetics[selected]
							if not server_cosmetics.can_use(player, ctype, selected) then
								core.log("warning", "Player "..pname.." is trying to exploit the cosmetic formspecs")
								return true
							end
							ctf_cosmetics.set_extra_clothing(player, { [ctype] = selected_color })
						else
							ctf_cosmetics.set_extra_clothing(player, { _remove = {ctype} })
							current[ctype] = nil
						end

						player_api.set_texture(player, 1, ctf_cosmetics.get_skin(player))
					end

					context["select_"..element_name] = function(fields, selected)
						if not current[ctype] then return true end

						selected = convert[selected] or available_cosmetics[1]

						local selected_color = cosmetics[selected]
						if not server_cosmetics.can_use(player, ctype, selected) then
							core.log("warning", "Player "..pname.." is trying to exploit the cosmetic formspecs")
							return true
						end

						if current[ctype]._key == selected_color._key then return true end -- Already changed
						ctf_cosmetics.set_extra_clothing(player, { [ctype] = selected_color })
						player_api.set_texture(player, 1, ctf_cosmetics.get_skin(player))
					end

					if cosmetics._model then
						local selected_entry = current[ctype] or cosmetics[available_cosmetics[1]]

						if selected_entry then
							local selected_texture = selected_entry.color or {"blank.png"}
							local variant_model, variant_static =
								server_cosmetics.get_variant_visual(cosmetics, selected_entry)
							local preview_scale = selected_entry._preview_scale or cosmetics._preview_scale
							local preview_shift = selected_entry._preview_shift or cosmetics._preview_shift
							local preview_rot_offset = selected_entry._preview_rot_offset or cosmetics._preview_rot_offset
							local preview_rot = selected_entry._preview_rot or cosmetics._preview_rot
							local anim_range = variant_static and {x = 0, y = 0}
								or ((cosmetics._anims and cosmetics._anims.idle) or {x = 1, y = 1})

							table.insert(models, {
								mesh = variant_model,
								texture = selected_texture,
								anim_range = anim_range,
								rotation = preview_rot or {0, 0},
							})

							if current[ctype] and active_entity_hats[ctype] then
								table.insert(overlay_models, {
									mesh = variant_model,
									texture = selected_texture,
									anim_range = anim_range,
									preview_scale = preview_scale,
									preview_shift = preview_shift,
									preview_rot_offset = preview_rot_offset,
								})
							end
						end
					end

					local selected = current[ctype] and table.indexof(available_cosmetics, current[ctype]._key)
					if not selected or selected == -1 then
						selected = 1
					end
					cosmetic_forms = string.format([[%s
						checkbox[0,%f;enable_%s;%s;%s]
						dropdown[0,%f;%f;select_%s;%s;%d]
											%s
					]], cosmetic_forms,
						--checkbox
						pos, element_name, (cosmetics._prefix or "Enable ") .. (cosmetics._description or HumanReadable(ctype)),
							current[ctype] and "true" or "false",
						--dropdown
						pos + 0.8, (FORMSIZE.x/2),
							element_name, current[ctype] and table.concat(readable_available_cosmetics, ",") or "", selected, tooltip_forms
					)

					pos = pos + 1.8
				end
			end
		end

		if not context.model_selected or context.model_selected > #models then
			context.model_selected = 1
		end

		local overlay_forms = ""
		if context.model_selected == 1 and overlay_models[1] then
			local player_model = models[1]
			local base_rotation = player_model.rotation or {0, 0}
			local base_width = (FORMSIZE.x/2)
			local base_height = FORMSIZE.y + 0.2
			local base_pos_x = 0
			local base_pos_y = 0

			for idx, overlay in ipairs(overlay_models) do
				local rotation = {base_rotation[1] or 0, base_rotation[2] or 0}

				local rot_offset = overlay.preview_rot_offset
				if rot_offset then
					local rot_off_x, rot_off_y
					if type(rot_offset) == "number" then
						rot_off_x, rot_off_y = 0, rot_offset
					else
						rot_off_x = rot_offset.x or rot_offset[1] or 0
						rot_off_y = rot_offset.y or rot_offset[2] or 0
					end
					rotation[1] = (rotation[1] + rot_off_x) % 360
					rotation[2] = (rotation[2] + rot_off_y) % 360
				end

				local scale = overlay.preview_scale or 1
				local scale_x = scale
				local scale_y = scale
				if type(scale) == "table" then
					scale_x = scale.x or scale[1] or 1
					scale_y = scale.y or scale[2] or scale_x
				end

				local shift = overlay.preview_shift or {}
				local shift_x = shift.x or shift[1] or 0
				local shift_y = shift.y or shift[2] or 0

				local overlay_width = base_width * scale_x
				local overlay_height = base_height * scale_y

				local pos_x = base_pos_x + (base_width - overlay_width) / 2 + shift_x
				local pos_y = base_pos_y + shift_y

				overlay_forms = overlay_forms .. string.format(
					"\nmodel[%f,%f;%f,%f;playerview_overlay_%d;%s;%s,%s;%f,%f;;;%f,%f]",
					pos_x, pos_y,
					overlay_width, overlay_height,
					idx,
					overlay.mesh,
					overlay.texture[1] or "blank.png",
					overlay.texture[2] or "blank.png",
					rotation[1], rotation[2],
					overlay.anim_range.x, overlay.anim_range.y
				)
			end
		end

		local form = string.format(
			[[
				formspec_version[4]
				real_coordiantes[true]
				box[0,-0.2;%f,%f;#00000055]
				model[0,0;%f,%f;playerview;%s;%s,%s;%d,%d;;;%f,%f]
				%s
				image_button[0,%f;0.8,0.8;creative_prev_icon.png;model_prev;]
				label[%f,%f;%d/%d]
				image_button[%f,%f;0.8,0.8;creative_next_icon.png;model_next;]

				%s
				scrollbar[%f,-0.1;%f,%f;vertical;cosmetics_scrollbar;%f]
				scroll_container[%f,0.3;%f,%f;cosmetics_scrollbar;vertical;0.1]
					%s
				scroll_container_end[]
			]],
			--box
			(FORMSIZE.x/2) - 0.8, FORMSIZE.y,
			--model
			(FORMSIZE.x/2), FORMSIZE.y + 0.2,
				models[context.model_selected].mesh,
				models[context.model_selected].texture[1] or "blank.png",
				models[context.model_selected].texture[2] or "blank.png",
				models[context.model_selected].rotation[1], models[context.model_selected].rotation[2],
				models[context.model_selected].anim_range.x, models[context.model_selected].anim_range.y,
			overlay_forms,
			--image_button
			FORMSIZE.y-0.1,
			--label
			(FORMSIZE.x/4) - 0.5, FORMSIZE.y, context.model_selected, #models,
			--image_button
			(FORMSIZE.x/2) - 1.39, FORMSIZE.y-0.1,

			--scrollbaroptions
			make_scrollbaroptions_for_scroll_container(FORMSIZE.y - 0.3, pos + 0.7, 0.1),
			--scrollbar
			FORMSIZE.x-SCROLLBAR.width, SCROLLBAR.width, FORMSIZE.y + 0.6, context.scrollbar or 0,
			--scroll_container
			(FORMSIZE.x/2 + 0.3), 6 - SCROLLBAR.width, FORMSIZE.y + 1.4,

			cosmetic_forms
		)

		return sfinv.make_formspec(player, context, form, true)
	end,
	on_player_receive_fields = function(self, player, context, fields)
		local refresh = true

		if fields.model_next then
			context.model_selected = context.model_selected + 1
		elseif fields.model_prev then
			context.model_selected = math.max(context.model_selected - 1, 1)
		elseif not fields.quit then
			refresh = false
		end

		for fieldname, info in pairs(fields) do
			if context[fieldname] then
				if not refresh and not context[fieldname](fields, info) then --not context[]() -> not no_refresh_needed()
					refresh = true
				end
			end
		end

		if not refresh then return end

		if fields.cosmetics_scrollbar then
			local scrollevent = core.explode_scrollbar_event(fields.cosmetics_scrollbar)

			if scrollevent.value then
				context.scrollbar = scrollevent.value
			end
		end

		sfinv.set_page(player, sfinv.get_page(player))
	end,
})
