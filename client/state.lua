local state = {}

local isActive = false

---@return boolean
function state.isActive()
    return isActive
end

---@param value boolean
function state.setActive(value)
    -- Called every frame by the modern render loop, so only act on a real transition.
    if isActive == value then return end

    isActive = value
end

local nuiFocus = false

---@return boolean
function state.isNuiFocused()
    return nuiFocus
end

---@param value boolean
---@param cursor? boolean show the mouse cursor
---@param keepInput? boolean keep passing input to the game (ox-eye mode: move/click while focused)
function state.setNuiFocus(value, cursor, keepInput)
    if value then SetCursorLocation(0.5, 0.5) end

    nuiFocus = value
    SetNuiFocus(value, cursor or false)
    SetNuiFocusKeepInput(value and keepInput or false)
end

local isDisabled = false
local disabledListeners = {}

---@return boolean
function state.isDisabled()
    return isDisabled
end

---Run fn whenever the disabled flag flips. The detection loop only runs every
---checkInterval, so without this a resource that disables targeting would leave the
---prompt on screen -- and the interact key live -- for up to a quarter of a second.
---@param fn fun(disabled: boolean)
function state.onDisabledChanged(fn)
    disabledListeners[#disabledListeners + 1] = fn
end

---@param value boolean
function state.setDisabled(value)
    value = value and true or false

    if isDisabled == value then return end

    isDisabled = value

    for i = 1, #disabledListeners do
        disabledListeners[i](value)
    end
end

return state
