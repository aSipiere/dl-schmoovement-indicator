-- air_strafe_hud.lua
-- Deadlock air strafe zone indicator
-- Server-side VScript; local servers and jump maps only.
--
-- Attach this script to a logic_script entity in your map, or place it in
-- scripts/vscripts/ inside the addon and reference it via addon_game_mode.lua.
-- Each tick it reads the listen-server host's movement state and draws a
-- fixed-position screen overlay showing the current strafe angle and zone.

local TICK_INTERVAL = 1 / 64   -- match 64 Hz server tick rate

-- ── Button mask constants ────────────────────────────────────────────────────
-- Classic Source button bit-masks. Deadlock may rename or revalue these.
-- TODO: verify exact IN_* values against Deadlock's InputBitMask_t / PlayerButtons enum
local IN_FORWARD   = 8
local IN_BACK      = 16
local IN_MOVELEFT  = 512
local IN_MOVERIGHT = 1024

-- ── Helpers ──────────────────────────────────────────────────────────────────

-- Map pressed movement buttons to a unit analog input vector.
-- Returns (ix, iy) where ix is the forward/back axis and iy is the strafe axis,
-- matching the Source engine's move-input convention before yaw rotation.
local function ButtonsToAnalogInput(buttons)
    local ix = 0
    local iy = 0
    if buttons & IN_FORWARD   ~= 0 then ix = ix + 1 end
    if buttons & IN_BACK      ~= 0 then ix = ix - 1 end
    if buttons & IN_MOVERIGHT ~= 0 then iy = iy + 1 end
    if buttons & IN_MOVELEFT  ~= 0 then iy = iy - 1 end
    return ix, iy
end

local function ZoneLabel(angle)
    if angle >= 80 and angle <= 90 then
        return "ACCELERATING"
    elseif angle > 90 then
        return "DECELERATING"
    else
        return "NOT ACCELERATING"
    end
end

-- ── Per-tick think ───────────────────────────────────────────────────────────

local function Think()
    -- TODO: verify API — on a listen server GetLocalPlayer() returns the host.
    -- For dedicated servers use PlayerInstanceFromIndex(1) or iterate all players.
    local player = Entities:GetLocalPlayer()
    if not player or not player:IsValid() then
        return TICK_INTERVAL
    end

    -- Skip while grounded.
    -- TODO: verify API — IsOnGround() is standard in most Source 2 VScript bindings;
    -- alternative: (player:GetFlags() & FL_ONGROUND) ~= 0
    if player:IsOnGround() then
        return TICK_INTERVAL
    end

    -- Read movement buttons and derive analog input direction.
    -- TODO: verify API — GetButtonMask() may be GetButtons() or GetButtonHeld() in Deadlock
    local buttons   = player:GetButtonMask()
    local ix, iy    = ButtonsToAnalogInput(buttons)
    local input_mag = math.sqrt(ix * ix + iy * iy)
    if input_mag < 0.1 then
        return TICK_INTERVAL
    end

    -- 2-D velocity (ignore Z).
    -- TODO: verify API — GetVelocity() returns a Vector in most Source 2 bindings
    local vel       = player:GetVelocity()
    local vel_x     = vel.x
    local vel_y     = vel.y
    local speed_2d  = math.sqrt(vel_x * vel_x + vel_y * vel_y)
    if speed_2d < 1.0 then
        return TICK_INTERVAL
    end

    -- View yaw.
    -- TODO: verify API — EyeAngles() returns a QAngle; .y is yaw in degrees
    local angles = player:EyeAngles()
    local yaw    = math.rad(angles.y)

    -- Rotate raw input by view yaw to get wish direction in world space.
    local wish_x = ix * math.cos(yaw) - iy * math.sin(yaw)
    local wish_y = ix * math.sin(yaw) + iy * math.cos(yaw)
    local wish_mag = math.sqrt(wish_x * wish_x + wish_y * wish_y)
    -- wish_mag is always ≥ 0.1 here (guarded above), but normalise cleanly.
    wish_x = wish_x / wish_mag
    wish_y = wish_y / wish_mag

    -- Normalised velocity.
    local vel_nx = vel_x / speed_2d
    local vel_ny = vel_y / speed_2d

    -- Angle between wish direction and velocity vector.
    local dot   = math.max(-1.0, math.min(1.0, vel_nx * wish_x + vel_ny * wish_y))
    local angle = math.acos(dot) * (180.0 / math.pi)

    local zone = ZoneLabel(angle)

    -- ── Draw overlay ─────────────────────────────────────────────────────────
    -- Screen-space coordinates are normalised (0–1). Place near top-left,
    -- clear of the crosshair, similar to cl_showpos position.
    --
    -- TODO: verify API — DebugOverlayScreenText expected signature:
    --   DebugOverlayScreenText(norm_x, norm_y, z_offset, text, r, g, b, a, duration)
    -- Alternatives seen in other Source 2 titles: DebugDrawScreenText, Overlay_DrawText.
    local line1 = string.format("Strafe angle : %.1f deg", angle)
    local line2 = string.format("Zone         : %s", zone)
    local duration = TICK_INTERVAL * 2   -- keep visible until the next frame

    DebugOverlayScreenText(0.02, 0.08, 0, line1, 255, 220, 0, 255, duration)
    DebugOverlayScreenText(0.02, 0.10, 0, line2, 255, 220, 0, 255, duration)

    return TICK_INTERVAL
end

-- ── Entry point ──────────────────────────────────────────────────────────────
-- thisEntity is the logic_script (or game-rules entity) this script runs on.
-- TODO: verify API — SetContextThink is standard Source 2 VScript;
-- third argument is initial delay (0 = start immediately).
thisEntity:SetContextThink("AirStrafeHUDThink", Think, 0)
