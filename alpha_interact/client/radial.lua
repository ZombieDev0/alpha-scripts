local isRadialOpen = false
local currentHoveredItem = nil
local registeredWheelItems = {}
local isAdmin = false

-- Initialize with Config items
for _, item in ipairs(Config.WheelItems) do
    registeredWheelItems[#registeredWheelItems + 1] = item
end

---Check player's admin status on start or refresh
local function refreshAdminStatus()
    lib.callback('alpha_interact:server:isAdmin', false, function(result)
        isAdmin = result or false
    end)
end

CreateThread(function()
    Wait(1000)
    refreshAdminStatus()
end)

-- =============================================================================
-- Gamepad Left-Stick Input Polling
-- Reads left analog stick (X: Control 30, Y: Control 31)
-- =============================================================================

local function startStickListener()
    CreateThread(function()
        while isRadialOpen do
            -- Control 30: Left stick X-axis (-1.0 to 1.0)
            -- Control 31: Left stick Y-axis (-1.0 to 1.0)
            local stickX = GetControlNormal(0, 30)
            local stickY = GetControlNormal(0, 31)

            local magnitude = math.sqrt((stickX * stickX) + (stickY * stickY))

            if magnitude > (Config.StickDeadzone or 0.35) then
                -- Calculate angle in degrees (0 to 360, where 0 is Up / 12 o'clock)
                local rad = math.atan2(stickX, -stickY)
                local deg = math.deg(rad)
                if deg < 0 then deg = deg + 360 end

                SendNUIMessage({
                    action = 'stickMoved',
                    angle = deg
                })
            end

            Wait(16) -- ~60hz input poll
        end
    end)
end

-- =============================================================================
-- Open & Close Handlers
-- =============================================================================

local function openRadialMenu()
    if isRadialOpen then return end
    isRadialOpen = true

    -- Filter items (exclude adminOnly if player is not admin)
    local activeItems = {}
    for _, item in ipairs(registeredWheelItems) do
        if not item.adminOnly or isAdmin then
            activeItems[#activeItems + 1] = item
        end
    end

    SetNuiFocus(true, true)
    SetCursorLocation(0.5, 0.5)

    SendNUIMessage({
        action = 'openRadial',
        items = activeItems,
        keyGlyph = Config.RadialKeyGlyph or 'L',
        pillTitle = Config.RadialPillTitle or 'Choose an action',
        pillSubtitle = Config.RadialPillSubtitle or 'Push the left stick toward one'
    })

    startStickListener()
end

local function closeRadialMenu(executeHovered)
    if not isRadialOpen then return end
    isRadialOpen = false
    SetNuiFocus(false, false)

    SendNUIMessage({
        action = 'closeRadial',
        execute = executeHovered
    })
end

-- =============================================================================
-- Keymapping (+radialmenu on hold, -radialmenu on release)
-- =============================================================================

RegisterCommand('+radialmenu', function()
    openRadialMenu()
end, false)

RegisterCommand('-radialmenu', function()
    closeRadialMenu(true)
end, false)

RegisterKeyMapping('+radialmenu', 'Open Radial Player Menu', 'keyboard', Config.RadialKey or 'L')

-- =============================================================================
-- NUI Callback when an action is selected
-- =============================================================================

RegisterNUICallback('selectAction', function(data, cb)
    currentHoveredItem = data and data.item or nil

    if data and data.execute and currentHoveredItem then
        local item = currentHoveredItem
        if item.type == 'client' and item.event then
            TriggerEvent(item.event, item.args)
        elseif item.type == 'server' and item.event then
            TriggerServerEvent(item.event, item.args)
        elseif item.type == 'command' and item.command then
            ExecuteCommand(item.command)
        end
    end

    cb('ok')
end)

RegisterNUICallback('closeRadialMenu', function(_, cb)
    closeRadialMenu(false)
    cb('ok')
end)

-- =============================================================================
-- Public API Export
-- =============================================================================

---Add a dynamic item to the radial wheel
---@param data table
local function addWheelItem(data)
    if not data or not data.id or not data.label then return false end
    registeredWheelItems[#registeredWheelItems + 1] = data
    return true
end

exports('AddWheelItem', addWheelItem)

