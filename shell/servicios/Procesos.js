.pragma library
// Rows of the system monitor, from share/procesos.sh.

// never closable from here: they're the session itself, whichever the compositor (killing "sway" ends it as much as "Hyprland")
var vital = /^(Hyprland|start-hyprland|sway|swayfx|niri|niri-session|labwc|river|wayfire|kwin_wayland.*|cosmic-(comp|session)|mango|qs|quickshell|systemd|\(sd-pam\)|dbus-.*|pipewire.*|wireplumber|uwsm.*|Xwayland|xwayland-satellite|xdg-desktop-portal.*|xdg-document-portal|xdg-permission-store|gnome-keyring.*|polkit.*|hyprlock|swaylock)$/

// the kernel's own threads (children of kthreadd, pid 2) and the script that's measuring don't count
function leer(texto, yo) {
    const l = texto.split("\n").map(l => /^\s*(\d+)\s+(\d+)\s+(\S+)\s+(\d+)\s+([\d.]+)\s+(\d+)\s+(.*)$/.exec(l)).filter(m => m)
        .map(m => ({ pid: +m[1], ppid: +m[2], nombre: m[7].trim(), tics: +m[4], cpu: +m[5], ramMB: Math.round(+m[6] / 1024), propio: m[3] === yo && !vital.test(m[7].trim()) }))
    const ps = l.find(p => p.nombre === "ps"), mide = ps ? ps.ppid : -1        // (the script, its ps and its awk)
    return l.filter(p => p.pid !== 2 && p.ppid !== 2 && p.pid !== mide && p.ppid !== mide)
}
// what each one is using now, against the previous reading {pid: tics} "seg" seconds ago. Without one, ps's lifetime average
function ahora(lista, antes, seg) {
    if (!antes || !(seg > 0.2)) return lista
    return lista.map(p => Object.assign({}, p, { cpu: antes[p.pid] === undefined ? 0 : Math.max(0, p.tics - antes[p.pid]) / seg }))      // (100 ticks = 1 s)
}
function tics(lista) { const r = {}; for (const p of lista) r[p.pid] = p.tics; return r }
// Like the Windows task manager: one row per app (chrome no longer takes 9 of 14 rows). The whole group is closed,
// and only if all of them are yours and not vital. CPU over the whole machine, like the figure above.
function agrupar(lista, nucleos) {
    const g = {}, r = []
    for (const p of lista) {
        let x = g["_" + p.nombre]
        if (!x) { x = g["_" + p.nombre] = { nombre: p.nombre, pids: [], n: 0, cpu: 0, ramMB: 0, propio: true }; r.push(x) }
        x.pids.push(p.pid); x.n++; x.cpu += p.cpu / Math.max(1, nucleos); x.ramMB += p.ramMB; x.propio = x.propio && p.propio
    }
    return r
}
// "quietos": the names in the order they're in now, when the mouse is over the list: rows can't swap under the pointer
// just as you're about to close one
function ordenar(lista, por, quietos) {
    const r = lista.slice().sort(por === "ram" ? (a, b) => b.ramMB - a.ramMB || b.cpu - a.cpu : (a, b) => b.cpu - a.cpu || b.ramMB - a.ramMB).slice(0, 40)
    if (!quietos) return r
    const pos = {}; quietos.forEach((n, i) => pos["_" + n] = i)
    const sigue = lista.filter(x => pos["_" + x.nombre] !== undefined).sort((a, b) => pos["_" + a.nombre] - pos["_" + b.nombre])
    return sigue.concat(r.filter(x => pos["_" + x.nombre] === undefined))
}
// Network traffic of the real cards only: a VPN or a container's traffic also goes through them, and it counted twice
function red(texto) {
    let rx = 0, tx = 0
    for (const l of texto.split("\n").slice(2)) {
        const i = l.indexOf(":"); if (i < 0) continue
        if (/^(lo|tun|tap|wg|docker|veth|br-|virbr|vnet|tailscale|zt|proton|nordlynx|ppp|dummy|ifb|podman|cni|flannel)/.test(l.slice(0, i).trim())) continue
        const c = l.slice(i + 1).trim().split(/\s+/).map(Number); rx += c[0] || 0; tx += c[8] || 0
    }
    return [rx, tx]
}
