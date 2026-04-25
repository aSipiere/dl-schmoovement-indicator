-- air_strafe_hud.lua
-- Runs client-side each tick. Computes the angle between the player's
-- wish direction (input rotated by view yaw) and their 2-D velocity,
-- then pushes the result to the Panorama HUD panel via a custom event.
--
-- Any call marked "-- TODO: verify API" may need adjustment once tested
-- against the actual Deadlock runtime.

local PANEL_ID        = "AirStrafeIndicator"
local INPUT_THRESHOLD = 0.1   -- ignore micro-stick drift
local PI              = math.pi
local DEG             = 180.0 / PI

-- ────────────────────────────────────────────────────────────────────────────
-- Helpers
-- ────────────────────────────────────────────────────────────────────────────

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function len2d(x, y)
    return math.sqrt(x * x + y * y)
end

-- ────────────────────────────────────────────────────────────────────────────
-- Per-tick update
-- ────────────────────────────────────────────────────────────────────────────

local function tick()
    -- 1. Grab local player ------------------------------------------------
    local player = Entities:GetLocalPlayer()  -- TODO: verify API
    if not player then return end

    -- 2. Bail if grounded -------------------------------------------------
    --    MoveType 2 = MOVETYPE_WALK (grounded); airborne when type != 2.
    --    Alternatively use player:IsOnGround() if available.
    local flags = player:GetFlags()           -- TODO: verify API
    local onGround = (flags & 1) ~= 0        -- FL_ONGROUND bit 0
    if onGround then
        FireGameEvent("air_strafe_hud_update", { visible = false })
        return
    end

    -- 3. Read movement input ----------------------------------------------
    --    Source 2 exposes raw axis input through CCSPlayer / input system.
    local inputX = player:GetButtonState(IN_MOVELEFT)  and -1.0 or 0.0  -- TODO: verify API
               + (player:GetButtonState(IN_MOVERIGHT) and  1.0 or 0.0)
    local inputY = player:GetButtonState(IN_FORWARD)   and  1.0 or 0.0  -- TODO: verify API
               + (player:GetButtonState(IN_BACK)       and -1.0 or 0.0)

    -- Prefer analogue input if the API exposes it
    if player.GetAnalogInput then                                        -- TODO: verify API
        local ax, ay = player:GetAnalogInput()
        if ax ~= 0 or ay ~= 0 then
            inputX = ax
            inputY = ay
        end
    end

    local inputMag = len2d(inputX, inputY)
    if inputMag < INPUT_THRESHOLD then
        FireGameEvent("air_strafe_hud_update", { visible = false })
        return
    end

    -- 4. Velocity (ignore Z) ----------------------------------------------
    local vel = player:GetVelocity()          -- TODO: verify API
    local vx, vy = vel.x, vel.y
    local vMag = len2d(vx, vy)

    if vMag < 1.0 then
        -- Nearly stationary; angle is undefined — hide.
        FireGameEvent("air_strafe_hud_update", { visible = false })
        return
    end

    -- 5. View yaw → wish direction ----------------------------------------
    local eyeAngles = player:GetAngles()      -- TODO: verify API
    local yawRad    = eyeAngles.y * (PI / 180.0)
    local cosYaw    = math.cos(yawRad)
    local sinYaw    = math.sin(yawRad)

    -- Rotate input vector by view yaw to get world-space wish direction.
    -- In Source conventions forward is +Y, right is +X, but Deadlock may
    -- differ — flip signs here if the needle appears mirrored in testing.
    local wishX = inputX * cosYaw - inputY * sinYaw
    local wishY = inputX * sinYaw + inputY * cosYaw

    -- Normalise
    local wMag = len2d(wishX, wishY)
    wishX = wishX / wMag
    wishY = wishY / wMag
    vx    = vx    / vMag
    vy    = vy    / vMag

    -- 6. Angle between wish dir and velocity ------------------------------
    local dot   = clamp(vx * wishX + vy * wishY, -1.0, 1.0)
    local angle = math.acos(dot) * DEG   -- 0–180°

    -- 7. Send to Panorama -------------------------------------------------
    FireGameEvent("air_strafe_hud_update", {
        visible = true,
        angle   = angle,
    })
end

-- ────────────────────────────────────────────────────────────────────────────
-- Registration
-- ────────────────────────────────────────────────────────────────────────────

-- Register as a per-tick Think function attached to the world entity so it
-- runs every server/client frame without needing an entity of its own.
-- TODO: verify that RegisterThinkFunc / thisEntity are available client-side
--       in Deadlock's VScript environment; alternative is a GameEvent listener
--       on "game_frame" if exposed.
if thisEntity then
    thisEntity:SetThink(tick, "AirStrafeHUDThink", 0)
else
    -- Fallback: hook into the tick event if thisEntity is not available.
    ListenToGameEvent("client_tick", function() tick() end, nil)  -- TODO: verify API
end
