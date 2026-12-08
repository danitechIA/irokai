-- Reglas de ventanas
hl.window_rule({ match = { float = true }, persistent_size = true })
hl.window_rule({ match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|nm-connection-editor|blueman-manager)$" }, float = true, center = true })
hl.window_rule({ match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" }, float = true, pin = true, keep_aspect_ratio = true })
