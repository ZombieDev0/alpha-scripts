# alpha_interact

Unified Radial Player Menu & Contextual World Interaction System for FiveM (Qbox & Standalone).

---

## 🌟 Overview

### Part A: Radial Player Menu
- **Hold-to-Open**: Hold a key (default `L`, configurable) or controller equivalent (default `PAD_L3`) to display a circular wheel of dark segments separated by clean visual gaps.
- **Center Circle**: Shows the active key glyph (`L`).
- **Dual Input Selection**: Smoothly select slices with either the mouse cursor or by pushing the **left analog stick** toward a segment.
- **Selection Highlight**: The targeted segment brightens with a glowing cyan border and crisp typography.
- **Bottom-Center Pill**: Guidance pill displaying *"Choose an action"* and *"Push the left stick toward one"*.
- **Default Segments**: Chat, Phone, Inventory, Emotes, Dev Tools (admin only).
- **Public API**: `exports.alpha_interact:AddWheelItem(data)`.

### Part B: Contextual World Interactions
- **Look-at Detection**: Look at an object, vehicle, ped, or property; a small rounded-square icon with a white label appears next to it in screen space (e.g. `[E]` *"Tie the rope to it"* or *"Toggle Vehicle Doors"*). Press ONE key to execute it.
- **Action State Bottom-Center Dark Pill**: When holding an item or performing an action, display a dark glass pill with a title (e.g. *"Holding a rope end"*) and key hints (`[E]` *"Tie it where you look"*, `[F1]` *"Put it down"*).
- **Target Integration**: Integrates directly with `ox_target` and custom raycasts.
- **Public API**: `exports.alpha_interact:AddAction(...)`, `RemoveAction(...)`, `ShowHint(...)`, and `HideHint()`.

---

## 📁 Installation

1. Place `alpha_interact` inside your server's resources directory:
   ```
   resources/[standalone]/alpha_interact
   ```
2. In your `server.cfg`, start the resource after `ox_lib` and `qbx_core`:
   ```cfg
   ensure ox_lib
   ensure qbx_core
   ensure alpha_interact # (or ensure [standalone])
   ```

---

## ⚙️ Configuration (`config.lua`)

```lua
Config.RadialKey = 'L'
Config.RadialPad = 'PAD_L3'
Config.RadialKeyGlyph = 'L'
Config.StickDeadzone = 0.35

Config.WheelItems = {
    { id = 'chat', label = 'Chat', icon = 'chat', type = 'client', event = 'chat:toggle' },
    { id = 'phone', label = 'Phone', icon = 'phone', type = 'command', command = 'phone' },
    { id = 'inventory', label = 'Inventory', icon = 'inventory', type = 'command', command = 'inventory' },
    { id = 'emotes', label = 'Emotes', icon = 'emotes', type = 'command', command = 'emotemenu' },
    { id = 'devtools', label = 'Dev Tools', icon = 'tools', adminOnly = true, type = 'client', event = 'alpha_interact:client:openDevTools' },
}

Config.DefaultInteractControl = 38 -- INPUT_CONTEXT / E
Config.DefaultInteractKeyName = 'E'
Config.MaxInteractionDistance = 3.2
```

---

## 🔌 Public Export API

### 1. Add Radial Wheel Item
```lua
exports.alpha_interact:AddWheelItem({
    id = 'custom_mechanic',
    label = 'Repair Kit',
    icon = 'tools',
    type = 'client',
    event = 'mechanic:client:repairVehicle',
    args = {}
})
```

### 2. Add World Interaction Action
```lua
-- Add action to all vehicles
exports.alpha_interact:AddAction('vehicle', {
    id = 'tie_rope',
    label = 'Tie the rope to it',
    key = 'E',
    distance = 2.5,
    onSelect = function(entity, coords)
        print('Rope tied to vehicle:', entity)
    end
})

-- Add action to a specific model hash or entity
exports.alpha_interact:AddAction(GetHashKey('prop_atm_01'), {
    id = 'atm_withdraw',
    label = 'Use ATM',
    key = 'E',
    distance = 1.8,
    event = 'banking:client:openATM'
})
```

### 3. Remove World Action
```lua
exports.alpha_interact:RemoveAction('tie_rope')
```

### 4. Show / Hide Action State Pill
```lua
-- Show contextual pill when holding an item or during an action
exports.alpha_interact:ShowHint({
    title = 'Holding a rope end',
    hints = {
        { key = 'E', label = 'Tie it where you look' },
        { key = 'F1', label = 'Put it down' },
        { key = 'X', label = 'Cancel' }
    }
})

-- Hide the pill when done
exports.alpha_interact:HideHint()
```

---

## 🧪 Testing Procedure

1. **Radial Player Menu**:
   - Hold `[L]` on your keyboard or `[L3]` on a gamepad controller.
   - Observe the circular dark segments with clean gaps, the center circle displaying `L`, and the bottom-center pill: *"Choose an action"*.
   - Push your controller's left stick in different directions or hover your mouse; observe the targeted segment brightening with glowing cyan borders.
   - Release `[L]`; confirm the selected option activates (e.g. Chat, Emotes, Inventory, Phone).
2. **Contextual World Target**:
   - Walk up to any vehicle and look directly at it within 3 meters.
   - Observe the small rounded-square icon `[E]` and white label *"Toggle Vehicle Doors"* projected directly in front of the car.
   - Press `[E]` to toggle the door locks.
3. **Action State Pill**:
   - In F8 console, type `testhint`.
   - Observe the bottom-center dark pill appearing with *"Holding a rope end"* and key badges `[E]`, `[F1]`, `[X]`.
   - Type `closehint` in F8 to dismiss it.

