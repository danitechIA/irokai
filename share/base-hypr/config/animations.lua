-- Animaciones de reserva: Irokai carga las suyas (irokai animaciones) encima de estas
hl.curve("irkSuave", { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.0} } })
hl.animation({ leaf = "global",     enabled = true, speed = 3, bezier = "irkSuave" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "irkSuave", style = "slide" })
