-- canInteract guard. Callbacks run on the detection thread, so a heavy one would
-- stutter targeting. Results are memoised for a short window using ox_lib's shared
-- cache (cache(key, func, timeout)), which de-duplicates the repeat evaluations a
-- single detection pass makes for the same option.
local config = require 'client.config'

local ttl = config.canInteractInterval

---@param option TargetOption
---@param entity? number
---@param distance number
---@param coords vector3
---@param bone? number
---@return boolean canInteract
return function(option, entity, distance, coords, bone)
    local x, y, z = 0.0, 0.0, 0.0

    if coords then x, y, z = coords.x, coords.y, coords.z end

    -- Every argument the callback receives belongs in the key. The stock vehicle door
    -- checks branch on coords, so an option/entity-only key answered from a position
    -- the player had already panned away from.
    local key = ('ci:%s:%s:%s:%.1f:%.1f:%.1f:%.1f'):format(option, entity or 0, bone or 0, x, y, z,
        distance or 0.0)

    return cache(key, function()
        local ok, resp = pcall(option.canInteract, entity, distance, coords, option.name, bone)
        return (ok and resp) and true or false
    end, ttl)
end
