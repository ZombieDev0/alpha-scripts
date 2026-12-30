local isOpen, opening = false, false
local chars, selected = {}, 1
local ped, cam = nil, nil
local showId = 0

-- ─── Scene ──────────────────────────────────────────────────────────────────

local function clearPed()
    if ped and DoesEntityExist(ped) then DeleteEntity(ped) end
    ped = nil
end

local function showCharacter(index)
    showId = showId + 1
    local myId = showId
    clearPed()

    local char = chars[index]
    if not char then return end -- "+ New" slot: empty scene

    local model = (char.skin and char.skin.model)
        or (char.gender == 1 and Config.FemaleModel or Config.MaleModel)
    local hash = type(model) == 'number' and model or joaat(model)

    local ok = pcall(lib.requestModel, hash, 10000)
    if not ok then
        hash = joaat(Config.MaleModel)
        lib.requestModel(hash, 10000)
    end
    if myId ~= showId then return end -- selection changed while loading

    local s = Config.Scene.ped
    ped = CreatePed(4, hash, s.x, s.y, s.z - 1.0, s.w, false, false)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    SetEntityAlpha(ped, 0, false)

    if char.skin and char.skin.data and GetResourceState(Config.AppearanceResource) == 'started' then
        pcall(function() exports[Config.AppearanceResource]:setPedAppearance(ped, char.skin.data) end)
    end
    SetModelAsNoLongerNeeded(hash)

    local scenario = char.gender == 1 and Config.Scene.scenarioFemale or Config.Scene.scenario
    if scenario then TaskStartScenarioInPlace(ped, scenario, 0, true) end

    -- Smooth cinematic dissolve entrance
    CreateThread(function()
        local currentPed = ped
        for a = 40, 255, 45 do
            if not DoesEntityExist(currentPed) or currentPed ~= ped then break end
            SetEntityAlpha(currentPed, a, false)
            Wait(20)
        end
        if DoesEntityExist(currentPed) and currentPed == ped then
            ResetEntityAlpha(currentPed)
        end
    end)
end

local function buildCamera()
    local p, c = Config.Scene.ped, Config.Scene.cam
    local pos = GetOffsetFromCoordAndHeadingInWorldCoords(p.x, p.y, p.z, p.w, c.side, c.distance, c.height)
    local look = GetOffsetFromCoordAndHeadingInWorldCoords(p.x, p.y, p.z, p.w, c.lookSide, 0.0, c.lookHeight)

    cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, c.fov, false, 2)
    PointCamAtCoord(cam, look.x, look.y, look.z)
    if c.dof then
        SetCamUseShallowDofMode(cam, true)
        SetCamNearDof(cam, math.max(c.distance - 1.0, 0.1))
        SetCamFarDof(cam, c.distance + 25.0)
        SetCamDofStrength(cam, 0.6)
    end
    SetCamActive(cam, true)
    RenderScriptCams(true, false, 0, true, true)
end

