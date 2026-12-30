local registeredActions = {}
local activeTargetPrompt = nil
local currentHintData = nil
local isLookingAtInteractable = false

-- Raycast Helper
local function getEntityInFrontOfPlayer(maxDistance)
    local ped = cache.ped or PlayerPedId()
    local camCoords = GetGameplayCamCoord()
    local camRot = GetGameplayCamRot(2)

    -- Calculate forward direction vector
    local pitch = math.rad(camRot.x)
    local roll = math.rad(camRot.z)
    local dirX = -math.sin(roll) * math.abs(math.cos(pitch))
    local dirY = math.cos(roll) * math.abs(math.cos(pitch))
    local dirZ = math.sin(pitch)
    local destination = camCoords + vec3(dirX * maxDistance, dirY * maxDistance, dirZ * maxDistance)

    local rayHandle = StartExpensiveSynchronousShapeTestLosProbe(
        camCoords.x, camCoords.y, camCoords.z,
        destination.x, destination.y, destination.z,
        -1, ped, 7
    )
    local _, hit, endCoords, _, entityHit = GetShapeTestResult(rayHandle)

    if hit == 1 and entityHit and entityHit ~= 0 and DoesEntityExist(entityHit) then
        return entityHit, endCoords
    end

    return nil, endCoords
end

-- =============================================================================
-- World Detection Loop (~0.00ms idle)
-- =============================================================================

CreateThread(function()
    while true do
        local maxDist = Config.MaxInteractionDistance or 3.2
        local entity, hitCoords = getEntityInFrontOfPlayer(maxDist)

        if entity and DoesEntityExist(entity) then
            local matchedAction = nil
            local entityModel = GetEntityModel(entity)
            local entityType = GetEntityType(entity) -- 1 = ped, 2 = vehicle, 3 = object

            -- Match registered actions
            for _, action in ipairs(registeredActions) do
                local match = false

                if type(action.target) == 'number' then
                    if action.target == entity or action.target == entityModel then
                        match = true
                    end
                elseif type(action.target) == 'string' then
                    if (action.target == 'vehicle' and entityType == 2)
                        or (action.target == 'ped' and entityType == 1 and not IsPedAPlayer(entity))
                        or (action.target == 'player' and entityType == 1 and IsPedAPlayer(entity))
                        or (action.target == 'object' and entityType == 3)
                        or (GetHashKey(action.target) == entityModel) then
                        match = true
                    end
                end

                if match then
                    -- Verify condition if present
                    local passes = true
                    if action.distance then
                        local pedCoords = GetEntityCoords(cache.ped or PlayerPedId())
                        if #(pedCoords - hitCoords) > action.distance then
                            passes = false
                        end
                    end

                    if passes then
                        matchedAction = action
                        break
                    end
                end
            end

            if matchedAction then
                isLookingAtInteractable = true
                activeTargetPrompt = {
                    action = matchedAction,
                    entity = entity,
                    coords = hitCoords
                }

                -- Project 3D entity coordinates to 2D screen space
                local onScreen, screenX, screenY = GetScreenCoordFromWorldPosition(hitCoords.x, hitCoords.y, hitCoords.z + 0.2)

                SendNUIMessage({
                    action = 'showTargetPrompt',
                    visible = onScreen,
                    x = screenX * 100,
                    y = screenY * 100,
                    key = matchedAction.key or Config.DefaultInteractKeyName or 'E',
                    label = matchedAction.label or 'Interact'
                })
            else
                if isLookingAtInteractable then
                    isLookingAtInteractable = false
                    activeTargetPrompt = nil
                    SendNUIMessage({ action = 'hideTargetPrompt' })
                end
            end
        else
            if isLookingAtInteractable then
                isLookingAtInteractable = false
                activeTargetPrompt = nil
                SendNUIMessage({ action = 'hideTargetPrompt' })
            end
        end

        Wait(Config.RaycastInterval or 100)
    end
end)

-- =============================================================================
-- Keypress Listener for Target Action Execution (Active only when targeted)
-- =============================================================================

CreateThread(function()
    while true do
        if isLookingAtInteractable and activeTargetPrompt then
            -- Check for interaction control press (Control 38 / INPUT_CONTEXT)
            if IsControlJustPressed(0, Config.DefaultInteractControl or 38) then
                local currentPrompt = activeTargetPrompt
                if currentPrompt and currentPrompt.action and currentPrompt.action.onSelect then
                    currentPrompt.action.onSelect(currentPrompt.entity, currentPrompt.coords)
                elseif currentPrompt and currentPrompt.action and currentPrompt.action.event then
                    if currentPrompt.action.isServer then
                        TriggerServerEvent(currentPrompt.action.event, currentPrompt.action.args)
                    else
                        TriggerEvent(currentPrompt.action.event, currentPrompt.action.args)
                    end
                end
                Wait(300)
            end
            Wait(0)
        else
            Wait(250)
        end
    end
end)

-- =============================================================================
-- Public World Interaction API
-- =============================================================================

---Register a contextual world action
---@param target entity|model|string ('vehicle', 'ped', 'object', or model hash)
---@param data table
local function addAction(target, data)
    if not target or not data or not data.label then return false end
    data.id = data.id or ('action_%s'):format(#registeredActions + 1)
    data.target = target
    registeredActions[#registeredActions + 1] = data
    return data.id
end

---Remove a registered action by id
---@param id string
local function removeAction(id)
    for i, action in ipairs(registeredActions) do
        if action.id == id then
            table.remove(registeredActions, i)
            return true
        end
    end
    return false
end

---Show the bottom-center contextual action state pill
---@param data table { title = string, hints = table }
local function showHint(data)
    if not data or not data.title then return end
    currentHintData = data
    SendNUIMessage({
        action = 'showActionStatePill',
        title = data.title,
        hints = data.hints or {}
    })
end

---Hide the bottom-center contextual action state pill
local function hideHint()
    currentHintData = nil
    SendNUIMessage({
        action = 'hideActionStatePill'
    })
end

exports('AddAction', addAction)
exports('RemoveAction', removeAction)
exports('ShowHint', showHint)
exports('HideHint', hideHint)

