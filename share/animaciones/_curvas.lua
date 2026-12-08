-- Curvas compartidas por todos los perfiles de animación de Irokai
hl.curve("ronSalida",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("ronSuave",    { type = "bezier", points = { {0.25, 0.1},  {0.25, 1}    } })
hl.curve("ronRapida",   { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("ronRebote",   { type = "bezier", points = { {0.34, 1.56}, {0.64, 1}    } })
hl.curve("ronGolpe",    { type = "bezier", points = { {0.7, 0},     {0.2, 1.25}  } })
hl.curve("ronLineal",   { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("ronMuelle",   { type = "spring", mass = 1, stiffness = 260, dampening = 18 })
hl.curve("ronFirme",    { type = "spring", mass = 1, stiffness = 500, dampening = 35 })
-- Cúbicas (sin pasarse de 1 → sin rebotes): las que usan ahora todos los perfiles. Un rebote o un muelle
-- que se pasa de largo se nota mucho más si se pierde un fotograma; una cúbica siempre se ve limpia.
hl.curve("ronCubOut",   { type = "bezier", points = { {0.215, 0.61}, {0.355, 1}  } })
hl.curve("ronCubIn",    { type = "bezier", points = { {0.55, 0.055}, {0.675, 0.19} } })
hl.curve("ronCubInOut", { type = "bezier", points = { {0.645, 0.045}, {0.355, 1} } })
hl.curve("ronQuartOut", { type = "bezier", points = { {0.165, 0.84}, {0.44, 1}   } })
hl.curve("ronExpoOut",  { type = "bezier", points = { {0.16, 1},     {0.3, 1}    } })
-- Material 3 («emphasized»): arranque rápido y frenada larga y suave; salidas cortas que aceleran. Las de «fluida».
hl.curve("m3Decel",     { type = "bezier", points = { {0.05, 0.7},  {0.1, 1}     } })
hl.curve("m3Accel",     { type = "bezier", points = { {0.3, 0},     {0.8, 0.15}  } })
hl.curve("m3Estandar",  { type = "bezier", points = { {0.2, 0},     {0, 1}       } })
hl.curve("menuDecel",   { type = "bezier", points = { {0.1, 1},     {0, 1}       } })
hl.curve("menuAccel",   { type = "bezier", points = { {0.52, 0.03}, {0.72, 0.08} } })
