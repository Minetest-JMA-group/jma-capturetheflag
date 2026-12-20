core.register_craftitem("gingerbread:gingerbread_man", {
	description = "Gingerbread Man\nRestores full health",
	inventory_image = "gingerbread_man.png",
	on_use = function(itemstack, user, pointed_thing)
		if not user or not user:is_player() then
			return
		end

		local hp_max = user:get_properties().hp_max
		user:set_hp(hp_max)


		if not core.is_creative_enabled(user:get_player_name()) then
			itemstack:take_item()
		end
		return itemstack
	end,
})
