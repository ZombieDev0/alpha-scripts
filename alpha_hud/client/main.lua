local manualHidden = false
local playerData = {}
local seatbelt = false
local lastKey = {}
local uiReady = false

-- ─── Helpers ────────────────────────────────────────────────────────────────

local function send(action, data)
    data = data or {}
    data.action = action
    SendNUIMessage(data)
end

-- Only send when the payload changed.
local function changed(name, key)
    if lastKey[name] == key then return false end
    lastKey[name] = key
    return true
end

local function clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

local function refreshPlayerData()
    local ok, data = pcall(function() return exports.qbx_core:GetPlayerData() end)
    if ok and data then playerData = data end
end

RegisterNetEvent('QBCore:Player:SetPlayerData', function(data)
    if data then playerData = data end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    CreateThread(function()
        Wait(500)
        refreshPlayerData()
    end)
end)

-- ─── Minimap ────────────────────────────────────────────────────────────────

local function minimapFrame()
    if Config.Minimap.frame then return Config.Minimap.frame end
    -- Default minimap rectangle, bottom-left, then moved by the offsets.
    local safezone = GetSafeZoneSize()
    local pad = math.abs(safezone - 1.0) * 0.5
    local w = 1.0 / (4 * GetAspectRatio(false))
    local h = 1.0 / 5.674
    return {
        x = pad + Config.Minimap.offsetX,
        y = (1.0 - pad - h) - Config.Minimap.offsetY,
        w = w,
        h = h,
    }
end

local function setupMinimap()
    local o = Config.Minimap
    SetMinimapClipType(0)
    SetMinimapComponentPosition('minimap', 'L', 'B', -0.0045 + o.offsetX, 0.002 + o.offsetY, 0.150, 0.188888)
    SetMinimapComponentPosition('minimap_mask', 'L', 'B', 0.020 + o.offsetX, 0.032 + o.offsetY, 0.111, 0.159)
    SetMinimapComponentPosition('minimap_blur', 'L', 'B', -0.03 + o.offsetX, 0.022 + o.offsetY, 0.266, 0.237)
    SetBlipAlpha(GetNorthRadarBlip(), 0) -- we draw our own N marker

    SetRadarBigmapEnabled(true, false)
    Wait(0)
    SetRadarBigmapEnabled(false, false)

    -- Remove the default health and armor bars next to the radar.
    local scaleform = RequestScaleformMovie('minimap')
    local timeout = GetGameTimer() + 5000
    while not HasScaleformMovieLoaded(scaleform) and GetGameTimer() < timeout do Wait(0) end
    BeginScaleformMovieMethod(scaleform, 'SETUP_HEALTH_ARMOUR')
    ScaleformMovieMethodAddParamInt(3)
    EndScaleformMovieMethod()
end

local function sendConfig()
    send('config', {
        show = Config.Show,
        hideEmpty = Config.HideWhenEmpty,
        hideFull = Config.HideWhenFull,
        low = Config.LowThreshold,
        units = Config.Units == 'kmh' and 'km/h' or 'mph',
        scale = Config.Scale,
        rpmMax = Config.RpmScale,
        redline = Config.RedlineStart,
    })
    lastKey.layout = nil
end

RegisterNUICallback('ready', function(_, cb)
    uiReady = true
    sendConfig()
    cb(1)
end)

-- ─── Visibility ─────────────────────────────────────────────────────────────

local function shouldShow()
    return not manualHidden and LocalPlayer.state.isLoggedIn and not IsPauseMenuActive()
end

CreateThread(function()
    setupMinimap()
    while true do
        local show = shouldShow()
        if changed('visible', show) then send('visible', { state = show }) end
        DisplayRadar(show and Config.Show.minimap)

        -- Keep the NUI layout in sync with screen settings.
        local frame = minimapFrame()
        local key = ('%.4f|%.4f|%.4f|%.4f'):format(frame.x, frame.y, frame.w, frame.h)
        if uiReady and changed('layout', key) then send('layout', frame) end
        Wait(500)
    end
end)

-- Hide default GTA HUD pieces every frame.
CreateThread(function()
    while true do
        for _, id in ipairs(Config.HideComponents) do HideHudComponentThisFrame(id) end
        Wait(0)
    end
end)

