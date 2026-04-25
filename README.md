# Air Strafe HUD — Deadlock VScript Mod

A server-side Lua VScript mod for Deadlock (Source 2) that draws a real-time
air-strafe indicator on screen while you are airborne and pressing a movement
key. Intended for use on local servers and custom jump maps.

---

## What it shows

| Field | Description |
|---|---|
| **Strafe angle** | Angle (°) between your wish direction and 2-D velocity vector |
| **Zone** | `ACCELERATING` (80–90°) · `NOT ACCELERATING` (0–80°) · `DECELERATING` (90–180°) |

The overlay is hidden while you are on the ground or have no movement input.

---

## How it works

Each tick the script:

1. Gets the listen-server host player and skips if they are grounded.
2. Reads movement buttons (W/A/S/D) and converts them to an analog input vector.
3. Rotates the input vector by the player's view yaw to get the wish direction
   in world space.
4. Computes the angle between the normalised wish direction and the normalised
   2-D velocity (XY plane only; Z is ignored).
5. Classifies the angle into one of the three zones.
6. Calls `DebugOverlayScreenText` to render two lines of text at a fixed
   normalised screen position (top-left, similar to `cl_showpos`).

---

## Limitations

- **Local servers and jump maps only.** The mod uses server-side debug overlay
  rendering, which is not available in Valve matchmaking sessions.
- **Listen-server host only.** The current implementation reads and renders for
  the listen-server host player. It does not produce per-client overlays for
  other players on the same server.
- **Keyboard input only.** Movement input is derived from digital button masks
  (W/A/S/D), not true analog stick values, so controller strafe-input magnitude
  is not reflected accurately.
- **API surface is partially undocumented.** Several VScript function names are
  best-effort matches against the Source 2 runtime. Lines marked
  `-- TODO: verify API` must be confirmed against the actual Deadlock VScript
  API before shipping.

---

## Requirements

- **Deadlock** (Steam App ID 1422450)
- **Citadel SDK 12 (CSDK 12)** — required to compile and package the addon VPK

---

## Installation

### From source (CSDK 12)

1. Clone or download this repository.
2. Copy the contents into your addon content directory:
   ```
   <deadlock_root>/content/citadel_addons/airstrafe_hud/
   ```
   The directory should contain `addoninfo.txt` and `scripts/`.
3. Open the **Citadel SDK 12** Asset Browser and use
   **Tools → Build Addon VPK** (or run `resourcecompiler -game citadel -addon airstrafe_hud`)
   to compile the addon into a VPK.
4. Place the resulting `airstrafe_hud.vpk` in:
   ```
   <deadlock_root>/game/citadel/addons/
   ```

### Attaching the script to a map

In Hammer, add a `logic_script` entity to your jump map and set its
`vscripts` keyvalue to `air_strafe_hud`. The HUD will activate automatically
when the map loads.

Alternatively, reference the script from an existing `addon_game_mode.lua`
entry-point file by adding:

```lua
require("air_strafe_hud")
-- or: doInclude("air_strafe_hud.lua")
```

---

## File structure

```
/ (content/citadel_addons/airstrafe_hud/)
├── addoninfo.txt
├── README.md
└── scripts/
    └── vscripts/
        └── air_strafe_hud.lua   ← main logic
```

---

## Zone reference

```
velocity direction
      ↑
      │  0°
      │
      │<───── wish dir here → NOT ACCELERATING (0–80°)
      │
─────80°
      │<───── wish dir here → ACCELERATING     (80–90°)
─────90°──── (perpendicular)
      │<───── wish dir here → DECELERATING     (90–180°)
      │
     180°
```
