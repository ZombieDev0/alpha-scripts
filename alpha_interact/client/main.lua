-- =============================================================================
-- Alpha Interact - Main Client Orchestrator
-- =============================================================================

AddEventHandler('onClientResourceStart', function(resName)
    if resName == GetCurrentResourceName() then
        -- Register standard contextual vehicle action
        exports.alpha_interact:AddAction('vehicle', {
            id = 'veh_door_toggle',
            label = 'Toggle Vehicle Doors',
            key = 'E',
            distance = 3.0,
            onSelect = function(veh)
                local lockStatus = GetVehicleDoorLockStatus(veh)
                if lockStatus == 1 then
                    SetVehicleDoorsLocked(veh, 2)
                    lib.notify({ title = 'Vehicle', description = 'Vehicle locked.', type = 'warning' })
                else
                    SetVehicleDoorsLocked(veh, 1)
                    lib.notify({ title = 'Vehicle', description = 'Vehicle unlocked.', type = 'success' })
                end
            end
        })
    end
end)

-- Admin Dev Tools Action Handler
RegisterNetEvent('alpha_interact:client:openDevTools', function()
    local ped = cache.ped or PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    lib.notify({
        title = 'Developer Tools',
        description = ('Coords: vec4(%.2f, %.2f, %.2f, %.2f)'):format(coords.x, coords.y, coords.z, heading),
        type = 'inform',
        duration = 6000
    })
end)

-- Debug/Test Command to test Bottom-Center Action State Pill
RegisterCommand('testhint', function()
    exports.alpha_interact:ShowHint({
        title = 'Holding a rope end',
        hints = {
            { key = 'E', label = 'Tie it where you look' },
            { key = 'F1', label = 'Put it down' },
            { key = 'X', label = 'Cancel action' }
        }
    })
end, false)

RegisterCommand('closehint', function()
    exports.alpha_interact:HideHint()
end, false)