-- ─── Status rings ───────────────────────────────────────────────────────────

CreateThread(function()
    while true do
        if shouldShow() then
            if not playerData.metadata then refreshPlayerData() end
            local ped = PlayerPedId()

            local maxHp = math.max(GetEntityMaxHealth(ped) - 100, 1)
            local health = clamp(math.floor((GetEntityHealth(ped) - 100) / maxHp * 100 + 0.5), 0, 100)
            local armor = clamp(GetPedArmour(ped), 0, 100)
            local md = playerData.metadata or {}
            local hunger = clamp(math.floor(tonumber(md.hunger) or 100), 0, 100)
            local thirst = clamp(math.floor(tonumber(md.thirst) or 100), 0, 100)

            local talking = NetworkIsPlayerTalking(PlayerId())
            local prox = LocalPlayer.state.proximity
            local voice = 100
            if prox and prox.distance then
                voice = math.floor(clamp(prox.distance / Config.VoiceMaxRange, 0.0, 1.0) * 100)
            end

            local key = ('%d|%d|%d|%d|%s|%d'):format(health, armor, hunger, thirst, tostring(talking), voice)
            if changed('stats', key) then
                send('stats', {
                    health = health, armor = armor, hunger = hunger, thirst = thirst,
                    talking = talking, voice = voice,
                })
            end
        end
        Wait(100)
    end
end)

-- Direction of north relative to the camera (for the N marker on the minimap frame).
CreateThread(function()
    while true do
        if shouldShow() and Config.Show.minimap then
            local rot = GetGameplayCamRot(2)
            local angle = math.floor(rot.z + 0.5)
            if changed('north', angle) then send('north', { angle = angle }) end
            Wait(50)
        else
            Wait(500)
        end
    end
end)

-- ─── Vehicle ────────────────────────────────────────────────────────────────

CreateThread(function()
    local wasIn = false
    while true do
        local wait = 500
        local veh = shouldShow() and GetVehiclePedIsIn(PlayerPedId(), false) or 0

        if veh ~= 0 then
            wait = 50
            local mult = Config.Units == 'kmh' and 3.6 or 2.236936
            local speed = math.floor(GetEntitySpeed(veh) * mult + 0.5)
            local rpm = math.floor(GetVehicleCurrentRpm(veh) * Config.RpmScale * 100) / 100

            local g = GetVehicleCurrentGear(veh)
            local gear
            if g == 0 then
                gear = GetEntitySpeedVector(veh, true).y < -0.5 and 'R' or 'N'
            else
                gear = tostring(g)
            end

            local fuel = Entity(veh).state.fuel
            if type(fuel) ~= 'number' then fuel = GetVehicleFuelLevel(veh) end
            fuel = clamp(math.floor(fuel + 0.5), 0, 100)

            local _, lightsOn, highBeams = GetVehicleLightsState(veh)
            local lock = GetVehicleDoorLockStatus(veh)

            local payload = {
                speed = speed, rpm = rpm, gear = gear, fuel = fuel,
                engine = GetVehicleEngineHealth(veh) < Config.EngineWarning,
                lights = lightsOn == 1 or highBeams == 1,
                locked = lock == 2 or lock == 4 or lock == 10,
                belt = seatbelt,
            }
            local key = ('%d|%.2f|%s|%d|%s|%s|%s|%s'):format(
                speed, rpm, gear, fuel, tostring(payload.engine),
                tostring(payload.lights), tostring(payload.locked), tostring(seatbelt))
            if changed('vehicle', key) then send('vehicle', payload) end
            wasIn = true
        elseif wasIn then
            wasIn = false
            lastKey.vehicle = nil
            send('vehicleHide')
        end
        Wait(wait)
    end
end)

-- ─── Exports and commands ───────────────────────────────────────────────────

exports('SetVisible', function(state) manualHidden = not state end)
exports('SetSeatbelt', function(state) seatbelt = state and true or false end)

local debugFrame = false
RegisterCommand('alpha_hudframe', function()
    debugFrame = not debugFrame
    send('debug', { state = debugFrame })
end, false)

AddEventHandler('onClientResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    CreateThread(function()
        Wait(1500)
        if not uiReady then sendConfig() end
    end)
end)
