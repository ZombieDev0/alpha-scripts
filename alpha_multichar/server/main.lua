local activeChar = {}      -- [src] = citizenid of the character currently being played
local lastKnown = {}       -- [src] = vec3 of the last position written to the database
local lastAction = {}      -- [src] = GetGameTimer() of the last create/play/delete (rate limit)

-- ─── Helpers ────────────────────────────────────────────────────────────────

local function licenses(src)
    return GetPlayerIdentifierByType(src, 'license2') or '',
           GetPlayerIdentifierByType(src, 'license') or ''
end

local function maxCharacters(src)
    local l2, l1 = licenses(src)
    return Config.MaxCharactersByLicense[l2]
        or Config.MaxCharactersByLicense['license2:' .. l2]
        or Config.MaxCharactersByLicense[l1]
        or Config.MaxCharacters
end

local function rateLimited(src, ms)
    local now = GetGameTimer()
    if lastAction[src] and now - lastAction[src] < (ms or 1500) then return true end
    lastAction[src] = now
    return false
end

local function ownsCharacter(src, citizenid)
    if type(citizenid) ~= 'string' or #citizenid > 32 then return false end
    local l2, l1 = licenses(src)
    local found = MySQL.scalar.await(
        'SELECT citizenid FROM players WHERE citizenid = ? AND (license = ? OR license = ?)',
        { citizenid, l2, l1 }
    )
    return found ~= nil
end

local function round2(n) return math.floor(n * 100 + 0.5) / 100 end

local function toSpawn(v)
    return { x = v.x, y = v.y, z = v.z, w = v.w }
end

-- Read the saved position straight from the database.
local function getLastLocation(citizenid)
    local raw = MySQL.scalar.await('SELECT position FROM players WHERE citizenid = ?', { citizenid })
    if not raw then return nil end
    local ok, pos = pcall(json.decode, raw)
    if not ok or type(pos) ~= 'table' then return nil end
    local x, y, z = tonumber(pos.x), tonumber(pos.y), tonumber(pos.z)
    local w = tonumber(pos.w) or tonumber(pos.h) or tonumber(pos.heading) or 0.0
    if not x or not y or not z then return nil end
    if x == 0.0 and y == 0.0 then return nil end
    return vec4(x, y, z, w)
end

exports('GetLastLocation', getLastLocation)

local function resolveSpawn(citizenid, isNew, isDead)
    if isNew then return toSpawn(Config.NewCharacterSpawn) end
    if not Config.UseLastLocation then return toSpawn(Config.DefaultSpawn) end
    if Config.RespawnIfDead and isDead then return toSpawn(Config.HospitalSpawn) end

    local pos = getLastLocation(citizenid)
    if not pos then return toSpawn(Config.DefaultSpawn) end

    for _, zone in ipairs(Config.RedirectZones) do
        if #(vec3(pos.x, pos.y, pos.z) - zone.coords) <= zone.radius then
            return toSpawn(zone.fallback)
        end
    end
    return toSpawn(pos)
end

local function savePosition(src, citizenid, force)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    local c = GetEntityCoords(ped)
    if c.x == 0.0 and c.y == 0.0 then return end
    local here = vec3(c.x, c.y, c.z)
    if not force and lastKnown[src] and #(here - lastKnown[src]) < Config.MinMoveToSave then return end
    lastKnown[src] = here
    MySQL.update('UPDATE players SET position = ? WHERE citizenid = ?', {
        json.encode({ x = round2(c.x), y = round2(c.y), z = round2(c.z), w = round2(GetEntityHeading(ped)) }),
        citizenid,
    })
end

-- ─── Character list ─────────────────────────────────────────────────────────

local function fetchCharacters(src)
    local l2, l1 = licenses(src)
    local col = Config.LastPlayedColumn or 'last_logged_out'
    local rows = MySQL.query.await(
        ([[
            SELECT citizenid, cid, charinfo,
                   CASE
                       WHEN %s IS NOT NULL THEN UNIX_TIMESTAMP(NOW()) - UNIX_TIMESTAMP(%s)
                       ELSE NULL
                   END AS ago
            FROM players
            WHERE license = ? OR license = ?
            ORDER BY cid ASC
        ]]):format(col, col),
        { l2, l1 }
    ) or {}

    local list = {}
    for _, row in ipairs(rows) do
        local ok, info = pcall(json.decode, row.charinfo or '{}')
        info = ok and info or {}

        local gender = tonumber(info.gender)
        if gender == nil then gender = tostring(info.gender or ''):lower():find('^f') and 1 or 0 end

        local skin
        local s = MySQL.single.await('SELECT model, skin FROM playerskins WHERE citizenid = ? AND active = 1', { row.citizenid })
        if s then
            local okSkin, data = pcall(json.decode, s.skin or '')
            skin = { model = tonumber(s.model) or s.model, data = okSkin and data or nil }
        end

        list[#list + 1] = {
            citizenid = row.citizenid,
            cid = tonumber(row.cid) or 0,
            firstname = info.firstname or 'Unknown',
            lastname = info.lastname or '',
            gender = gender,
            ago = tonumber(row.ago),
            skin = skin,
        }
    end
    return list
