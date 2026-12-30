# alpha_multichar

Modern cinematic character select for **Qbox (qbx_core)** with seamless **last-location spawning**, controller/keyboard navigation, and server-side validation.

---

## Features

- **Cinematic Scene**: Configurable rooftop camera scene overlooking the Los Santos skyline at sunset (`20:30`, `EXTRASUNNY`), with the selected character ped standing in the frame playing an idle scenario.
- **Modern Minimal UI (Bottom-Left)**:
  - Large bold character name tabs. Active character is pure white; inactive slots are muted.
  - Action bar directly under selected character: white rounded **PLAY** button with SVG icon, uppercase **"LAST PLAYED JUST NOW"** (or relative time) badge, and **DELETE** button with confirm dialog.
  - When "+ New" is selected, dynamically switches to a bright **"+ CREATE CHARACTER"** button.
  - Controller & Keyboard hints (D-pad / Arrows to choose, [A] / [Enter] to play, [Del] to delete).
- **Standalone Browser Preview**: Open `html/index.html` in Chrome, Edge, or Firefox to test and inspect the full UI, animations, modals, and design without even launching FiveM.
- **Last Location Spawning**:
  - Automatically loads and saves character coordinates, heading, and state on server.
  - Periodic movement tracker, disconnect/drop hook, and logout hook.
  - Spawns at hospital if character died before logging out.
  - Ground collision stream safety check with fallback.
- **Full Qbox Framework Integration**:
  - Automatically fires `QBCore:Server:OnPlayerLoaded` and `QBCore:Client:OnPlayerLoaded` to initialize `illenium-appearance`, `ox_inventory`, and all Qbox job/hud scripts.
  - Grants starter items on first character creation.

---

## Installation

1. Ensure the resource folder is in your `resources/[alpha]/alpha_multichar` directory.
2. In `server.cfg`, make sure `ensure [alpha]` (or `ensure alpha_multichar`) is loaded after `qbx_core`, `ox_lib`, and `oxmysql`.
3. In `qbx_core/config/client.lua`, set:
   ```lua
   characters = {
       useExternalCharacters = true, -- Disables Qbox built-in ox_lib context menu
   ```
4. No extra SQL table required — seamlessly works with standard Qbox `players` and `playerskins` tables!

---

## In-Game Admin & Testing Commands

| Command | Usage | Description |
|---|---|---|
| `/multichar` | Client | Immediately open the character select screen in-game for testing |
| `/alpha_multichar [id]` | Server / Admin | Force open character selection for a player or yourself |
| `/alpha_scenepos` | Client / Admin | Prints and copies your current standing coords as a `vec4(...)` for `Config.Scene.ped` |
| `/alpha_savepos [id]` | Server / Admin | Forces an immediate position save and prints the database record |

---

## Controls

| Action | Keyboard | Gamepad / Controller |
|---|---|---|
| **Choose Slot** | `←` / `→` (Arrow Keys) or Mouse Click | D-Pad Left / Right |
| **Play / Select** | `Enter` or Click Play | `A` Button |
| **Create New** | `Enter` on "+ New" or Click | `A` Button |
| **Delete** | `Del` Key or Click Trash Icon | `X` Button / Mouse |
| **Back / Cancel** | `Escape` | `B` Button |
