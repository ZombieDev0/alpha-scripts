Config = {}

-- ─── Characters ─────────────────────────────────────────────────────────────
Config.MaxCharacters = 3
-- Per-license override, e.g. { ['license2:abc123'] = 5 }
Config.MaxCharactersByLicense = {}
Config.AllowDelete = true

-- Column in the `players` table used for "LAST PLAYED". If your table has
-- `last_logged_out`, you can switch to it. `last_updated` exists on most setups.
Config.LastPlayedColumn = 'last_logged_out'

Config.MaleModel = 'mp_m_freemode_01'
Config.FemaleModel = 'mp_f_freemode_01'

-- ─── Spawn ──────────────────────────────────────────────────────────────────
Config.UseLastLocation = true                         -- false = always DefaultSpawn
Config.DefaultSpawn = vec4(-540.58, -212.02, 37.65, 208.84)
Config.NewCharacterSpawn = vec4(-540.58, -212.02, 37.65, 208.84)

-- Dead when they left? Send them to the hospital instead of their body.
Config.RespawnIfDead = true
Config.HospitalSpawn = vec4(298.6, -584.4, 43.26, 70.0)

-- Spawn points that redirect the player elsewhere (jail, active heist, etc.)
-- { coords = vec3(x, y, z), radius = 50.0, fallback = vec4(x, y, z, h) }
Config.RedirectZones = {}

-- If no ground is found under the saved position, use DefaultSpawn.
Config.FallbackIfNoGround = true
Config.MinValidZ = -150.0
Config.CollisionTimeout = 8000                         -- ms to wait for map collision

-- ─── Position saving ────────────────────────────────────────────────────────
Config.SaveInterval = 60                               -- seconds. Only saves if the player moved.
Config.MinMoveToSave = 1.0                             -- meters

-- ─── Scene ──────────────────────────────────────────────────────────────────
-- Use /alpha_scenepos (admin) to copy your current spot as a vec4.
-- Coordinates are what GetEntityCoords returns while standing there.
Config.Scene = {
    ped = vec4(-1469.99, -524.83, 72.44, 221.23),         -- Galileo Observatory skyline rooftop
    scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
    scenarioFemale = 'WORLD_HUMAN_STAND_IMPATIENT',
    hour = 20,
    minute = 30,
    weather = 'EXTRASUNNY',
    cam = {
        side = -0.35,        -- camera offset from the ped (right/left)
        distance = 2.6,      -- camera offset in front of the ped
        height = 0.55,       -- camera height above the ped's feet
        lookSide = 0.55,     -- point the camera this far to the ped's side (moves ped left in frame)
        lookHeight = 0.55,
        fov = 38.0,
        dof = false,         -- depth of field blur (true = blurred background)
    },
}

Config.SelectionBucketBase = 5000                      -- players are hidden from each other while choosing

-- ─── Creator ────────────────────────────────────────────────────────────────
Config.Creator = {
    minAge = 18,
    maxAge = 90,
    nameMin = 2,
    nameMax = 20,
}
Config.Nationalities = {
    'American', 'British', 'Canadian', 'Mexican', 'Brazilian', 'French', 'German',
    'Italian', 'Spanish', 'Dutch', 'Polish', 'Russian', 'Ukrainian', 'Turkish',
    'Jordanian', 'Lebanese', 'Egyptian', 'Saudi', 'Emirati', 'Moroccan',
    'Indian', 'Pakistani', 'Chinese', 'Japanese', 'Korean', 'Filipino',
    'Australian', 'Nigerian', 'South African', 'Other',
}

-- Appearance resource used for the preview ped and the new character creator.
Config.AppearanceResource = 'illenium-appearance'
-- Event fired for a new character once they spawn (illenium-appearance QB-compat event).
Config.CreatorEvent = 'qb-clothes:client:CreateFirstCharacter'