local function startSceneThreads()
    -- Time + weather override
    CreateThread(function()
        local s = Config.Scene
        while isOpen do
            NetworkOverrideClockTime(s.hour, s.minute, 0)
            SetOverrideWeather(s.weather)
            SetWeatherTypeNowPersist(s.weather)
            Wait(500)
        end
    end)

    -- HUD hiding + controller input -> NUI
    CreateThread(function()
        local pairsMap = {
            left = { 174, 189 }, right = { 175, 190 },
            accept = { 201, 176 }, delete = { 203 }, back = { 202 },
        }
        while isOpen do
            HideHudAndRadarThisFrame()
            DisableAllControlActions(0)
            if cam and Config.Scene.cam.dof then SetUseHiDof() end
            for key, controls in pairs(pairsMap) do
                for _, control in ipairs(controls) do
                    if IsDisabledControlJustPressed(0, control) then
                        if key == 'left' or key == 'right' then
                            PlaySoundFrontend(-1, "NAV_LEFT_RIGHT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
                        elseif key == 'accept' then
                            PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
                        elseif key == 'delete' then
                            PlaySoundFrontend(-1, "ERROR", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
                        elseif key == 'back' then
                            PlaySoundFrontend(-1, "CANCEL", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
                        end
                        SendNUIMessage({ action = 'pad', key = key })
                    end
                end
            end
            Wait(0)
        end
    end)
end

local function nuiList()
    local out = {}
    for i, c in ipairs(chars) do
        out[i] = { name = (c.firstname .. ' ' .. c.lastname):gsub('%s+$', ''), ago = c.ago }
    end
    return out
end

local function closeScene()
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    clearPed()
    if cam then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(cam, false)
        cam = nil
    end
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    NetworkClearClockTimeOverride()
end

-- ─── Open character select ──────────────────────────────────────────────────

local function openSelection()
    if isOpen or opening then return end
    opening = true

    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end

    local data = lib.callback.await('alpha_multichar:getCharacters', false)
    if not data then
        opening = false
        DoScreenFadeIn(500)
        return
    end
    chars, selected = data.characters, 1
    isOpen = true

    local me = PlayerPedId()
    local s = Config.Scene.ped
    SetEntityCoordsNoOffset(me, s.x, s.y, s.z, false, false, false)
    FreezeEntityPosition(me, true)
    SetEntityVisible(me, false, false)
    SetEntityCollision(me, false, false)
    SetEntityInvincible(me, true)

    buildCamera()
    startSceneThreads()
    showCharacter(1)

    SendNUIMessage({
        action = 'open',
        characters = nuiList(),
        max = data.max,
        canDelete = data.canDelete,
        nationalities = data.nationalities,
        creator = data.creator,
    })
    SetNuiFocus(true, true)
    Wait(400)
    DoScreenFadeIn(700)
    opening = false
end

-- ─── Spawn the player ───────────────────────────────────────────────────────

local function spawnPlayer(spawn, isNew, isFallback)
    local me = PlayerPedId()
    local x, y, z, w = spawn.x, spawn.y, spawn.z, spawn.w
    FreezeEntityPosition(me, true)
    SetEntityCoordsNoOffset(me, x, y, z, false, false, false)
    SetEntityHeading(me, w)

    -- Wait for the map to stream in, then look for ground under the player.
    local ground = false
    local start = GetGameTimer()
    while GetGameTimer() - start < Config.CollisionTimeout do
        RequestCollisionAtCoord(x, y, z)
        if HasCollisionLoadedAroundEntity(me) then
            local found, gz = GetGroundZFor_3dCoord(x, y, z + 1.0, false)
            if found then
                ground = true
                if gz > z then z = gz + 0.1 end
                break
            end
        end
        Wait(50)
    end

    if (not ground or z < Config.MinValidZ) and Config.FallbackIfNoGround and not isFallback then
        local d = Config.DefaultSpawn
        return spawnPlayer({ x = d.x, y = d.y, z = d.z, w = d.w }, isNew, true)
    end

    SetEntityCoordsNoOffset(me, x, y, z, false, false, false)
    SetEntityHeading(me, w)
    FreezeEntityPosition(me, false)
    SetEntityVisible(me, true, false)
    SetEntityCollision(me, true, true)
    SetEntityInvincible(me, false)
    DisplayRadar(true)
    DisplayHud(true)

    -- Inform server and client framework of player load
    TriggerServerEvent('QBCore:Server:OnPlayerLoaded')
    TriggerEvent('QBCore:Client:OnPlayerLoaded')
    TriggerServerEvent('qb-houses:server:SetInsideMeta', 0, false)
    TriggerServerEvent('qb-apartments:server:SetInsideMeta', 0, 0, false)

    -- Await statebag replication
    local t = GetGameTimer()
    while not LocalPlayer.state.isLoggedIn and GetGameTimer() - t < 3000 do Wait(50) end

    DoScreenFadeIn(800)

    TriggerEvent('alpha_multichar:client:spawned', { isNew = isNew })
    if isNew and Config.CreatorEvent and GetResourceState(Config.AppearanceResource) == 'started' then
        Wait(1000)
        TriggerEvent(Config.CreatorEvent)
    end
end

local function finishLogin(spawn, isNew)
    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end
    closeScene()
    spawnPlayer(spawn, isNew, false)
end

-- ─── NUI callbacks ──────────────────────────────────────────────────────────

RegisterNUICallback('select', function(data, cb)
    selected = tonumber(data.index) or 1
    PlaySoundFrontend(-1, "NAV_LEFT_RIGHT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    showCharacter(selected)
    cb({ ok = true })
end)

RegisterNUICallback('play', function(data, cb)
    PlaySoundFrontend(-1, "SELECT", "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    local char = chars[tonumber(data.index)]
    if not char then return cb({ ok = false, error = 'invalid' }) end
    local res = lib.callback.await('alpha_multichar:play', false, char.citizenid)
    if not res or not res.ok then
        return cb({ ok = false, error = res and res.error or 'failed' })
    end
    cb({ ok = true })
    finishLogin(res.spawn, false)
end)

RegisterNUICallback('create', function(data, cb)
    local res = lib.callback.await('alpha_multichar:create', false, data)
    if not res or not res.ok then
        return cb({ ok = false, error = res and res.error or 'failed' })
    end
    cb({ ok = true })
    finishLogin(res.spawn, true)
end)

RegisterNUICallback('delete', function(data, cb)
    local char = chars[tonumber(data.index)]
    if not char then return cb({ ok = false }) end
    local res = lib.callback.await('alpha_multichar:delete', false, char.citizenid)
    if not res or not res.ok then return cb({ ok = false }) end

    local list = lib.callback.await('alpha_multichar:getCharacters', false)
    chars = list and list.characters or {}
    selected = math.max(1, math.min(selected, #chars))
    showCharacter(selected)
    cb({ ok = true, characters = nuiList(), index = selected })
end)

-- ─── Start / logout ─────────────────────────────────────────────────────────

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(100) end
    pcall(function() exports.spawnmanager:setAutoSpawn(false) end)
    if LocalPlayer.state.isLoggedIn then return end -- resource restarted mid-session
    Wait(200)
    openSelection()
end)

local function onLoggedOut()
    CreateThread(function()
        Wait(300)
        openSelection()
    end)
end
RegisterNetEvent('qbx_core:client:playerLoggedOut', onLoggedOut)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', onLoggedOut)
RegisterNetEvent('alpha_multichar:client:openSelection', function()
    openSelection()
end)

-- Admin / test command: open character select directly
RegisterCommand('multichar', function()
    openSelection()
end, false)

-- Admin helper: prints and copies your position as a vec4 for Config.Scene.ped
RegisterCommand('alpha_scenepos', function()
    local me = PlayerPedId()
    local c = GetEntityCoords(me)
    local text = ('vec4(%.2f, %.2f, %.2f, %.2f)'):format(c.x, c.y, c.z, GetEntityHeading(me))
    print(text)
    pcall(lib.setClipboard, text)
end, true)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if isOpen then closeScene() end
end)
