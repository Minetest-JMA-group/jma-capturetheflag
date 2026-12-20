local function gift_tiles(color)
	local prefix = "xmas_event_present_" .. color

	return {
		prefix .. "_top.png",
		prefix .. "_bottom.png",
		prefix .. "_side.png",
		prefix .. "_side.png",
		prefix .. "_side.png",
		prefix .. "_front.png",
	}
end

local function register_gift(color, description, light_source, openable)
	local def = {
		description = description,
		tiles = gift_tiles(color),
		paramtype = "light",
		light_source = light_source,
		groups = {
			oddly_breakable_by_hand = 3,
			choppy = 3,
			not_in_creative_inventory = 1,
		},
		is_ground_content = false,
		drop = "",
		sounds = default.node_sound_wood_defaults(),
		can_dig = xmas_event.can_dig_gift,
		on_dig = xmas_event.on_dig_gift,
		-- Explosions must not bypass the "enemy presents only" rule.
		on_blast = function()
			return true
		end,
	}

	if openable then
		def.on_rightclick = xmas_event.open_gift
	end

	core.register_node(xmas_event.gift_node(color), def)
end

for _, color in ipairs(xmas_event.COLORS) do
	register_gift(color, "Present (" .. color .. ")", 4)
end

register_gift("stolen", "Stolen Present (open with right-click for a rare item)", 8, true)

core.register_node("xmas_event:tree", {
	description = "Christmas Tree (left-click to deliver a stolen present)",
	drawtype = "mesh",
	mesh = "xmas_event_tree.obj",
	tiles = { "xmas_event_tree.png" },
	paramtype = "light",
	light_source = 12,
	paramtype2 = "facedir",
	groups = { unbreakable = 1, not_in_creative_inventory = 1 },
	is_ground_content = false,
	sounds = default.node_sound_wood_defaults(),
	selection_box = {
		type = "fixed",
		fixed = { { -1.0, -0.5, -1.0, 1.0, 4.5, 1.0 } },
	},
	collision_box = {
		type = "fixed",
		-- Only the trunk is solid so players can walk beneath the branches and
		-- reach the presents placed 1-2 nodes around the tree.
		fixed = { { -0.35, -0.5, -0.35, 0.35, 4.5, 0.35 } },
	},
	can_dig = function()
		return false
	end,
	on_blast = function()
		return true
	end,
	on_punch = function(pos, node, puncher)
		xmas_event.deliver_gift(pos, node, puncher)
		return true
	end,
})
