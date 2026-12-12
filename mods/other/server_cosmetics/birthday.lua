local BIRTHDAY_COSMETIC = "server_cosmetics:entity:penguin_hat:normal"

---@param reg_time integer
---@return boolean
local function is_account_birthday(reg_time)
	if not reg_time or reg_time <= 0 then
		return false
	end

	local reg_year = tonumber(os.date("%Y", reg_time))
	local current_year = tonumber(os.date("%Y", os.time()))

	-- The account must be at least one year old: an account created today would
	-- otherwise match its own creation date and be treated as a birthday.
	if not reg_year or not current_year or reg_year >= current_year then
		return false
	end

	return os.date("%m-%d", reg_time) == os.date("%m-%d", os.time())
end

core.register_on_joinplayer(function(player)
	local pname = player:get_player_name()
	local reg_time = playtime.get_registration_time(pname)

	if not is_account_birthday(reg_time) then
		return
	end

    local meta = player:get_meta()

	-- Already owned
    if meta:get_int(BIRTHDAY_COSMETIC) ~= 0 then
		return
	end

    meta:set_int(BIRTHDAY_COSMETIC, 1)


	core.chat_send_player(pname,
		"Happy account birthday! A " .. core.colorize("#ffa500", "Penguin Hat") ..
		" has been added to your cosmetics. Enjoy!")

	core.log("action", "[server_cosmetics] Granted penguin_hat birthday cosmetic to " .. pname ..
		" (account created " .. os.date("%Y-%m-%d", reg_time) .. ")")
end)
