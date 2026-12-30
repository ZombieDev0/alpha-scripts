Config = {}

Config.Units = 'kmh'            -- 'mph' | 'kmh'
Config.Scale = 1.0              -- size of speedometer and fuel gauge (0.7 to 1.5)

-- Turn individual elements on or off.
Config.Show = {
    minimap = true,
    voice = true,
    health = true,
    armor = true,
    hunger = true,
    thirst = true,
    speedometer = true,
    fuel = true,
}

-- Hide a ring when it is empty (armor) or full (hunger/thirst/etc.).
Config.HideWhenEmpty = { armor = true }
Config.HideWhenFull = {}        -- e.g. { hunger = true, thirst = true }
Config.LowThreshold = 20        -- rings turn red at or below this percent

-- Speedometer dial. The dial shows RPM * RpmScale, so 4 means a 0-4 dial.
Config.RpmScale = 4
Config.RedlineStart = 3.4       -- where the red zone starts on the dial
Config.EngineWarning = 400.0    -- engine health (0-1000) below this lights the warning triangle

-- Voice ring: pma-voice proximity distance that fills the ring completely.
Config.VoiceMaxRange = 6.0

-- Minimap placement. Positive offsetY raises the minimap so the rings fit under it.
-- If it moves the wrong way on your setup, flip the sign.
-- Use /alpha_hudframe to show a pink outline of where the frame is drawn.
Config.Minimap = {
    offsetX = 0.0,
    offsetY = 0.075,
    -- Optional manual frame in screen fractions, if auto-alignment is off:
    -- frame = { x = 0.02, y = 0.70, w = 0.14, h = 0.18 },
    frame = nil,
}

-- Default GTA HUD pieces to hide (cash, vehicle name, area, street, class).
Config.HideComponents = { 3, 4, 6, 7, 8, 9 }
