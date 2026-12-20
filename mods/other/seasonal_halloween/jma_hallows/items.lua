local function announce_completion(player)
	local meta = player:get_meta()

	if meta:get_int(jma_hallows.COMPLETED_KEY) == 1 then
		return
	end

	local name = player:get_player_name()

	if meta:get_int(jma_hallows.HAT_KEY) ~= 1
	or not skins.player_has_skin(name, jma_hallows.SKIN_ID)
	or not skins.player_has_skin(name, jma_hallows.SKIN_ID2) then
		return
	end

	meta:set_int(jma_hallows.COMPLETED_KEY, 1)

	core.chat_send_all(core.colorize("orange",
		string.format(
			"[Event] %s has collected all Halloween cosmetics and completed the event!",
			name)))
end

seasonal_shop.configure({
	title = "Pumpkin Shop",
	page_id = "jma_hallows:shop",
	command = "seasonal_shop",
	currency_key = jma_hallows.COIN_KEY,
	currency_label = "pumpkin coins",
	currency_image = "jma_hallows_coin.png",
	description = "Collect pumpkin coins from the pumpkins and spend them on Halloween cosmetics.",
	on_purchase_complete = announce_completion,
})

seasonal_shop.register_item({
	field = "buy_hat",
	name = "Hallows Hat",
	desc = "Wear the limited edition Halloween hat. Show it off in the Customize tab.",
	preview = {
		mesh = "server_cosmetics_hallows_hat2026.obj",
		textures = "server_cosmetics_hallows_hat2026.png",
		rot = "0,30",
	},
	already_owned_msg = "You already own the Hallows Hat!",
	success_msg = "You unlocked this year's Hallows Hat! Put it on in the Customize tab!",
	get_price = function() return jma_hallows.HAT_PRICE end,
	is_owned = function(player)
		return player:get_meta():get_int(jma_hallows.HAT_KEY) == 1
	end,
	grant = function(player)
		player:get_meta():set_int(jma_hallows.HAT_KEY, 1)
	end,
})

seasonal_shop.register_item({
	field = "buy_skin",
	name = "Warlock",
	desc = "Unlock an exclusive Halloween skin for your collection.",
	preview = {
		mesh = "character.b3d",
		textures = "character_warlock.png",
		rot = "0,160",
	},
	already_owned_msg = "You already own the Warlock skin!",
	success_msg = "You unlocked the Warlock skin! Check the Skins tab (Show my collection).",
	get_price = function() return jma_hallows.SKIN_PRICE end,
	is_owned = function(player)
		return skins.player_has_skin(player:get_player_name(), jma_hallows.SKIN_ID)
	end,
	grant = function(player)
		skins.add_skin_to_collection(player:get_player_name(), jma_hallows.SKIN_ID)
	end,
})

seasonal_shop.register_item({
	field = "buy_skin2",
	name = "Dark Amethyst",
	desc = "Unlock an exclusive Halloween skin for your collection.",
	preview = {
		mesh = "character.b3d",
		textures = "character_dark_amethyst.png",
		rot = "0,160",
	},
	already_owned_msg = "You already own the Dark Amethyst skin!",
	success_msg = "You unlocked the Dark Amethyst skin! Check the Skins tab (Show my collection).",
	get_price = function() return jma_hallows.SKIN2_PRICE end,
	is_owned = function(player)
		return skins.player_has_skin(player:get_player_name(), jma_hallows.SKIN_ID2)
	end,
	grant = function(player)
		skins.add_skin_to_collection(player:get_player_name(), jma_hallows.SKIN_ID2)
	end,
})

seasonal_shop.register_item({
	field = "buy_elysium_ticket",
	name = "Elysium Ticket",
	desc = "Grants 1 hour access to JMA Elysium. Use /elysium to enter.",
	preview = {
		type = "image",
		image = "ctf_jma_elysium_ticket.png",
	},
	already_owned_msg = "Your Elysium ticket is still valid!",
	success_msg = "You bought an Elysium Ticket for 1 hour! Use /elysium to enter.",
	get_price = function() return 5 end,
	is_owned = function(player)
		return ctf_jma_elysium.has_access(player:get_player_name())
	end,
	grant = function(player)
		ctf_jma_elysium.grant_access(player:get_player_name(), 3600)
	end,
})
