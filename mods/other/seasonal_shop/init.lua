seasonal_shop = {}

local SHOP_ITEMS = {}
local EVENT_ITEMS = {}
local SHOP_FIELDS = {}
local SHOP_CONFIG
local esc = core.formspec_escape

--- Register an item in the seasonal shop.
--- Items require field, name, desc, preview, get_price, is_owned, grant,
--- already_owned_msg, and success_msg. Set `event_item = true` for the rewards
--- that must all be owned for the event to be considered completed.
function seasonal_shop.register_item(item)
	assert(type(item) == "table", "shop item must be a table")
	assert(type(item.field) == "string" and item.field:match("^[%w_]+$"),
		"shop item field must contain only letters, numbers, and underscores")
	assert(not SHOP_FIELDS[item.field],
		"shop item field is already registered: " .. item.field)
	assert(type(item.name) == "string", "shop item name must be a string")
	assert(type(item.desc) == "string", "shop item description must be a string")
	assert(type(item.preview) == "table", "shop item preview must be a table")
	assert(type(item.get_price) == "function", "shop item get_price must be a function")
	assert(type(item.is_owned) == "function", "shop item is_owned must be a function")
	assert(type(item.grant) == "function", "shop item grant must be a function")
	assert(type(item.already_owned_msg) == "string",
		"shop item already_owned_msg must be a string")
	assert(type(item.success_msg) == "string", "shop item success_msg must be a string")
	assert(item.event_item == nil or type(item.event_item) == "boolean",
		"shop item event_item must be a boolean")

	if item.preview.type == "image" then
		assert(type(item.preview.image) == "string",
			"image preview must define an image")
	else
		assert(item.preview.type == nil or item.preview.type == "model",
			"shop item preview type must be 'image' or 'model'")
		assert(type(item.preview.mesh) == "string",
			"model preview must define a mesh")
		assert(type(item.preview.textures) == "string",
			"model preview must define textures")
	end

	SHOP_FIELDS[item.field] = true
	SHOP_ITEMS[#SHOP_ITEMS + 1] = item
	if item.event_item then
		EVENT_ITEMS[#EVENT_ITEMS + 1] = item
	end
end

--- Returns the player's current shop balance.
--- @param player ObjectRef
--- @return integer
function seasonal_shop.get_balance(player)
	assert(SHOP_CONFIG, "seasonal shop is not configured")
	return player:get_meta():get_int(SHOP_CONFIG.currency_key)
end

--- Adds `amount` to the player's balance and returns the new total.
--- @param player ObjectRef
--- @param amount integer non-negative amount to add
--- @return integer total
function seasonal_shop.give_balance(player, amount)
	assert(type(amount) == "number" and amount >= 0 and amount % 1 == 0,
		"balance amount must be a non-negative integer")
	local total = seasonal_shop.get_balance(player) + amount
	player:get_meta():set_int(SHOP_CONFIG.currency_key, total)
	return total
end

--- Subtracts `amount` from the player's balance, clamped at zero, and returns
--- the new total.
--- @param player ObjectRef
--- @param amount integer non-negative amount to remove
--- @return integer total
function seasonal_shop.remove_balance(player, amount)
	assert(type(amount) == "number" and amount >= 0 and amount % 1 == 0,
		"balance amount must be a non-negative integer")
	local total = math.max(0, seasonal_shop.get_balance(player) - amount)
	player:get_meta():set_int(SHOP_CONFIG.currency_key, total)
	return total
end

local function get_price(item)
	local price = item.get_price()
	assert(type(price) == "number" and price >= 0 and price % 1 == 0,
		"shop item price must be a non-negative integer: " .. item.field)
	return price
end

local function preview(y, field, item)
	local p = item.preview
	if p.type == "image" then
		return string.format("image[0.25,%.2f;2,2;%s]",
			y + 0.15, p.image)
	end
	-- type == "model" or nil (backwards compatibility)
	return string.format("model[0.25,%.2f;2,2;preview_%s;%s;%s;%s;false;true;%s]",
		y + 0.15, field, p.mesh, p.textures, p.rot or "0,180", p.anim or "0,0")
end

local function coin_row(y, field, item, name, desc, price, owned)
	local status
	if owned then
		status = "<style color=#20bf5c><b>Owned</b></style>"
	else
		status = string.format("<style color=#FFD700>Price: %d %s</style>",
			price, esc(SHOP_CONFIG.currency_label))
	end

	local text = string.format(
		"<b><style size=17>%s</style></b>\n<style size=14>%s</style>\n%s",
		esc(name), esc(desc), status
	)

	local f = {
		string.format("box[0,%.2f;9.47,2.3;#252525]", y),
		preview(y, field, item),
		string.format("hypertext[2.45,%.2f;4.4,2.05;item_%s;%s]", y + 0.12, field, text),
	}

	if not owned then
		f[#f + 1] = string.format("button[7.0,%.2f;2.4,0.9;%s;Buy]", y + 0.7, field)
	end

	return table.concat(f)
end

local function notify(player, color, text)
	core.chat_send_player(player:get_player_name(),
		core.colorize(color, "[" .. SHOP_CONFIG.title .. "] " .. text))
end

local function completed_meta_key()
	return SHOP_CONFIG.completion_key
		or (SHOP_CONFIG.currency_key .. ":event_completed")
end

--- Announces the event completion in the global chat once the player owns
--- every item registered with `event_item = true`.
--- @param player ObjectRef
local function announce_event_completion(player)
	if #EVENT_ITEMS == 0 then
		return
	end

	local meta = player:get_meta()
	local key = completed_meta_key()
	if meta:get_int(key) == 1 then
		return
	end

	for _, item in ipairs(EVENT_ITEMS) do
		if not item.is_owned(player) then
			return
		end
	end

	meta:set_int(key, 1)
	local msg = SHOP_CONFIG.event_complete_msg
		or "[Event] %s has collected all event rewards and completed the event!"
	core.chat_send_all(core.colorize("orange",
		string.format(msg, player:get_player_name())))
end

--- @param player ObjectRef
--- @param item table catalogue entry from SHOP_ITEMS
local function try_purchase(player, item)
	if item.is_owned(player) then
		notify(player, "#FFA500", item.already_owned_msg)
		return true
	end

	local price = get_price(item)
	local coins = seasonal_shop.get_balance(player)

	if coins < price then
		notify(player, "#FF5555", string.format(
			"Not enough %s (%d/%d)", SHOP_CONFIG.currency_label, coins, price))
		return true
	end

	seasonal_shop.remove_balance(player, price)
	item.grant(player)
	notify(player, "#20bf5c", item.success_msg)
	announce_event_completion(player)
	if SHOP_CONFIG.on_purchase_complete then
		SHOP_CONFIG.on_purchase_complete(player)
	end
	sfinv.set_page(player, SHOP_CONFIG.page_id)
	return true
end

local LIST_X, LIST_Y = 0.3, 2.7
local LIST_W, LIST_H = 9.77, 8.05
local ROW_H, ROW_STEP = 2.3, 2.6
local SCROLL_NAME = "shop_scroll"
local SCROLL_FACTOR = 0.1

--- Creates scrollbaroptions for the shop scroll_container (MIT by Rubenwardy).
-- @param visible_l visible length of the container
-- @param total_l total length of the scrollable content
local function make_scrollbaroptions(visible_l, total_l)
	local max = math.max(0, total_l - visible_l)
	local thumb_size = (visible_l / total_l) * (total_l - visible_l)
	return ("scrollbaroptions[min=0;max=%f;thumbsize=%f;arrows=default]"):format(
		max / SCROLL_FACTOR, thumb_size / SCROLL_FACTOR)
end
local function register_shop(config)
	sfinv.register_page(config.page_id, {
		title = core.colorize("orange", config.title),
		get = function(self, player, context)
			local coins = seasonal_shop.get_balance(player)

			local f = {
				"bgcolor[#1e1e1e;true]",
				"box[0,0.4;10.47,2;#6365b7]",
				string.format(
					"hypertext[1.735,0.48;7,0.8;title;<center><style size=24 color=#FF7518><b>%s</b></style></center>]",
					esc(config.title)
				),
				string.format(
					"hypertext[7.2,0.55;2.3,0.8;coins;<right><style size=18 color=#FFD700><b>%d</b></style></right>]",
					coins
				),
				string.format("image[9.72,0.45;0.6,0.6;%s]", esc(config.currency_image)),
				string.format(
					"hypertext[0.3,1.35;9.9,0.9;info;<style size=14 color=#CCCCCC>%s</style>]",
					esc(config.description)
				),
			}

			local total_h = #SHOP_ITEMS * ROW_STEP - (ROW_STEP - ROW_H)
			local scroll_value = context[SCROLL_NAME] or 0

			f[#f + 1] = make_scrollbaroptions(LIST_H, math.max(total_h, LIST_H))
			f[#f + 1] = string.format(
				"scrollbar[%.2f,%.2f;0.35,%.2f;vertical;%s;%f]",
				LIST_X + LIST_W, LIST_Y, LIST_H, SCROLL_NAME, scroll_value)
			f[#f + 1] = string.format(
				"scroll_container[%.2f,%.2f;%.2f,%.2f;%s;vertical;%.2f]",
				LIST_X, LIST_Y, LIST_W, LIST_H, SCROLL_NAME, SCROLL_FACTOR)

			for i, item in ipairs(SHOP_ITEMS) do
				f[#f + 1] = coin_row((i - 1) * ROW_STEP,
					item.field, item, item.name, item.desc,
					get_price(item), item.is_owned(player))
			end

			f[#f + 1] = "scroll_container_end[]"

			return sfinv.make_formspec_v7(player, context, table.concat(f))
		end,
		on_player_receive_fields = function(self, player, context, fields)
			if fields[SCROLL_NAME] then
				local event = core.explode_scrollbar_event(fields[SCROLL_NAME])
				if event.value then
					context[SCROLL_NAME] = event.value
				end
			end

			for _, item in ipairs(SHOP_ITEMS) do
				if fields[item.field] then
					return try_purchase(player, item)
				end
			end

			return false
		end,
	})

	core.register_chatcommand(config.command, {
		description = "Open the " .. config.title,
		privs = {interact = true},
		func = function(name)
			local player = core.get_player_by_name(name)
			sfinv.set_page(player, config.page_id)
			core.show_formspec(name, "",
				sfinv.get_formspec(player, sfinv.get_or_create_context(player)))
			return true
		end,
	})
end

function seasonal_shop.configure(config)
	assert(type(config) == "table", "shop configuration must be a table")
	assert(not SHOP_CONFIG, "seasonal shop is already configured")
	for _, field in ipairs({
		"title", "page_id", "command", "currency_key", "currency_label",
		"currency_image", "description",
	}) do
		assert(type(config[field]) == "string" and config[field] ~= "",
			"shop configuration requires " .. field)
	end
	assert(config.on_purchase_complete == nil
		or type(config.on_purchase_complete) == "function",
		"on_purchase_complete must be a function")
	assert(config.event_complete_msg == nil
		or type(config.event_complete_msg) == "string",
		"event_complete_msg must be a string")
	assert(config.completion_key == nil
		or (type(config.completion_key) == "string" and config.completion_key ~= ""),
		"completion_key must be a non-empty string")

	SHOP_CONFIG = config
	register_shop(config)
end