end

lib.callback.register('alpha_multichar:getCharacters', function(src)
    -- Keep the player in a private bucket while choosing.
    if not activeChar[src] then
        SetPlayerRoutingBucket(src, Config.SelectionBucketBase + src)
    end
    return {
        characters = fetchCharacters(src),
        max = maxCharacters(src),
        canDelete = Config.AllowDelete,
        nationalities = Config.Nationalities,
        creator = Config.Creator,
    }
end)

-- ─── Play ───────────────────────────────────────────────────────────────────

lib.callback.register('alpha_multichar:play', function(src, citizenid)
    if activeChar[src] or rateLimited(src) then return { ok = false, error = 'busy' } end
    if not ownsCharacter(src, citizenid) then return { ok = false, error = 'invalid' } end

    -- Read the saved position BEFORE login so qbx_core can't change it first.
    local isDead = false
    local meta = MySQL.scalar.await('SELECT metadata FROM players WHERE citizenid = ?', { citizenid })
    if meta then
        local ok, decoded = pcall(json.decode, meta)
        isDead = ok and type(decoded) == 'table' and decoded.isdead == true
    end
    local spawn = resolveSpawn(citizenid, false, isDead)

    SetPlayerRoutingBucket(src, 0)
    local success = exports.qbx_core:Login(src, citizenid)
    if not success then
        SetPlayerRoutingBucket(src, Config.SelectionBucketBase + src)
        return { ok = false, error = 'failed' }
    end

    activeChar[src] = citizenid
    lastKnown[src] = vec3(spawn.x, spawn.y, spawn.z)
    return { ok = true, spawn = spawn }
end)

-- ─── Create ─────────────────────────────────────────────────────────────────

local function cleanName(value)
    if type(value) ~= 'string' then return nil end
    value = value:gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
    if #value < Config.Creator.nameMin or #value > Config.Creator.nameMax then return nil end
    if not value:match("^%a[%a' %-]*$") then return nil end
    return (value:lower():gsub("(%a)([%w_']*)", function(a, b) return a:upper() .. b end))
end

local function validDob(dob)
    if type(dob) ~= 'string' then return false end
    local y, m, d = dob:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    if not y then return false end
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    local t = os.time({ year = y, month = m, day = d, hour = 12 })
    if not t or os.date('%Y-%m-%d', t) ~= dob then return false end
    local now = os.date('*t')
    local age = now.year - y
    if now.month < m or (now.month == m and now.day < d) then age = age - 1 end
    return age >= Config.Creator.minAge and age <= Config.Creator.maxAge
end

