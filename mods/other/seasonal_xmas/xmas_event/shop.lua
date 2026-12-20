local HAT_PRICE = 50
local REINDEER_HAT_PRICE = 80
local GRINCH_SKIN_PRICE = 30
local MRS_CLAUS_SKIN_PRICE = 25
local ELYSIUM_TICKET_PRICE = 5

local GRINCH_SKIN_ID = 53
local MRS_CLAUS_SKIN_ID = 54
local HAT_KEY = "server_cosmetics:entity:santa_hat:" .. os.date("%Y")

seasonal_shop.configure({
	title = "Xmas Shop",
	page_id = "xmas_event:shop",
	command = "seasonal_shop",
	currency_key = xmas_event.COIN_KEY,
	currency_label = "Xmas coins",
	currency_image = "xmas_event_coin.png",
	description = "Steal presents from the enemy base, deliver them to your "
		.. "Christmas tree and spend the coins on festive rewards.",
})

seasonal_shop.register_item({
	field = "buy_christmas_hat",
	name = "Christmas Hat",
	desc = "Wear this year's limited edition Christmas hat. Show it off in the Customize tab.",
	event_item = true,
	preview = {
		mesh = "server_cosmetics_hat.b3d",
		textures = "server_cosmetics_santa_hat_2026.png,blank.png",
		rot = "0,-45",
		anim = "0,0",
	},
	already_owned_msg = "You already own this year's Christmas Hat!",
	success_msg = "You unlocked this year's Christmas Hat! Put it on in the Customize tab!",
	get_price = function()
		return HAT_PRICE
	end,
	is_owned = function(player)
		return player:get_meta():get_int(HAT_KEY) == 1
	end,
	grant = function(player)
		player:get_meta():set_int(HAT_KEY, 1)
	end,
})

seasonal_shop.register_item({
	field = "buy_reindeer_antlers",
	name = "Reindeer Antlers",
	desc = "Christmas reindeer antlers! Show it off in the Customize tab.",
	event_item = true,
	preview = {
		mesh = "server_cosmetics_reindeer_antlers.obj",
		textures = "server_cosmetics_reindeer_antlers.png",
		rot = "0,180",
		anim = "0,0",
	},
	already_owned_msg = "You already own the Reindeer Antlers!",
	success_msg = "You unlocked the Reindeer Antlers! Put it on in the Customize tab!",
	get_price = function()
		return REINDEER_HAT_PRICE
	end,
	is_owned = function(player)
		return player:get_meta():get_int("server_cosmetics:entity:reindeer_antlers:normal") == 1
	end,
	grant = function(player)
		player:get_meta():set_int("server_cosmetics:entity:reindeer_antlers:normal", 1)
	end,
})

seasonal_shop.register_item({
	field = "buy_grinch_skin",
	name = "The Grinch",
	desc = "Unlock The Grinch skin for your collection.",
	event_item = true,
	preview = {
		mesh = "character.b3d",
		textures = "character_the_grinch.png",
		rot = "0,160",
	},
	already_owned_msg = "You already own The Grinch skin!",
	success_msg = "You unlocked The Grinch skin! Check the Skins tab (Show my collection).",
	get_price = function()
		return GRINCH_SKIN_PRICE
	end,
	is_owned = function(player)
		return skins.player_has_skin(
			player:get_player_name(),
			GRINCH_SKIN_ID
		)
	end,
	grant = function(player)
		skins.add_skin_to_collection(
			player:get_player_name(),
			GRINCH_SKIN_ID
		)
	end,
})

seasonal_shop.register_item({
	field = "buy_mrs_claus_skin",
	name = "Mrs. Claus",
	desc = "Unlock the Mrs. Claus skin for your collection.",
	event_item = true,
	preview = {
		mesh = "character.b3d",
		textures = "character_mrs_claus.png",
		rot = "0,160",
	},
	already_owned_msg = "You already own the Mrs. Claus skin!",
	success_msg = "You unlocked the Mrs. Claus skin! Check the Skins tab (Show my collection).",
	get_price = function()
		return MRS_CLAUS_SKIN_PRICE
	end,
	is_owned = function(player)
		return skins.player_has_skin(
			player:get_player_name(),
			MRS_CLAUS_SKIN_ID
		)
	end,
	grant = function(player)
		skins.add_skin_to_collection(
			player:get_player_name(),
			MRS_CLAUS_SKIN_ID
		)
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
	get_price = function()
		return ELYSIUM_TICKET_PRICE
	end,
	is_owned = function(player)
		return ctf_jma_elysium.has_access(player:get_player_name())
	end,
	grant = function(player)
		ctf_jma_elysium.grant_access(player:get_player_name(), 3600)
	end,
})
