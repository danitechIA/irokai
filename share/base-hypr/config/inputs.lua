-- Teclado, ratón y panel táctil
hl.config({
    input = {
        follow_mouse = 1,
        accel_profile = "flat",
        touchpad = { natural_scroll = true },
    },
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
