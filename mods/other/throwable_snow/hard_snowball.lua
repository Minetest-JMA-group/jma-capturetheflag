local S = core.get_translator("throwable_snow")

local DAMAGE = 4
local KNOCKBACK = 1
local ICE_TEXTURE = "default_snow.png^[colorize:#9fd4ff"

--- Damages the player hit by a hard snowball and notifies them.
--- @param thrower_name string?
--- @param player ObjectRef
local function hit_player(thrower_name, player)
	if not thrower_name then
		return
	end

	local thrower = core.get_player_by_name(thrower_name)

	if not thrower then
		return
	end

	player:punch(thrower, 1, {
		full_punch_interval = 1,
		damage_groups = {
			fleshy = DAMAGE,
			knockback = KNOCKBACK,
		},
	}, nil)

	throwable_snow.on_hit_player(thrower_name, player:get_player_name())
end

grenades.register_grenade("throwable_snow:hard_snowball", {
	description = S("Hard snowball\nDmg: " .. DAMAGE),
	image = "default_snowball.png^[colorize:#9fd4ff",
	range = 8,
	collide_with_objects = true,
	stack_max = 99,
	throw_cooldown = 1,
	clock = 3,
	on_explode = function(def, obj, pos, name)
		core.add_particlespawner({
			amount = 14,
			time = 0.01,
			minpos = pos,
			maxpos = pos,
			minvel = { x = -3, y = -1, z = -3 },
			maxvel = { x = 3, y = 3, z = 3 },
			minacc = { x = 0, y = -9, z = 0 },
			maxacc = { x = 0, y = -9, z = 0 },
			minexptime = 0.5,
			maxexptime = 1.2,
			minsize = 0.9,
			maxsize = 1.8,
			collisiondetection = true,
			collision_removal = false,
			vertical = false,
			texture = ICE_TEXTURE,
		})

		core.sound_play("default_snow_footstep", {
			pos = pos,
			gain = 0.9,
			pitch = 1.8,
			max_hear_distance = 16,
		})
	end,
	on_collide = function(def, obj, name, moveresult)
		for _, collision in ipairs(moveresult.collisions) do
			if collision.type == "object" and collision.object:is_player() then
				hit_player(name, collision.object)
			end
		end

		return true
	end,
	particle = {
		image = ICE_TEXTURE,
		life = 1,
		size = 1,
		glow = 1,
		interval = 0.4,
	},
})

crafting.register_recipe({
	output = "throwable_snow:hard_snowball",
	items = { "throwable_snow:snowball 3" },
	always_known = true,
})
