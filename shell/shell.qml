//@ pragma UseQApplication
// 色界 Irokai Shell: el escritorio propio de Irokai 3.0
import QtQuick
import Quickshell
import Quickshell.Hyprland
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
import "modulos/rueda"
import "modulos/sistema"
import "modulos/atajos"
import "modulos/vista"
import "modulos/cambiador"
import "modulos/anotar"
import "modulos/centro"
import "modulos/aviso"
import "modulos/widgets"
import "modulos/letras"
import "modulos/musica"
import "modulos/polkit"
import "modulos/captura"
import "modulos/imagenes"

ShellRoot {
    // En desarrollo (IROKAI_DEV=1) convive con Noctalia: sin fondo propio, sin servidor de avisos
    readonly property bool dev: Quickshell.env("IROKAI_DEV") === "1"
    Variants { model: Quickshell.screens; Escritorio {} }
    Variants { model: Quickshell.screens; Widgets {} }
    // Paneles: se crean solo en la pantalla enfocada (antes, en todas a la vez aunque solo se ve en una: el doble de trabajo
    // y de memoria al abrir). Mismo objeto de pantalla → Variants no rehace el panel si no cambia el foco.
    readonly property var enfocada: { const f = Hyprland.focusedMonitor; const s = Quickshell.screens.find(x => f && x.name === f.name); return [s || Quickshell.screens[0]] }
    // la barra en las pantallas elegidas (si la elección deja ninguna, p. ej. «solo la externa» sin externa: en todas)
    readonly property var pantallasBarra: {
        const t = Quickshell.screens, m = Ajustes.a.barraPantallas, interna = (s) => /^(eDP|LVDS|DSI)/.test(s.name)
        const r = m === "externa" ? t.filter(s => !interna(s)) : m === "portatil" ? t.filter(interna) : t
        return r.length ? r : t
    }
    // barra arriba/abajo o lateral (barraPosicion izquierda/derecha: BarraLateral; sin segunda barra)
    readonly property bool barraLateral: Ajustes.a.barraPosicion === "izquierda" || Ajustes.a.barraPosicion === "derecha"
    readonly property bool barraGrupos: !barraLateral && Ajustes.a.barraCara === "grupos"    // la del perfil «Grupos»
    readonly property bool barraPastillas: !barraLateral && Ajustes.a.barraCara === "pastillas"   // la del estilo «Pastillas»
    readonly property bool barraBurbujas: !barraLateral && Ajustes.a.barraCara === "burbujas"     // la de «Burbujas»
    readonly property bool barraMuesca: !barraLateral && Ajustes.a.barraCara === "muesca"         // la de «Muesca»
    readonly property bool barraTareas: !barraLateral && Ajustes.a.barraCara === "tareas"          // la de «Tareas»
    readonly property bool barraLinea: !barraLateral && Ajustes.a.barraCara === "linea"           // la de «Anillos»
    readonly property bool barraMono: !barraLateral && Ajustes.a.barraCara === "mono"             // la de «Mono»
    readonly property bool barraTexto: !barraLateral && Ajustes.a.barraCara === "texto"           // la de «Texto»
    readonly property bool barraHojas: !barraLateral && Ajustes.a.barraCara === "hojas"           // la de «Hojas»
    readonly property bool barraCapsula: !barraLateral && Ajustes.a.barraCara === "capsula"       // la de «Cápsula»
    readonly property bool barraColores: !barraLateral && Ajustes.a.barraCara === "colores"       // la de «Colores»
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
    readonly property bool barraRiel: barraLateral && Ajustes.a.barraCara === "riel"     // la del perfil «Riel»
    Variants { model: barraLateral && !barraRiel ? pantallasBarra : []; BarraLateral {} }
    Variants { model: barraRiel ? pantallasBarra : []; BarraRiel {} }
    Variants { model: Ajustes.a.barra2Activa && !barraLateral && !barraPropia ? pantallasBarra : []; Barra { segunda: true } }
    // ajustes rápidos: el panel de siempre o la barra lateral alta (rapidosCara «lateral», perfil «Grupos»)
    Cargador { nombre: "rapidos"; Scope {
        Variants { model: ["lateral", "tarjetas", "isla"].indexOf(Ajustes.a.rapidosCara) >= 0 ? [] : enfocada; Rapidos { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.rapidosCara === "lateral" ? enfocada : []; RapidosLateral { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.rapidosCara === "tarjetas" ? enfocada : []; RapidosTarjetas { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.rapidosCara === "isla" ? enfocada : []; RapidosIsla { required property var modelData; screen: modelData } } } }
    Cargador { nombre: "notificaciones"; Variants { model: enfocada; Notif.Centro { required property var modelData; screen: modelData } } }
    Variants { model: Quickshell.screens; Notif.Emergentes {} }
    Cargador { nombre: "lanzador"; mantener: 300000; Variants { model: enfocada; Lanzador { required property var modelData; screen: modelData } } }
    Variants { model: Quickshell.screens; Dock {} }
    Variants { model: Quickshell.screens; Osd {} }
    Variants { model: Quickshell.screens; Esquinas {} }
    Variants { model: Ajustes.a.marcoPantalla ? Quickshell.screens : []; Marco {} }
    Variants { model: Ajustes.a.rinconesPantalla > 0 && !Ajustes.a.marcoPantalla ? Quickshell.screens : []; Rincones {} }
    Variants { model: Quickshell.screens; Toast {} }
    Cargador { nombre: "sesion"; Variants { model: enfocada; Sesion_ { required property var modelData; screen: modelData } } }
    // «Hoy»: el panel de siempre o la columna lateral (hoyCara «lateral», perfil «Burbujas»)
    Cargador { nombre: "hoy"; Scope {
        Variants { model: Ajustes.a.hoyCara === "lateral" ? [] : enfocada; Hoy { required property var modelData; screen: modelData } }
        Variants { model: Ajustes.a.hoyCara === "lateral" ? enfocada : []; HoyLateral { required property var modelData; screen: modelData } } } }
    Cargador { nombre: "clima"; Variants { model: enfocada; Clima { required property var modelData; screen: modelData } } }   // calendario con el tiempo (barra «línea»)
    Cargador { nombre: "fondos"; Variants { model: enfocada; Selector { required property var modelData; screen: modelData } } }
    Cargador { nombre: "rueda"; Variants { model: enfocada; Rueda { required property var modelData; screen: modelData } } }
    Cargador { nombre: "sistema"; Variants { model: enfocada; Monitor { required property var modelData; screen: modelData } } }
    Cargador { nombre: "atajos"; Variants { model: enfocada; Atajos { required property var modelData; screen: modelData } } }
    Cargador { nombre: "vista"; Variants { model: enfocada; Vista { required property var modelData; screen: modelData } } }
    Cargador { nombre: "anotar"; Variants { model: enfocada; Anotar {} } }   // (Anotar ya declara modelData)
    Cargador { nombre: "cambiador"; precargar: true; Variants { model: enfocada; CambiadorApps { required property var modelData; screen: modelData } } }
    Cargador { nombre: "centro"; mantener: 300000; Variants { model: enfocada; CentroPanel { required property var modelData; screen: modelData } } }
    Cargador { nombre: "imagenes"; Variants { model: enfocada; ElegirImagen { required property var modelData; screen: modelData } } }
    Cargador { nombre: "captura"; Variants { model: Quickshell.screens; Editor {} } }
    Cargador { nombre: "musica"; Variants { model: enfocada; MusicaPanel { required property var modelData; screen: modelData } } }
    Cargador { nombre: "letras"; Variants { model: enfocada; LetrasPanel { required property var modelData; screen: modelData } } }
    // Los servicios con órdenes IPC tienen que existir desde el arranque (un singleton solo se crea al usarlo:
    // «captura editar» daba «Target not found» porque nada lo había tocado aún). dev/ci/ipc.py lo comprueba.
    Component.onCompleted: {
        [Tiempo.datos, Captura.ocupado, Agenda, Fondo, Avisos, Sesion, Paneles, Notificaciones, Pantalla, Musica, Ajustes, Widgets_, Ventanas, Hypr, Portapapeles, Temporizadores, PruebaUI]   // (Portapapeles: su vigía tiene que oír desde el principio; Temporizadores: los guardados suenan aunque no se mire la barra)
        // una prueba de la tienda cortada (cerraste sesión en mitad): vuelve tu escritorio
        Quickshell.execDetached([Irokai.bin, "tienda", "recuperar"])
    }
    Bloqueo {}
    // Agente de polkit propio (en desarrollo lo sigue haciendo Noctalia: solo puede haber uno)
    LazyLoader { active: !dev; Polkit {} }
}