lib.callback.register('alpha_multichar:create', function(src, data)
    if activeChar[src] or rateLimited(src, 3000) then return { ok = false, error = 'busy' } end
    if type(data) ~= 'table' then return { ok = false, error = 'failed' } end

    local first, last = cleanName(data.firstname), cleanName(data.lastname)
    if not first or not last then return { ok = false, error = 'invalid_name' } end
    if not validDob(data.birthdate) then return { ok = false, error = 'invalid_dob' } end
    local gender = tonumber(data.gender)
    if gender ~= 0 and gender ~= 1 then return { ok = false, error = 'invalid_gender' } end

    local nationalityOk = false
    for _, n in ipairs(Config.Nationalities) do
        if n == data.nationality then nationalityOk = true break end
    end
    if not nationalityOk then return { ok = false, error = 'invalid_nationality' } end

    -- Slot limit + first free cid
    local l2, l1 = licenses(src)
    local rows = MySQL.query.await('SELECT cid FROM players WHERE license = ? OR license = ?', { l2, l1 }) or {}
    local max = maxCharacters(src)
    if #rows >= max then return { ok = false, error = 'limit' } end
    local used = {}
    for _, r in ipairs(rows) do used[tonumber(r.cid) or 0] = true end
    local cid = 1
    while used[cid] do cid = cid + 1 end

    SetPlayerRoutingBucket(src, 0)
    local success = exports.qbx_core:Login(src, nil, {
        charinfo = {
            firstname = first,
            lastname = last,
            birthdate = data.birthdate,
            gender = gender,
            nationality = data.nationality,
            cid = cid,
        },
    })
    if not success then
        SetPlayerRoutingBucket(src, Config.SelectionBucketBase + src)
        return { ok = false, error = 'failed' }
    end

    local qbxPlayer = exports.qbx_core:GetPlayer(src)
    local citizenid = qbxPlayer and qbxPlayer.PlayerData and qbxPlayer.PlayerData.citizenid

    -- Give starting items if starterItems are configured in qbx_core
    pcall(function()
        local sharedConfig = exports.qbx_core and exports.qbx_core.GetCoreObject and exports.qbx_core:GetCoreObject()
        local starterItems = sharedConfig and sharedConfig.Shared and sharedConfig.Shared.StarterItems
        if not starterItems and package.loaded['config.shared'] then
            starterItems = package.loaded['config.shared'].starterItems
        end
        if starterItems and GetResourceState('ox_inventory') == 'started' then
            CreateThread(function()
                local retries = 0
                while not exports.ox_inventory:GetInventory(src) and retries < 40 do
                    Wait(100)
                    retries = retries + 1
                end
                for i = 1, #starterItems do
                    local it = starterItems[i]
                    if it.metadata and type(it.metadata) == 'function' then
                        pcall(function() exports.ox_inventory:AddItem(src, it.name, it.amount, it.metadata(src)) end)
                    else
                        pcall(function() exports.ox_inventory:AddItem(src, it.name, it.amount, it.metadata) end)
                    end
                end
            end)
        end
    end)

    activeChar[src] = citizenid or true
    local spawn = resolveSpawn(citizenid, true, false)
    lastKnown[src] = vec3(spawn.x, spawn.y, spawn.z)
    return { ok = true, spawn = spawn }
end)

-- ─── Delete ─────────────────────────────────────────────────────────────────

lib.callback.register('alpha_multichar:delete', function(src, citizenid)
    if not Config.AllowDelete or activeChar[src] or rateLimited(src, 2000) then return { ok = false } end
    if not ownsCharacter(src, citizenid) then return { ok = false } end
    exports.qbx_core:DeleteCharacter(citizenid)
    print(('[alpha_multichar] %s (%d) deleted character %s'):format(GetPlayerName(src) or '?', src, citizenid))
    return { ok = true }
end)

-- ─── Position saving ────────────────────────────────────────────────────────

CreateThread(function()
    while true do
        Wait(Config.SaveInterval * 1000)
        for src, citizenid in pairs(activeChar) do
            if type(citizenid) == 'string' then savePosition(src, citizenid, false) end
        end
    end
end)

-- Logout to character select (qbx_core fires this before it clears the player).
AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    local citizenid = activeChar[src]
    if type(citizenid) == 'string' then savePosition(src, citizenid, true) end
    activeChar[src] = nil
    lastKnown[src] = nil
end)

AddEventHandler('playerDropped', function()
    local src = source
    local citizenid = activeChar[src]
    if type(citizenid) == 'string' then savePosition(src, citizenid, true) end
    activeChar[src], lastKnown[src], lastAction[src] = nil, nil, nil
end)

-- After a resource restart, re-learn who is already playing.
AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        local player = exports.qbx_core:GetPlayer(src)
        if player and player.PlayerData then
            activeChar[src] = player.PlayerData.citizenid
        end
    end
end)

-- Admin test helper: /alpha_savepos [id] saves and prints the stored position.
RegisterCommand('alpha_savepos', function(src, args)
    local target = tonumber(args[1]) or src
    local citizenid = activeChar[target]
    if type(citizenid) ~= 'string' then return print('[alpha_multichar] player is not on a character') end
    savePosition(target, citizenid, true)
    Wait(300)
    print(('[alpha_multichar] saved position for %s: %s'):format(citizenid, tostring(getLastLocation(citizenid))))
end, true)

-- Admin command: open character selection for a player or yourself
RegisterCommand('alpha_multichar', function(src, args)
    local target = tonumber(args[1]) or src
    if target and target > 0 then
        activeChar[target] = nil
        TriggerClientEvent('alpha_multichar:client:openSelection', target)
    end
end, true)
