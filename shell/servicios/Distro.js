.pragma library
// The distribution's seal (Nerd Font) from /etc/os-release: its own ID first, then what it derives from (ID_LIKE).
// Every bar used to draw the Arch one, also on Fedora or Debian. Unknown → the penguin.
const SELLOS = { arch: "\u{f08c7}", debian: "\u{f08da}", fedora: "\u{f08db}", ubuntu: "\u{f0548}", nixos: "\u{f1105}", manjaro: "\u{f160a}",
    opensuse: "\uf314", suse: "\uf314", void: "\uf32e", gentoo: "\u{f08e8}", endeavouros: "\uf322" }
const PINGUINO = "\u{f033d}"
function sello(texto) {
    const campo = (k) => { const m = new RegExp("^" + k + "=(.*)$", "m").exec(String(texto || "")); return m ? m[1].replace(/["']/g, "").toLowerCase() : "" }
    for (const id of (campo("ID") + " " + campo("ID_LIKE")).split(/\s+/)) {
        if (!id) continue
        if (SELLOS[id]) return SELLOS[id]
        if (id.indexOf("opensuse") === 0) return SELLOS.opensuse
    }
    return PINGUINO
}
