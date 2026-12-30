# alpha_hud

Whip-style HUD for **Qbox (qbx_core)**:
- Rounded dark minimap frame with an orbiting **N** marker
- Five status rings under it: voice, health, armor, hunger, thirst
- Round speedometer (RPM dial, redline, speed, gear, warning icons) in vehicles
- Small fuel gauge next to the speedometer

Requires `qbx_core`. Optional: `pma-voice` (voice ring range), `ox_fuel` or any script that sets `Entity(vehicle).state.fuel`.

## Install

1. Put `alpha_hud` in `resources` and add `ensure alpha_hud` after `qbx_core` in `server.cfg`.
2. Stop any other HUD resource (qbx_hud, ps-hud, etc.) so they don't draw over each other.
3. Optional: add `Barlow-Bold.woff2` and `Barlow-ExtraBold.woff2` to `html/fonts/` for the exact look.

## Align the minimap (do this first)

The game minimap is square, so the HUD draws a thick dark rounded frame over its edges to give it rounded corners. The frame has to line up with the minimap.

1. In game, run `/alpha_hudframe`. A pink dashed outline shows where the frame sits.
2. If the minimap sits outside the outline, adjust `Config.Minimap.offsetX / offsetY` in `config.lua` (positive `offsetY` raises it, flip the sign if yours moves down), then restart the resource.
3. Still off by a bit? Set `Config.Minimap.frame = { x, y, w, h }` (screen fractions, 0 to 1) manually.

The default GTA minimap is not dark. For a dark map like the screenshot, add a dark minimap style resource.

## Config

`config.lua` controls units (`mph` / `kmh`), scale, which elements show, hiding armor when empty, the RPM dial scale and redline, and the engine warning level.

## Exports

```lua
exports.alpha_hud:SetVisible(false)   -- hide or show the whole HUD
exports.alpha_hud:SetSeatbelt(true)   -- lights the seatbelt icon
```

## Data sources

- Health and armor: the player ped.
- Hunger and thirst: `PlayerData.metadata.hunger` / `.thirst` from qbx_core.
- Voice ring: `LocalPlayer.state.proximity` (pma-voice) and `NetworkIsPlayerTalking`.
- Fuel: `Entity(vehicle).state.fuel`, falling back to `GetVehicleFuelLevel`.

## Check these on your server

I could not run this in-game. Verify:
- The minimap alignment above. This is the part most likely to need tuning.
- `exports.qbx_core:GetPlayerData()` returns `metadata.hunger` and `metadata.thirst` (renamed on some forks).
- The default health and armor bars next to the radar are hidden. If they still show, tell me your game build.
- The warning icons: triangle = low engine health, seatbelt = set through the export, headlights, door lock.
