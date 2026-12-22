//@ pragma UseQApplication
// 色界 Irokai Shell: Irokai's own desktop
import QtQuick
import Quickshell
import "compositor"
import "nucleo"
import "componentes"
import "servicios"
import "modulos/barra"
import "modulos/fondo"
import "modulos/rapidos"
import "modulos/notificaciones" as Notif
import "modulos/bloqueo"
import "modulos/lanzador"
import "modulos/dock"
import "modulos/osd"
import "modulos/esquinas"
import "modulos/marco"
import "modulos/sesion"
import "modulos/hoy"
import "modulos/fondos"
import "modulos/escritorios"
import "modulos/rueda"
import "modulos/sistema"
import "modulos/atajos"
import "modulos/vista"
import "modulos/cambiador"
import "modulos/anotar"
import "modulos/enfoque"
import "modulos/centro"
import "modulos/aviso"
import "modulos/widgets"
import "modulos/letras"
import "modulos/musica"
import "modulos/polkit"
import "modulos/captura"
import "modulos/imagenes"

ShellRoot {
    // In development (IROKAI_DEV=1) it runs alongside Noctalia: no wallpaper of its own, no notification server
    readonly property bool dev: Quickshell.env("IROKAI_DEV") === "1"
    Variants { model: Quickshell.screens; Escritorio {} }
    Variants { model: Quickshell.screens; Widgets {} }
    // Panels are only created on the focused display (creating them on every display, when only one is visible, doubled the
    // work and memory of opening one). Same screen object → Variants doesn't rebuild the panel unless focus moves.
    readonly property var enfocada: { const f = Escena.focusedMonitor; const s = Quickshell.screens.find(x => f && x.name === f.name); return [s || Quickshell.screens[0]] }
    // Screens for the bar and the dock: "todas" (all) | "externa" (external only) | "portatil" (built-in panel only).
    // If the choice leaves no screen (e.g. "external only" with no external plugged in), use all of them.
    function filtrarPantallas(m) {
        const t = Quickshell.screens, interna = (s) => /^(eDP|LVDS|DSI)/.test(s.name)
        const r = m === "externa" ? t.filter(s => !interna(s)) : m === "portatil" ? t.filter(interna) : t
        return r.length ? r : t
    }
    readonly property var pantallasBarra: filtrarPantallas(Ajustes.a.barraPantallas)
    // bar at the top/bottom or at the side (barraPosicion izquierda/derecha: BarraLateral; no second bar)
    readonly property bool barraLateral: Ajustes.a.barraPosicion === "izquierda" || Ajustes.a.barraPosicion === "derecha"
    readonly property bool barraGrupos: !barraLateral && Ajustes.a.barraCara === "grupos"    // the "Grupos" profile's bar
    readonly property bool barraPastillas: !barraLateral && Ajustes.a.barraCara === "pastillas"   // the "Pastillas" style
    readonly property bool barraBurbujas: !barraLateral && Ajustes.a.barraCara === "burbujas"     // "Burbujas"
    readonly property bool barraMuesca: !barraLateral && Ajustes.a.barraCara === "muesca"         // "Muesca"
    readonly property bool barraTareas: !barraLateral && Ajustes.a.barraCara === "tareas"          // "Tareas"
    readonly property bool barraLinea: !barraLateral && Ajustes.a.barraCara === "linea"           // "Anillos"
    readonly property bool barraMono: !barraLateral && Ajustes.a.barraCara === "mono"             // "Mono"
    readonly property bool barraTexto: !barraLateral && Ajustes.a.barraCara === "texto"           // "Texto"
    readonly property bool barraHojas: !barraLateral && Ajustes.a.barraCara === "hojas"           // "Hojas"
    readonly property bool barraCapsula: !barraLateral && Ajustes.a.barraCara === "capsula"       // "Cápsula"
    readonly property bool barraColores: !barraLateral && Ajustes.a.barraCara === "colores"       // "Colores"
    readonly property bool barraPropia: barraGrupos || barraPastillas || barraBurbujas || barraMuesca || barraTareas || barraLinea || barraMono || barraTexto || barraHojas || barraCapsula || barraColores
    Variants { model: barraLateral || barraPropia ? [] : pantallasBarra; Barra {} }
    Variants { model: barraGrupos ? pantallasBarra : []; BarraGrupos {} }
    Variants { model: barraPastillas ? pantallasBarra : []; BarraPastillas {} }
    Variants { model: barraBurbujas ? pantallasBarra : []; BarraBurbujas {} }
    Variants { model: barraMuesca ? pantallasBarra : []; BarraMuesca {} }
    Variants { model: barraTareas ? pantallasBarra : []; BarraTareas {} }
    Variants { model: barraLinea ? pantallasBarra : []; BarraLinea {} }
    Variants { model: barraMono ? pantallasBarra : []; BarraMono {} }
    Variants { model: barraTexto ? pantallasBarra : []; BarraTexto {} }
    Variants { model: barraHojas ? pantallasBarra : []; BarraHojas {} }
    Variants { model: barraCapsula ? pantallasBarra : []; BarraCapsula {} }
    Variants { model: barraColores ? pantallasBarra : []; BarraColores {} }
    readonly property bool barraRiel: barraLateral && Ajustes.a.barraCara === "riel"     // the "Riel" profile's bar
    Variants { model: barraLateral && !barraRiel ? pantallasBarra : []; BarraLateral {} }
    Variants { model: barraRiel ? pantallasBarra : []; BarraRiel {} }
    Variants { model: Ajustes.a.barra2Activa && !barraLateral && !barraPropia ? pantallasBarra : []; Barra { segunda: true } }
    // quick settings: the regular panel or the tall side bar (rapidosCara "lateral", "Grupos" profile)
    Cargador { nombre: "rapidos"; Scope {
        Variants { model: ["lateral", "tarjetas", "isla"].indexOf(Ajustes.a.rapidosCara) >= 0 ? [] : enfocada; Rapidos { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.rapidosCara === "lateral" ? enfocada : []; RapidosLateral { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.rapidosCara === "tarjetas" ? enfocada : []; RapidosTarjetas { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.rapidosCara === "isla" ? enfocada : []; RapidosIsla { required property var modelData; screen: modelData } } } }
    Cargador { nombre: "notificaciones"; Variants { model: enfocada; Notif.Centro { required property var modelData; screen: modelData } } }
    Variants { model: Quickshell.screens; Notif.Emergentes {} }
    Cargador { nombre: "lanzador"; mantener: 300000; Variants { model: enfocada; Lanzador { required property var modelData; screen: modelData } } }
    Variants { model: filtrarPantallas(Ajustes.a.dockPantallas); Dock {} }
    Variants { model: Quickshell.screens; Osd {} }
    Variants { model: Quickshell.screens; Esquinas {} }
    Variants { model: Ajustes.a.marcoPantalla ? Quickshell.screens : []; Marco {} }
    Variants { model: Ajustes.a.rinconesPantalla > 0 && !Ajustes.a.marcoPantalla ? Quickshell.screens : []; Rincones {} }
    Variants { model: Quickshell.screens; Toast {} }
    Cargador { nombre: "sesion"; Variants { model: enfocada; Sesion_ { required property var modelData; screen: modelData } } }
    // "Hoy": the regular panel or the side column (hoyCara "lateral", "Burbujas" profile)
    Cargador { nombre: "hoy"; Scope {
        Variants { model: Ajustes.a.hoyCara === "lateral" ? [] : enfocada; Hoy { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.hoyCara === "lateral" ? enfocada : []; HoyLateral { required property var modelData; screen: modelData } } } }
    Cargador { nombre: "clima"; Variants { model: enfocada; Clima { required property var modelData; screen: modelData } } }   // calendar with weather ("línea" bar)
    Cargador { nombre: "fondos"; Variants { model: enfocada; Selector { required property var modelData; screen: modelData } } }
    Cargador { nombre: "escritorios"; Variants { model: enfocada; EscritoriosPanel { required property var modelData; screen: modelData } } }
    Cargador { nombre: "rueda"; Variants { model: enfocada; Rueda { required property var modelData; screen: modelData } } }
    Cargador { nombre: "sistema"; Variants { model: enfocada; Monitor { required property var modelData; screen: modelData } } }
    Cargador { nombre: "atajos"; Variants { model: enfocada; Atajos { required property var modelData; screen: modelData } } }
    Cargador { nombre: "vista"; Variants { model: enfocada; Vista { required property var modelData; screen: modelData } } }
    Cargador { nombre: "enfoque"; Variants { model: enfocada; Enfoque { required property var modelData; screen: modelData } } }
    Cargador { nombre: "anotar"; Variants { model: enfocada; Anotar {} } }   // (Anotar already declares modelData)
    Cargador { nombre: "cambiador"; precargar: true; Variants { model: enfocada; CambiadorApps { required property var modelData; screen: modelData } } }
    Cargador { nombre: "centro"; mantener: 300000; Variants { model: enfocada; CentroPanel { required property var modelData; screen: modelData } } }
    Cargador { nombre: "imagenes"; Variants { model: enfocada; ElegirImagen { required property var modelData; screen: modelData } } }
    Cargador { nombre: "captura"; Variants { model: Quickshell.screens; Editor {} } }
    Cargador { nombre: "conexiones"; Variants { model: enfocada; Conexiones { required property var modelData; screen: modelData } } }
    Cargador { nombre: "musica"; Variants { model: enfocada; MusicaPanel { required property var modelData; screen: modelData } } }
    Cargador { nombre: "letras"; Variants { model: enfocada; LetrasPanel { required property var modelData; screen: modelData } } }
    // Services with IPC handlers have to exist from startup (a singleton is only created when first used:
    // "captura editar" answered "Target not found" because nothing had touched it yet). dev/ci/ipc.py checks this.
    Component.onCompleted: {
        [Tiempo.datos, Captura.ocupado, Agenda, Fondo, Avisos, Sesion, Paneles, Notificaciones, Pantalla, Musica, Ajustes, Widgets_, Ventanas, Hypr, Portapapeles, Temporizadores, PruebaUI, Grabacion, Uso, Perfiles, Enfoque]   // (Portapapeles: its watcher has to listen from the start; Temporizadores: saved timers ring even if the bar isn't visible) // (Grabacion: «irokai grabar» tells it over IPC even with no Grabar piece)
        // a store preview that got cut short (you logged out halfway): bring your desktop back
        Quickshell.execDetached([Irokai.bin, "tienda", "recuperar"])
    }
    // sway and niri: the screens the user chose come back at login and when one is plugged in or removed (on Hyprland its own
    // events do it). Without this, unplugging the external one in "external only" mode would leave no screen at all.
    Timer { id: pantallasElegidas; interval: 1000; running: Escena.motor === "sway" || Escena.motor === "niri"; onTriggered: Quickshell.execDetached([Irokai.bin, "pantallas", "restaurar"]) }
    Connections { target: Quickshell; enabled: Escena.motor === "sway" || Escena.motor === "niri"; function onScreensChanged() { pantallasElegidas.restart() } }
    Bloqueo {}
    // Our own polkit agent (in development Noctalia still provides it: there can only be one)
    LazyLoader { active: !dev; Polkit {} }
}
