--[[
    Deepslate — adds deepslate and related building materials to Minetest
    Copyright © 2022‒2023, Silver Sandstone <@SilverSandstone@craftodon.social>

    Permission is hereby granted, free of charge, to any person obtaining a
    copy of this software and associated documentation files (the "Software"),
    to deal in the Software without restriction, including without limitation
    the rights to use, copy, modify, merge, publish, distribute, sublicense,
    and/or sell copies of the Software, and to permit persons to whom the
    Software is furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in
    all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
    FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
    DEALINGS IN THE SOFTWARE.
]]


--- Provides generic utility functions.


local S = deepslate.S;


--- Minetest Game's sound API.
deepslate.sounds = default;


--- Registers stairs, slabs, walls, etc. of the specified node.
-- @param name    The prefixed ID of the original node, such as 'deepslate:deepslate_brick'.
-- @param subname The non-prefixed base ID of the shape nodes, such as 'deepslate_brick'.
function deepslate.register_shapes(name, subname)
    local def = core.registered_nodes[name];
    assert(def, ('Node `%s` does not exist!'):format(name));

    local mod = def.mod_origin;
    if not subname then
        subname = string.match(name, '.+:(.+)$');
        assert(subname);
    end;

    local groups = table.copy(def.groups or {});
    groups.stone = 0; -- Prevent using partial nodes in crafting recipes.


    -- Minetest Game:
    stairs.register_stair_and_slab(subname, name, groups, def.tiles,
        S('@1 Stair', def.description), S('@1 Slab', def.description), def.sounds, true,
        S('Inner @1 Stair', def.description), S('Outer @1 Stair', def.description));

    -- Walls (MTG):
    local wall_name = ('%s:wall_%s'):format(mod, subname);
    walls.register(wall_name, S('@1 Wall', def.description), def.tiles, name, def.sounds);
end;


--- Finds the first item available for crafting.
-- @param ... Any number of prefixed node/item IDs.
-- @return    One of the specified IDs, or nil.
function deepslate.first_available_item(...)
    for __, name in ipairs{...} do
        if name == '' or string.match(name, '^group:.*') or core.registered_items[name] then
            return name;
        end;
    end;
    return nil;
end;
