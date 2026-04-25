# Deadlock Air-Strafe Indicator

A Deadlock (Source 2) HUD mod that displays a real-time angle indicator to help
players optimise their air-strafe inputs.

## What it shows

While you are airborne with meaningful movement input the mod renders a small
panel above your crosshair area containing:

| Element | Description |
|---------|-------------|
| **Semicircular arc** | Represents the 0–180° range of possible angles between your wish direction (movement input rotated by view yaw) and your velocity vector. The **80–90° band** is highlighted in green as the acceleration sweet spot. |
| **Needle / dot** | Tracks your current angle in real time. |
| **Status label** | `ACCELERATING` (green) · `NOT ACCELERATING` (grey) · `DECELERATING` (red) |

The panel is hidden whenever you are grounded or have no movement input.

## The maths

```
velocity_2d = (vel_x, vel_y)                        -- ignore Z

-- rotate raw input by view yaw
wish_x = input_x * cos(yaw) - input_y * sin(yaw)
wish_y = input_x * sin(yaw) + input_y * cos(yaw)

dot   = normalize(velocity_2d) · normalize(wish_dir)
angle = acos(clamp(dot, -1, 1)) * (180 / π)

-- zones
 0–80°   → NOT ACCELERATING
80–90°   → ACCELERATING  (sweet spot)
90–180°  → DECELERATING
```

## File layout

```
content/citadel_addons/airstrafe_hud/        ← repo root maps here
├── scripts/
│   └── vscripts/
│       └── air_strafe_hud.lua               ← VScript; runs every tick
├── panorama/
│   ├── layout/
│   │   └── hud/
│   │       └── air_strafe_indicator.xml     ← Panorama panel layout
│   ├── scripts/
│   │   └── hud/
│   │       └── air_strafe_indicator.js      ← Panorama JS; draws arc + needle
│   └── styles/
│       └── hud/
│           └── air_strafe_indicator.css     ← Panel styles
└── README.md
```

## Build requirements

| Requirement | Notes |
|-------------|-------|
| **Deadlock Content SDK (CSDK) 12+** | Available via Steam → Library → Tools → "Deadlock - Content SDK" |
| **`bin_server` mode for Panorama compilation** | Panorama `.xml` / `.js` / `.css` files must be compiled with the SDK's `resourcecompiler` in server mode before packing. Command: `resourcecompiler -i panorama/layout/hud/air_strafe_indicator.xml` (and similarly for the `.css`) |
| **VPK packing tool** | Use `vpk.exe` (ships with the game) or the SDK's asset browser to pack the addon directory into a distributable `.vpk`. |

## Installation

### Development (unpacked)

1. Clone or copy the repo into:
   ```
   <Deadlock install>/game/citadel/addons/airstrafe_hud/
   ```
2. Launch Deadlock with `-dev` and the addon will load automatically.
3. To reload VScript without restarting: `script_reload air_strafe_hud` in the
   developer console.

### Packed VPK

1. From the repo root run:
   ```bash
   # Compile Panorama assets
   <sdk>/bin/resourcecompiler \
       -i panorama/layout/hud/air_strafe_indicator.xml \
       -i panorama/styles/hud/air_strafe_indicator.css

   # Pack everything into a VPK
   <game>/bin/vpk.exe -c content/citadel_addons/airstrafe_hud airstrafe_hud.vpk
   ```
2. Copy `airstrafe_hud.vpk` into `<Deadlock install>/game/citadel/addons/`.
3. Start Deadlock — the addon loads automatically.

## Known limitations / TODO

Several VScript API calls are marked with `-- TODO: verify API` in
`air_strafe_hud.lua` because Deadlock's VScript surface is not fully
documented publicly.  These are the calls most likely to need adjustment
when tested against the live runtime:

* `Entities:GetLocalPlayer()` — may be `Players:GetLocalPlayer()` or similar.
* `player:GetFlags()` — used to read `FL_ONGROUND`; an `IsOnGround()` helper
  may exist directly on the player entity.
* Button state reads (`IN_FORWARD`, `IN_BACK`, `IN_MOVELEFT`, `IN_MOVERIGHT`)
  and the optional `GetAnalogInput()` — button mask names mirror CS2/HL2 but
  may differ.
* `player:GetAngles()` — may be `player:EyeAngles()` for the view angles.
* `player:GetVelocity()` — should be standard but return type (Vector vs table)
  may vary.
* `ListenToGameEvent("client_tick", …)` — the fallback tick mechanism; a
  proper `SetThink` on `thisEntity` is preferred if available client-side.

## Licence

MIT — do whatever you like with it.
