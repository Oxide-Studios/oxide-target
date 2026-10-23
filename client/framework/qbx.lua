if not lib.checkDependency('qbx_core', '1.18.0', true) then return end

local QBX = exports.qbx_core
local player = require 'client.utils.player'

---@diagnostic disable-next-line: duplicate-set-field
function player.hasPlayerGotGroup(filter)
    -- qbx_core keeps the last character's PlayerData after logout, and HasGroup throws on
    -- the empty table it holds before the first character loads.
    if not LocalPlayer.state.isLoggedIn then return false end

    local success, result = pcall(function()
        return QBX:HasGroup(filter)
    end)

    return success and result or false
end
