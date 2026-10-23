-- Player/framework helpers: item & group queries, and the framework loader. Frameworks
-- (client/framework/*) override `player.hasPlayerGotGroup` on this table.
local shared = require 'client.utils.shared'

local player = {}
local playerItems = {}

function player.getItems()
    return playerItems
end

---@param filter string | string[] | table<string, number>
---@param hasAny boolean?
---@return boolean
function player.hasPlayerGotItems(filter, hasAny)
    if not playerItems then return true end

    local _type = type(filter)

    if _type == 'string' then
        return (playerItems[filter] or 0) > 0
    elseif _type == 'table' then
        local tabletype = table.type(filter)

        if tabletype == 'hash' then
            for name, amount in pairs(filter) do
                local hasItem = (playerItems[name] or 0) >= amount

                if hasAny then
                    if hasItem then return true end
                elseif not hasItem then
                    return false
                end
            end
        elseif tabletype == 'array' then
            for i = 1, #filter do
                local hasItem = (playerItems[filter[i]] or 0) > 0

                if hasAny then
                    if hasItem then return true end
                elseif not hasItem then
                    return false
                end
            end
        end
    end

    return not hasAny
end

---stub; overridden by the active framework module
---@param filter string | string[] | table<string, number>
---@return boolean
function player.hasPlayerGotGroup(filter)
    return true
end

-- Checked in order; the first installed framework wins.
local frameworks = {
    { export = 'ox_core.GetPlayer',           module = 'client.framework.ox' },
    { export = 'es_extended.getSharedObject', module = 'client.framework.esx' },
    { export = 'qb-core.GetCoreObject',       module = 'client.framework.qb' },
    { export = 'qbx_core.HasGroup',           module = 'client.framework.qbx' },
    { export = 'ND_Core.getPlayer',           module = 'client.framework.nd' },
}

local inventoryLoaded = false

---@return boolean loaded
local function loadInventory()
    if inventoryLoaded then return true end
    if not shared.hasExport('ox_inventory.Items') then return false end

    inventoryLoaded = true

    -- GetItemCount returns 0 while no inventory is loaded. Search waits for the load
    -- instead, holding the scan that asked until then.
    setmetatable(playerItems, {
        __index = function(self, index)
            self[index] = exports.ox_inventory:GetItemCount(index) or 0
            return self[index]
        end
    })

    AddEventHandler('ox_inventory:itemCount', function(name, count)
        playerItems[name] = count
    end)

    -- ox_inventory zeroes its counts on logout and fills the next character's on load
    -- without sending itemCount, so the cache is dropped on both. updateInventory fires
    -- after the load and after every later change.
    local function resetItems()
        table.wipe(playerItems)
    end

    AddEventHandler('ox_inventory:updateInventory', resetItems)
    RegisterNetEvent('QBCore:Client:OnPlayerUnload', resetItems)
    RegisterNetEvent('ND:characterUnloaded', resetItems)
    RegisterNetEvent('ox:playerLogout', resetItems)

    -- ox_inventory's Qbox bridge logs out on this change, not on the unload event.
    AddStateBagChangeHandler('isLoggedIn', ('player:%s'):format(cache.serverId), function(_, _, value)
        if not value then resetItems() end
    end)

    return true
end

---@return boolean loaded
local function loadFramework()
    for i = 1, #frameworks do
        local framework = frameworks[i]

        if shared.hasExport(framework.export) then
            require(framework.module)
            return true
        end
    end

    return false
end

SetTimeout(0, function()
    -- Inventory first: the framework modules read whether ox_inventory is present to
    -- decide which item source they own.
    loadInventory()

    if loadFramework() then return end

    -- The framework can start after this resource (targeting starts early to claim the
    -- ox_target/qb-target exports). Giving up here would leave the permissive stub in
    -- place, showing every group-gated option to every player for the whole session.
    local handler

    handler = AddEventHandler('onClientResourceStart', function()
        loadInventory()

        if loadFramework() then RemoveEventHandler(handler) end
    end)
end)

return player
