.pragma library
// Icono de Material Symbols según la app (como hacen «Riel» y «Grupos»: por categoría, no el icono de la app)
var tabla = [
    [/kitty|alacritty|foot|wezterm|konsole|terminal|ghostty/i, "terminal"],
    [/firefox|chrom|brave|zen|librewolf|vivaldi|opera|edge/i, "language"],
    [/code|codium|zed|jetbrains|idea|pycharm|nvim|neovide|sublime/i, "code"],
    [/discord|vesktop|telegram|signal|whatsapp|slack|element|teams/i, "forum"],
    [/spotify|music|rhythmbox|amberol|tidal|cider/i, "music_note"],
    [/nautilus|thunar|dolphin|nemo|pcmanfm|files/i, "folder"],
    [/steam|lutris|heroic|game|minecraft/i, "sports_esports"],
    [/obsidian|notion|logseq|joplin/i, "edit_note"],
    [/gimp|krita|inkscape|blender|figma/i, "palette"],
    [/mpv|vlc|celluloid|obs|kdenlive/i, "movie"],
    [/thunderbird|mail|geary|evolution/i, "mail"],
    [/settings|pavucontrol|nm-|blueman/i, "settings"]
]
function de(clase) { for (const t of tabla) if (t[0].test(clase || "")) return t[1]; return "desktop_windows" }
function claseDe(v) { return !v ? "" : (v.wayland && v.wayland.appId) || (v.lastIpcObject ? (v.lastIpcObject.class || "") : "") }
