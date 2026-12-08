-- Huecos, bordes y esquinas (Irokai ajusta grosor, redondeo y efectos según la estética y el rendimiento)
hl.config({
    general = {
        gaps_in = 5, gaps_out = 12, border_size = 2, resize_on_border = true,
        col = { active_border = { colors = { IRK_ACTIVO, IRK_ACTIVO2 }, angle = 45 }, inactive_border = IRK_INACTIVO },
        layout = "dwindle",
    },
    decoration = { rounding = 10 },
})
