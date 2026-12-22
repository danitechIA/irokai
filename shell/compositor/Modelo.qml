import QtQuick

// Turns the snapshots of Traducir.js into long-lived objects with the same fields Quickshell gives for Hyprland
// (monitor.activeWorkspace, workspace.toplevels.values, toplevel.lastIpcObject…). The same window is always the same
// object, so "ventanas.indexOf(activeToplevel)" and the Repeaters behave as they do on Hyprland.
QtObject {
    id: raiz
    property var monitores: []
    property var espacios: []
    property var ventanas: []
    property var monitorEnfocado: null
    property var espacioEnfocado: null
    property var ventanaActiva: null
    // address → real wl toplevel, for engines that have it (generic); the rest get only the app id
    property var superficies: ({})

    property Component cMonitor: QtObject {
        property string name: ""; property real scale: 1; property int width: 0; property int height: 0
        property var activeWorkspace: null; property bool focused: false; property var lastIpcObject: ({})
    }
    property Component cEspacio: QtObject {
        property string clave: ""; property int id: 0; property string name: ""; property var monitor: null
        property bool urgent: false; property bool hasFullscreen: false; property bool active: false; property bool focused: false
        property var toplevels: ({ values: [] }); property string origen: ""; property int idx: 0
    }
    property Component cVentana: QtObject {
        property string address: ""; property string title: ""; property var workspace: null; property var monitor: null
        property bool urgent: false; property bool activated: false; property var wayland: null; property var lastIpcObject: ({})
    }
    property var _m: ({})
    property var _e: ({})
    property var _v: ({})

    function _igual(a, b) { return a.length === b.length && a.every((x, i) => x === b[i]) }
    function _pon(o, k, v) { if (JSON.stringify(o[k]) !== JSON.stringify(v)) o[k] = v }     // (plain data only)
    // reuse what already exists, create what's new; returns [ordered list, new map, leftovers]
    function _casar(mapa, datos, clave, comp) {
        const nuevo = {}, lista = []
        for (const d of datos) { const o = mapa[d[clave]] || comp.createObject(raiz); nuevo[d[clave]] = o; lista.push(o) }
        const sobran = Object.keys(mapa).filter(k => !nuevo[k]).map(k => mapa[k])
        return [lista, nuevo, sobran]
    }
    function aplicar(s) {
        const [lm, mm, sm] = _casar(_m, s.monitores, "name", cMonitor)
        const [le, me, se] = _casar(_e, s.espacios, "clave", cEspacio)
        const [lv, mv, sv] = _casar(_v, s.ventanas, "address", cVentana)
        s.ventanas.forEach((d, i) => {
            const o = lv[i], e = d.espacio !== null && me[d.espacio] ? me[d.espacio] : null
            const de = e ? s.espacios.find(x => x.clave === d.espacio) : null
            o.address = d.address; o.title = d.title; o.urgent = d.urgent; o.activated = d.address === s.activa
            const w = superficies[d.address] || null
            if (w) o.wayland = w; else if (!o.wayland || o.wayland.appId !== d.clase) o.wayland = { appId: d.clase, title: d.title }
            _pon(o, "lastIpcObject", { class: d.clase, at: d.at, size: d.size, floating: !!d.flota })
            o.workspace = e; o.monitor = de ? mm[de.monitor] || null : null
        })
        s.espacios.forEach((d, i) => {
            const o = le[i], m = s.monitores.find(x => x.name === d.monitor)
            o.clave = d.clave; o.id = d.id; o.name = d.name; o.urgent = d.urgent; o.hasFullscreen = d.completa
            o.origen = d.origen || ""; o.idx = d.idx || 0; o.monitor = mm[d.monitor] || null
            o.active = !!m && m.activo === d.clave; o.focused = o.active && m.enfocado
            const vs = lv.filter(v => v.workspace === o)
            if (!_igual(vs, o.toplevels.values)) o.toplevels = { values: vs }
        })
        s.monitores.forEach((d, i) => {
            const o = lm[i]
            o.name = d.name; o.scale = d.scale; o.width = d.ancho; o.height = d.alto; o.focused = d.enfocado
            o.activeWorkspace = d.activo !== null && me[d.activo] ? me[d.activo] : null
            _pon(o, "lastIpcObject", { x: d.x, y: d.y, width: d.ancho, height: d.alto, make: d.make, model: d.model })
        })
        _m = mm; _e = me; _v = mv
        if (!_igual(lm, monitores)) monitores = lm
        if (!_igual(le, espacios)) espacios = le
        if (!_igual(lv, ventanas)) ventanas = lv
        monitorEnfocado = lm.find(m => m.focused) || monitorEnfocado && lm.indexOf(monitorEnfocado) >= 0 && monitorEnfocado || lm[0] || null
        espacioEnfocado = monitorEnfocado ? monitorEnfocado.activeWorkspace : null
        ventanaActiva = s.activa !== null && mv[s.activa] ? mv[s.activa] : null
        for (const o of sv.concat(se, sm)) o.destroy()
    }
}
