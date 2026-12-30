local hasQbox = GetResourceState('qbx_core') == 'started'
local hasOxInventory = GetResourceState('ox_inventory') == 'started'

AddEventHandler('onResourceStart', function(resName)
    if resName == 'qbx_core' then hasQbox = true end
    if resName == 'ox_inventory' then hasOxInventory = true end
end)

AddEventHandler('onResourceStop', function(resName)
    if resName == 'qbx_core' then hasQbox = false end
    if resName == 'ox_inventory' then hasOxInventory = false end
end)

---Check if player has administrative permissions
lib.callback.register('alpha_interact:server:isAdmin', function(source)
    if hasQbox then
        return exports.qbx_core:HasPermission(source, 'admin')
            or exports.qbx_core:HasPermission(source, 'god')
    end
    return IsPlayerAceAllowed(source, 'command')
end)

---Validate conditions (e.g. required items or jobs) securely on server
lib.callback.register('alpha_interact:server:verifyCondition', function(source, condition)
    if not condition then return true end

    -- Item condition check
    if condition.item and hasOxInventory then
        local count = exports.ox_inventory:GetItemCount(source, condition.item) or 0
        local required = condition.count or 1
        if count < required then return false end
    end

    -- Job condition check
    if condition.job and hasQbox then
        local player = exports.qbx_core:GetPlayer(source)
        if not player or not player.PlayerData or not player.PlayerData.job then return false end
        if player.PlayerData.job.name ~= condition.job then return false end
        if condition.minGrade and (player.PlayerData.job.grade and player.PlayerData.job.grade.level < condition.minGrade) then
            return false
        end
    end

    return true
end)

