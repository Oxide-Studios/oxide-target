if not lib.checkDependency('ox_lib', '3.37.1', true) then return end

---@type table<number, EntityInterface>
local entityStates = {}
-- Network ids whose tracked entity is gone while the game already gave the id to another one.
---@type table<number, true>
local reusedIds = {}

-- Both net events below are relays driven by a client's own targeting UI, so any client
-- can reach them with any arguments. Each request is bounded instead: the entity has to
-- exist, the caller has to be standing near it, and one player cannot flood the server.

-- Door toggles are a deliberate player action behind a hold-to-interact prompt, so a
-- plain minimum gap is enough and there is no legitimate burst.
local DOOR_INTERVAL = 250 -- ms a player must wait between accepted door requests
-- Doors 0-5 are the ones this resource offers (four seats, hood, trunk).
local MAX_DOOR = 5
-- Measured from the vehicle's origin, so it has to clear the far corner of a bus or a
-- flatbed. The client only offers a door within 2m of its bone; this is the outer bound
-- that stops doors being opened across the map.
local MAX_DOOR_DISTANCE = 10.0

-- Registrations do arrive in bursts: addEntity() fires one event per netId, so a
-- resource registering a batch of entities on start is a legitimate flood. A token
-- bucket lets that through and still caps a sustained walk of every netId on the server.
local REGISTER_BURST = 100     -- requests allowed back to back
local REGISTER_REFILL = 100    -- ms to restore one token

---@type table<number, number>
local lastDoorRequest = {}
---@type table<number, { count: number, at: number }>
local registerTokens = {}

---@param source number
---@return boolean allowed
local function throttleDoor(source)
    local now = GetGameTimer()
    local last = lastDoorRequest[source]

    if last and now - last < DOOR_INTERVAL then return false end

    lastDoorRequest[source] = now

    return true
end

---@param source number
---@return boolean allowed
local function takeRegisterToken(source)
    local now = GetGameTimer()
    local bucket = registerTokens[source]

    if not bucket then
        bucket = { count = REGISTER_BURST, at = now }
        registerTokens[source] = bucket
    end

    local restored = (now - bucket.at) // REGISTER_REFILL

    if restored > 0 then
        bucket.count = math.min(REGISTER_BURST, bucket.count + restored)
        bucket.at = bucket.at + restored * REGISTER_REFILL
    end

    if bucket.count < 1 then return false end

    bucket.count = bucket.count - 1

    return true
end

AddEventHandler('playerDropped', function()
    lastDoorRequest[source] = nil
    registerTokens[source] = nil
end)

---@param netId number
RegisterNetEvent('oxide-target:setEntityHasOptions', function(netId)
    local src = source

    if type(netId) ~= 'number' then return end

    local entityId = NetworkGetEntityFromNetworkId(netId)
    local tracked = entityStates[netId]

    -- Already tracked: a no-op that must not cost the caller a token. The flag is global,
    -- so the first client to register an entity settles it for everyone. A network id the
    -- game has since given to a new entity (a vehicle respawned in its place) is tracked
    -- again, or the sweep below would drop the new entity's options with the old one's.
    if tracked and tracked.__data == entityId then return end
    if not takeRegisterToken(src) then return end
    if entityId == 0 or not DoesEntityExist(entityId) then return end

    local entity = Entity(entityId)
    entity.state.hasTargetOptions = true
    entityStates[netId] = entity
    reusedIds[netId] = nil
end)

---@param netId number
---@param door number
RegisterNetEvent('oxide-target:toggleEntityDoor', function(netId, door)
    local src = source

    if type(netId) ~= 'number' or type(door) ~= 'number' then return end
    if door % 1 ~= 0 or door < 0 or door > MAX_DOOR then return end
    if not throttleDoor(src) then return end

    local entity = NetworkGetEntityFromNetworkId(netId)

    if entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 2 then return end

    local ped = GetPlayerPed(src)

    if ped == 0 or #(GetEntityCoords(ped) - GetEntityCoords(entity)) > MAX_DOOR_DISTANCE then return end

    local owner = NetworkGetEntityOwner(entity)

    -- An unowned entity returns -1, which TriggerClientEvent reads as "every client".
    if owner == -1 then return end

    TriggerClientEvent('oxide-target:toggleEntityDoor', owner, netId, door)
end)

CreateThread(function()
    local arr = {}
    local num = 0

    while true do
        Wait(10000)

        for netId, entity in pairs(entityStates) do
            if not DoesEntityExist(entity.__data) or not entity.state.hasTargetOptions then
                local current = NetworkGetEntityFromNetworkId(netId)
                local reused = current ~= 0 and current ~= entity.__data and DoesEntityExist(current)

                if reused and Entity(current).state.hasTargetOptions then
                    entityStates[netId] = Entity(current)
                    reusedIds[netId] = nil
                elseif reused and not reusedIds[netId] then
                    -- The new entity's registration can still be on its way: give it one
                    -- sweep before its options are dropped with the old entity's.
                    reusedIds[netId] = true
                else
                    entityStates[netId] = nil
                    reusedIds[netId] = nil
                    num += 1

                    arr[num] = netId
                end
            end
        end

        if num > 0 then
            TriggerClientEvent('oxide-target:removeEntity', -1, arr)
            table.wipe(arr)

            num = 0
        end
    end
end)
