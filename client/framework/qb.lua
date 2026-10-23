local QBCore = exports['qb-core']:GetCoreObject()

local success, result = pcall(function()
    return QBCore.Functions.GetPlayerData()
end)

-- QBCore keeps the last character's data after logout, so a restart during character
-- selection must not pick it up.
local playerData = success and LocalPlayer.state.isLoggedIn ~= false and result or {}
local player = require 'client.utils.player'
local shared = require 'client.utils.shared'
local playerItems = player.getItems()

local function setPlayerItems()
    if not playerData?.items then return end

    table.wipe(playerItems)

    for _, item in pairs(playerData.items) do
        playerItems[item.name] = (playerItems[item.name] or 0) + item.amount
    end
end

local usingOxInventory = shared.hasExport('ox_inventory.Items')

if not usingOxInventory then
    setPlayerItems()
end

AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    playerData = QBCore.Functions.GetPlayerData()
    if not usingOxInventory then setPlayerItems() end
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    playerData = {}

    if not usingOxInventory then table.wipe(playerItems) end
end)

RegisterNetEvent('QBCore:Player:SetPlayerData', function(val)
    if source == '' then return end

    playerData = val or {}

    if not usingOxInventory then setPlayerItems() end
end)

-- SetJob, SetGang, duty changes and qb-inventory send only the changed field. The player
-- object outlives the unload by a moment, so a push without a loaded character is the
-- old character's and is dropped.
RegisterNetEvent('QBCore:Player:UpdatePlayerDataField', function(key, val)
    if source == '' or not key or not playerData.citizenid then return end

    playerData[key] = val

    if key == 'items' and not usingOxInventory then setPlayerItems() end
end)

---@param group? table job or gang table
---@return number
local function gradeLevel(group)
    return group and group.grade and group.grade.level or 0
end

---Match one group name (optionally at a minimum grade) against the player's job, gang
---or citizen id. Every read is guarded: player data is empty until QBCore loads the
---character, and this runs inside the un-pcalled detection scan.
---@param name string
---@param grade? number minimum grade level; nil matches any grade
---@return boolean
local function matchesGroup(name, grade)
    if playerData.citizenid == name then return true end

    local job = playerData.job
    local gang = playerData.gang

    if not grade then
        return (job and job.name == name) or (gang and gang.name == name) or false
    end

    return (job and job.name == name and grade <= gradeLevel(job))
        or (gang and gang.name == name and grade <= gradeLevel(gang))
        or false
end

---@diagnostic disable-next-line: duplicate-set-field
function player.hasPlayerGotGroup(filter)
    local _type = type(filter)

    if _type == 'string' then
        return matchesGroup(filter)
    elseif _type == 'table' then
        local tabletype = table.type(filter)

        if tabletype == 'hash' then
            for name, grade in pairs(filter) do
                if matchesGroup(name, grade) then return true end
            end
        elseif tabletype == 'array' then
            for i = 1, #filter do
                if matchesGroup(filter[i]) then return true end
            end
        end
    end

    return false
end
