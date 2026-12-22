.pragma library
// Powering off, restarting, suspending: systemctl, or loginctl on distros without systemd (Void, Artix, Alpine… use
// elogind, whose loginctl takes the same verbs; systemd's own loginctl doesn't, so systemctl goes first)
var ORDEN = 'if command -v systemctl >/dev/null; then exec systemctl "$@"; else exec loginctl "$@"; fi'
// the command line for Quickshell.execDetached: orden("poweroff"), orden("reboot --firmware-setup"), orden("suspend", 0.6)
function orden(que, espera) { return ["sh", "-c", (espera ? "sleep " + espera + "; " : "") + ORDEN, "sh"].concat(que.split(" ")) }
