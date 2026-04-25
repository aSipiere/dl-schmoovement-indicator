"use strict";

// ─────────────────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────────────────

const ARC_RADIUS    = 70;          // px, arc radius
const ARC_CX        = 90;          // px, centre-x of the arc circle (canvas width / 2)
const ARC_CY        = 80;          // px, centre-y (at the flat base of the semicircle)
const ARC_STROKE    = 8;           // px, base track stroke width
const SWEET_STROKE  = 10;          // px, sweet-spot highlight stroke width
const NEEDLE_LENGTH = ARC_RADIUS - 4;

// Angle ranges (degrees, 0 = velocity direction, 180 = opposite)
const SWEET_LO      = 80;
const SWEET_HI      = 90;

// Colours
const CLR_TRACK     = "rgba(200,200,200,0.25)";
const CLR_SWEET     = "rgba(80,220,80,0.90)";
const CLR_ACCEL     = "#44ee44";     // green  — within sweet spot
const CLR_NEUTRAL   = "#cccccc";     // grey   — not accelerating
const CLR_DECEL     = "#ee4444";     // red    — decelerating
const CLR_NEEDLE    = "#ffffff";

// ─────────────────────────────────────────────────────────────────────────────
// Panel references  (resolved once on load)
// ─────────────────────────────────────────────────────────────────────────────

const root    = $("#AirStrafeRoot");
const canvas  = $("#AirStrafeCanvas");
const needle  = $("#AirStrafeNeedle");
const label   = $("#AirStrafeLabel");

// ─────────────────────────────────────────────────────────────────────────────
// Arc drawing via CanvasPanel
// ─────────────────────────────────────────────────────────────────────────────

// Source 2 Panorama's CanvasPanel exposes a 2-D drawing context similar to
// the HTML5 Canvas API.  We call it through the panel's GetContext2d() method.
// If the runtime does not expose CanvasPanel the fallback below is used.

let ctx = null;

function initCanvas() {
    if (canvas && typeof canvas.GetContext2d === "function") {
        ctx = canvas.GetContext2d();
    }
}

// Convert a 0–180° angle to canvas (x, y) on the semicircle.
// 0° is at the right (3 o'clock on the full circle), so we offset by 180°
// so that 0° maps to the LEFT of the semicircle and 180° maps to the RIGHT,
// making it intuitive: velocity is straight ahead (centre-bottom of arc).
//   panorama angle 0   = leftmost  (player facing exactly opposite vel)
//   panorama angle 90  = top-centre
//   panorama angle 180 = rightmost (player facing same dir as vel)
// We want 0°=same dir as vel (rightmost) → invert so 0 maps to right edge.
function angleToXY(angleDeg) {
    // Map: 0°→right (0 rad), 180°→left (π rad), reading counter-clockwise.
    const rad = (180 - angleDeg) * Math.PI / 180;
    return {
        x: ARC_CX + ARC_RADIUS * Math.cos(rad),
        y: ARC_CY - ARC_RADIUS * Math.sin(rad),
    };
}

function drawArc() {
    if (!ctx) return;

    ctx.ClearRect(0, 0, 180, 90);   // clear canvas (width x height in CSS px)

    // ── Base track (full 180° arc) ─────────────────────────────────────────
    ctx.strokeStyle = CLR_TRACK;
    ctx.lineWidth   = ARC_STROKE;
    ctx.lineCap     = "round";
    ctx.beginPath();
    // arc(cx, cy, r, startAngle, endAngle, counterClockwise)
    // 0 rad = right; we draw from right (0°) to left (π) — the top half.
    ctx.arc(ARC_CX, ARC_CY, ARC_RADIUS, Math.PI, 0, false);
    ctx.stroke();

    // ── Sweet-spot highlight (80–90°) ──────────────────────────────────────
    // 80° maps to (180-80)=100° in canvas radians → (100*π/180)
    // 90° maps to (180-90)=90° → (π/2)
    const startRad = (180 - SWEET_HI) * Math.PI / 180;  // 90° → π/2
    const endRad   = (180 - SWEET_LO) * Math.PI / 180;  // 80° → 100°*π/180

    ctx.strokeStyle = CLR_SWEET;
    ctx.lineWidth   = SWEET_STROKE;
    ctx.beginPath();
    ctx.arc(ARC_CX, ARC_CY, ARC_RADIUS, startRad, endRad, false);
    ctx.stroke();
}

// ─────────────────────────────────────────────────────────────────────────────
// Needle positioning
// ─────────────────────────────────────────────────────────────────────────────

function positionNeedle(angleDeg) {
    const tip = angleToXY(angleDeg);

    // The needle panel is a thin rectangle anchored at its bottom-centre at
    // the arc origin (ARC_CX, ARC_CY).  We rotate it so its top points to
    // tip(x, y).
    //
    // Rotation angle from vertical: atan2 of (tip.x - cx, cy - tip.y)
    // Panorama rotate() is in degrees.
    const dx  = tip.x - ARC_CX;
    const dy  = ARC_CY - tip.y;
    const rot = Math.atan2(dx, dy) * 180 / Math.PI;

    // Position the needle pivot at arc centre and rotate it.
    needle.style.position          = "absolute";
    needle.style.left              = ARC_CX + "px";
    needle.style.top               = ARC_CY + "px";
    needle.style.transformOrigin   = "50% 100%";      // pivot at bottom-centre
    needle.style.transform         = "rotate(" + rot + "deg)";
    needle.style.visibility        = "visible";
}

// ─────────────────────────────────────────────────────────────────────────────
// Label update
// ─────────────────────────────────────────────────────────────────────────────

function updateLabel(angleDeg) {
    let text, color;

    if (angleDeg >= SWEET_LO && angleDeg <= SWEET_HI) {
        text  = "ACCELERATING";
        color = CLR_ACCEL;
    } else if (angleDeg > SWEET_HI) {
        text  = "DECELERATING";
        color = CLR_DECEL;
    } else {
        text  = "NOT ACCELERATING";
        color = CLR_NEUTRAL;
    }

    label.text        = text;
    label.style.color = color;
}

// ─────────────────────────────────────────────────────────────────────────────
// Visibility helpers
// ─────────────────────────────────────────────────────────────────────────────

function show() { root.style.visibility = "visible"; }
function hide() {
    root.style.visibility = "collapse";
    // Clear needle so it doesn't ghost at stale position
    if (needle) needle.style.visibility = "collapse";
}

// ─────────────────────────────────────────────────────────────────────────────
// Game-event listener (data pushed by VScript each tick)
// ─────────────────────────────────────────────────────────────────────────────

function onHudUpdate(data) {
    if (!data || !data.visible) {
        hide();
        return;
    }

    const angle = data.angle;

    show();
    drawArc();
    positionNeedle(angle);
    updateLabel(angle);
}

// ─────────────────────────────────────────────────────────────────────────────
// Initialisation
// ─────────────────────────────────────────────────────────────────────────────

(function init() {
    initCanvas();
    drawArc();   // draw static arc on first load
    hide();      // hidden until airborne

    // Register for the custom game event fired by air_strafe_hud.lua.
    // GameEvents.Subscribe is the standard Source 2 Panorama JS API.
    GameEvents.Subscribe("air_strafe_hud_update", onHudUpdate);
})();
