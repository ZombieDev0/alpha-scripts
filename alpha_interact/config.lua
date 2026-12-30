Config = {}

-- =============================================================================
-- Part A: Radial Player Menu Configuration
-- =============================================================================

-- Default keyboard key (Hold to open)
Config.RadialKey = 'L'

-- Default controller button equivalent (FiveM parameter ID)
Config.RadialPad = 'PAD_L3'

-- Center circle key glyph label displayed in UI
Config.RadialKeyGlyph = 'L'

-- Left analog stick deadzone (0.0 to 1.0)
Config.StickDeadzone = 0.35

-- Bottom-center pill guidance messages
Config.RadialPillTitle = 'Choose an action'
Config.RadialPillSubtitle = 'Push the left stick toward one or hover with mouse'

-- Default Wheel Segments
Config.WheelItems = {
    {
        id = 'chat',
        label = 'Chat',
        icon = 'chat',
        type = 'client',
        event = 'chat:toggle',
    },
    {
        id = 'phone',
        label = 'Phone',
        icon = 'phone',
        type = 'command',
        command = 'phone',
    },
    {
        id = 'inventory',
        label = 'Inventory',
        icon = 'inventory',
        type = 'command',
        command = 'inventory',
    },
    {
        id = 'emotes',
        label = 'Emotes',
        icon = 'emotes',
        type = 'command',
        command = 'emotemenu',
    },
    {
        id = 'devtools',
        label = 'Dev Tools',
        icon = 'tools',
        adminOnly = true, -- Checked securely on server
        type = 'client',
        event = 'alpha_interact:client:openDevTools',
    }
}

-- =============================================================================
-- Part B: World Contextual Interactions Configuration
-- =============================================================================

-- Primary interaction key (GTA Control Index: 38 is INPUT_CONTEXT / E)
Config.DefaultInteractControl = 38
Config.DefaultInteractKeyName = 'E'

-- Maximum raycast detection distance in meters
Config.MaxInteractionDistance = 3.2

-- Raycasting refresh rate when looking for interactables (in ms)
Config.RaycastInterval = 100

-- Auto-integrate with ox_target options if ox_target is started
Config.HookOxTarget = true

-- Visual Styling
Config.Colors = {
    accent = '#38bdf8',         -- Sky blue selection highlight
    glassDark = '#0b0f17',      -- Deep slate background
    borderLight = 'rgba(255, 255, 255, 0.12)',
    textPrimary = '#f8fafc',
    textSecondary = '#94a3b8'
}

