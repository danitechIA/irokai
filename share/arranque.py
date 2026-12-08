#!/usr/bin/env python3
"""Lo que arranca solo al iniciar sesión, como el apartado «Inicio» del Administrador de tareas de Windows.
Tres orígenes, cada uno se apaga y se enciende a su manera (sin borrar nada: siempre se puede volver atrás):
  hypr     líneas hl.exec_cmd(...) de ~/.config/hypr/config/autostart.lua   → se comentan con «-- [irokai-off] »
  xdg      ~/.config/autostart/*.desktop y /etc/xdg/autostart/*.desktop      → copia del usuario con Hidden=true
  systemd  servicios y temporizadores de usuario activados                   → systemctl --user disable|enable
Lo que necesita el escritorio (Irokai, Noctalia, sonido, llavero…) sale como «necesario» y no se deja apagar.
Uso: arranque.py listar | apagar <id> | encender <id> | apps | anadir <archivo.desktop>   (salida JSON en listar/apps)"""
import glob, json, os, re, subprocess, sys

import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico
HOME = os.path.expanduser("~")
CFG = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
AUTOSTART_LUA = os.path.join(CFG, "hypr", "config", "autostart.lua")
XDG_USUARIO = os.path.join(CFG, "autostart")
XDG_SISTEMA = os.environ.get("IROKAI_XDG_SISTEMA", "/etc/xdg/autostart")
APLICACIONES = [os.path.join(HOME, ".local/share/applications"), "/usr/share/applications"]
APAGADO = "-- [irokai-off] "
NECESARIO = re.compile(r"irokai|noctalia|dbus-update-activation|pantallas|xhost|pipewire|wireplumber|xdg-user-dirs|"
                       r"gnome-keyring|p11-kit|polkit|dbus|xdg-desktop-portal|at-spi|uwsm", re.I)
EXEC = re.compile(r'^(\s*)(?:%s)?hl\.exec_cmd\("((?:[^"\\]|\\.)*)"\)(.*)$' % re.escape(APAGADO))


def escribir(p, s):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    escribir_atomico(p, s)


def programa(cmd):
    """El programa de una orden: «sleep 3 && /usr/bin/kdeconnectd --x» → kdeconnectd."""
    ultimo = re.split(r"&&|;|\|\|", cmd)[-1].split()
    ultimo = [x for x in ultimo if "=" not in x or x.startswith("/")]
    return os.path.basename(ultimo[0]) if ultimo else cmd


def memoria():
    """RAM en uso por programa (MB), sumando sus procesos."""
    try:
        out = subprocess.run(["ps", "-u", str(os.getuid()), "-o", "rss=,comm="], capture_output=True, text=True, timeout=5).stdout
    except Exception:
        return {}
    m = {}
    for l in out.splitlines():
        p = l.split(None, 1)
        if len(p) == 2 and p[0].isdigit():
            m[p[1].strip()[:15]] = m.get(p[1].strip()[:15], 0) + int(p[0]) // 1024
    return m


NOMBRES = {"irokai": "Irokai", "noctalia": "Noctalia (barra y escritorio)", "pantallas": "Pantallas de Irokai",
           "dbus-update-activation-environment": "Entorno de la sesión", "xhost": "Permisos de ventanas", "kdeconnectd": "KDE Connect",
           "irokai-gpu": "Irokai · medidor de la gráfica", "irokai-vigilar": "Irokai · vigilancia de versiones",
           "xdg-user-dirs": "Carpetas del usuario", "wireplumber": "Sonido (WirePlumber)", "gamemoded": "Modo juego (GameMode)",
           "easyeffects": "EasyEffects (ecualizador)", "syncthing": "Syncthing", "openrgb": "OpenRGB (luces)", "solaar": "Solaar (ratón y teclado Logitech)"}


# Qué es cada cosa, en palabras de alguien que no sabe Linux, y qué hacer con ella:
#   «libre» se puede apagar sin problema · «dejar» mejor no tocarlo (pide confirmación) · «necesario» no se deja apagar
EXPLICA = [   # (patrón en el nombre, la orden o el archivo, consejo, explicación)
    (r"irokai-gpu", "libre", "Irokai: mide cuánto trabaja de verdad la gráfica Intel, para el monitor del sistema (Ctrl+⇧+Esc). Gasta casi nada."),
    (r"irokai-vigilar", "dejar", "Irokai: comprueba una vez al día si llega una versión de Hyprland o de las piezas del escritorio sin probar, para avisarte antes de actualizar."),
    (r"irokai-apps|irokai-bordes|irokai-vesktop", "necesario", "Irokai: pone tus apps nuevas con los colores del fondo. Solo se despierta al instalar algo."),
    # (en Irokai 3 la barra ya no es el plugin de Noctalia: lo que lo vigilaba sobra; antes salía como «necesario»)
    (r"irokai-plugin", "libre", "De Irokai 2: vigilaba el plugin de Noctalia. Con Irokai 3 ya no hace falta, puedes apagarlo."),
    (r"irokai|noctalia|pantallas", "necesario", "Es parte de Irokai: barra, escritorio, widgets y pantallas. Sin esto no hay escritorio."),
    (r"dbus-update-activation|uwsm|xdg-user-dirs|Carpetas del usuario", "necesario", "Prepara tu sesión al entrar (carpetas, variables del sistema). Sin esto fallan otras apps."),
    (r"xhost", "necesario", "Deja que las ventanas de administración (con contraseña) se vean en tu escritorio."),
    (r"pipewire|wireplumber", "necesario", "El sonido del ordenador. Sin esto no se oye nada."),
    (r"gnome-keyring|kwallet|p11-kit", "dejar", "El llavero: guarda contraseñas de Wi‑Fi y de apps (navegador, Discord…). Si lo apagas, te las pedirán otra vez."),
    (r"polkit", "necesario", "La ventana que pide tu contraseña para tareas de administrador."),
    (r"limine-snapper|snapper", "dejar", "Copias de seguridad del sistema: te avisa de las instantáneas y de cómo volver atrás si una actualización sale mal."),
    (r"print|cups|system-config-printer", "libre", "El icono de impresoras. Si no imprimes, puedes apagarlo."),
    (r"kdeconnect", "libre", "Conecta el móvil con el PC (notificaciones, archivos). Si no lo usas, apágalo."),
    (r"fcitx", "libre", "Teclado para escribir en japonés u otros idiomas. Si solo escribes en español, apágalo."),
    (r"steam", "libre", "Abre Steam al encender. Puedes apagarlo y abrirlo tú cuando vayas a jugar: el PC arranca más ligero."),
    (r"discord|vesktop", "libre", "Abre Discord al encender. Puedes apagarlo y abrirlo cuando lo uses."),
    (r"spotify", "libre", "Abre Spotify al encender. Puedes apagarlo y abrirlo cuando lo uses."),
    (r"nm-applet|networkmanager|blueman|bluetooth", "dejar", "El icono de Wi‑Fi o Bluetooth. La barra de Irokai ya los muestra; normalmente sobra, pero si dudas déjalo."),
    (r"gamemode", "dejar", "Modo juego (Super+G): da más potencia a los juegos mientras juegas. Si no estás jugando, no gasta nada."),
    (r"easyeffects", "libre", "Ecualizador y efectos de sonido. Si no lo usas, apágalo."),
    (r"syncthing", "dejar", "Sincroniza carpetas con otros equipos. Si lo apagas, dejan de copiarse hasta que lo enciendas."),
    (r"openrgb", "libre", "Controla las luces RGB del equipo. Si no te importan, apágalo."),
    (r"solaar", "libre", "Ratón y teclado Logitech (batería, botones). Sin él siguen funcionando."),
    (r"geoclue", "libre", "Ubicación para apps que la piden. Irokai no la necesita."),
    (r"tracker|baloo", "libre", "Indexa tus archivos para buscarlos más rápido. Gasta disco y CPU al principio; puedes apagarlo."),
]


def explicar(*textos):
    t = " ".join(x for x in textos if x)
    for patron, consejo, texto in EXPLICA:
        if re.search(patron, t, re.I): return consejo, texto
    return None, None


def estado_systemd(unidades):
    """{unidad: (en_marcha, MB o None)} de una sola llamada a systemctl. Un temporizador «en marcha» es (True, 0): espera su hora."""
    if not unidades: return {}
    try:
        out = subprocess.run(["systemctl", "--user", "show", "-p", "Id,ActiveState,MemoryCurrent", "--", *unidades],
                             capture_output=True, text=True, timeout=8).stdout
    except Exception:
        return {}
    r = {}
    for bloque in out.split("\n\n"):
        d = dict(l.split("=", 1) for l in bloque.splitlines() if "=" in l)
        if not d.get("Id"): continue
        vivo = d.get("ActiveState") in ("active", "reloading", "activating")
        m = d.get("MemoryCurrent", "")
        mb = int(m) // (1024 * 1024) if m.isdigit() else 0
        r[d["Id"]] = (vivo, mb if vivo else None)
    return r


def impacto(mb):
    if mb is None: return "no está en marcha"
    return "bajo" if mb < 100 else "medio" if mb < 400 else "alto"


def desktop(p):
    d = {}
    try:
        for l in open(p, encoding="utf-8", errors="ignore"):
            if l.startswith("[") and d: break          # solo la sección [Desktop Entry]
            if "=" in l and not l.startswith("#"):
                k, v = l.rstrip("\n").split("=", 1); d.setdefault(k.strip(), v.strip())
    except OSError:
        pass
    return d


def para_hyprland(d):
    solo = [x for x in d.get("OnlyShowIn", "").split(";") if x]
    no = [x for x in d.get("NotShowIn", "").split(";") if x]
    return (not solo or "Hyprland" in solo) and "Hyprland" not in no


def listar():
    mem, items = memoria(), []
    def poner(id_, nombre, origen, activo, prog, orden="", desc="", tuya=False, vivo=None):
        # vivo: lo que dice systemd de un servicio (en marcha, MB). Antes se buscaba el nombre de la unidad entre los procesos
        # y uno de Python («irokai-gpu» → python3) salía «no está en marcha» aunque llevara horas funcionando
        mb = (vivo[1] if vivo and vivo[0] else None) if vivo is not None else mem.get((prog or "")[:15]) if activo else None
        consejo, texto = explicar(nombre, prog, orden, id_)
        if tuya and not texto:   # añadida desde «Añadir una app al inicio»: no hay nada que desaconsejar
            consejo, texto = "libre", "La añadiste tú al inicio: apágala cuando quieras."
        necesario = consejo == "necesario" or (consejo is None and bool(NECESARIO.search(orden or prog or nombre)))
        if not texto:   # lo que no conocemos: su propia descripción, y prudencia
            texto = (desc + ". " if desc else "") + "No lo conocemos: si no sabes qué es, mejor déjalo encendido."
            consejo = "dejar"
        items.append({"id": id_, "nombre": NOMBRES.get(nombre, nombre), "origen": origen, "activo": activo, "orden": orden,
                      "necesario": necesario, "consejo": "necesario" if necesario else consejo, "explica": texto,
                      "ram": mb, "impacto": "programado" if activo and vivo and vivo[0] and id_.endswith(".timer") else impacto(mb) if activo else "apagado"})
    # 1. Hyprland
    try:
        for n, l in enumerate(open(AUTOSTART_LUA, encoding="utf-8"), 1):
            m = EXEC.match(l.rstrip("\n"))
            if m and (not l.lstrip().startswith("--") or l.lstrip().startswith(APAGADO)):
                prog = programa(m.group(2))
                poner(f"hypr:{n}", prog, "Hyprland", not l.lstrip().startswith(APAGADO), prog, m.group(2))
    except OSError:
        pass
    # 2. Apps que se apuntan solas (la copia del usuario manda sobre la del sistema)
    vistos = {}
    for carpeta in (XDG_SISTEMA, XDG_USUARIO):
        for p in sorted(glob.glob(os.path.join(carpeta, "*.desktop"))):
            vistos[os.path.basename(p)] = p
    for base, p in sorted(vistos.items()):
        d = desktop(p)
        if not para_hyprland(d): continue
        activo = d.get("Hidden", "false").lower() != "true" and d.get("X-GNOME-Autostart-enabled", "true").lower() != "false"
        prog = programa(d.get("Exec", "").replace("%u", "").replace("%U", ""))
        poner(f"xdg:{base}", d.get("Name", base[:-8]), "App", activo, prog, d.get("Exec", ""), d.get("Comment", "").rstrip("."),
              d.get("X-Irokai-Anadida") == "true")
    # 3. Servicios de usuario
    try:
        out = subprocess.run(["systemctl", "--user", "list-unit-files", "--type=service,timer", "--state=enabled,disabled", "--no-legend"],
                             capture_output=True, text=True, timeout=8).stdout
    except Exception:
        out = ""
    vivos = estado_systemd([l.split()[0] for l in out.splitlines() if l.split() and "@" not in l.split()[0]])
    for l in out.splitlines():
        p = l.split()
        if len(p) < 2 or "@" in p[0]: continue
        if p[1] == "disabled" and not os.path.exists(os.path.join(CFG, "irokai", "arranque-apagados", p[0])): continue
        nombre = re.sub(r"\.(service|timer)$", "", p[0])
        poner(f"systemd:{p[0]}", nombre, "Servicio", p[1] == "enabled", nombre, p[0], descripcion(p[0]), vivo=vivos.get(p[0]))
    items.sort(key=lambda x: (x["necesario"], not x["activo"], x["nombre"].lower()))
    return items


def descripcion(unidad):
    try:
        return subprocess.run(["systemctl", "--user", "show", "-p", "Description", "--value", unidad], capture_output=True, text=True, timeout=3).stdout.strip()
    except Exception:
        return ""


def cambiar(id_, encender):
    origen, _, clave = id_.partition(":")
    item = next((x for x in listar() if x["id"] == id_), None)
    if not item: sys.exit("No existe: " + id_)
    if item["necesario"] and not encender: sys.exit("Es necesario para el escritorio: no se apaga")
    if origen == "hypr":
        lineas = open(AUTOSTART_LUA, encoding="utf-8").read().split("\n")
        i = int(clave) - 1; l = lineas[i]
        sangria = l[:len(l) - len(l.lstrip())]
        cuerpo = l.lstrip()[len(APAGADO):] if l.lstrip().startswith(APAGADO) else l.lstrip()
        lineas[i] = sangria + ("" if encender else APAGADO) + cuerpo
        escribir(AUTOSTART_LUA, "\n".join(lineas))
    elif origen == "xdg":
        destino = os.path.join(XDG_USUARIO, clave)
        fuente = destino if os.path.exists(destino) else os.path.join(XDG_SISTEMA, clave)
        s = open(fuente, encoding="utf-8", errors="ignore").read()
        s = re.sub(r"(?m)^(Hidden|X-GNOME-Autostart-enabled)=.*\n?", "", s).rstrip("\n") + "\n"
        if not encender: s += "Hidden=true\n"
        escribir(destino, s)
    elif origen == "systemd":
        r = subprocess.run(["systemctl", "--user", "enable" if encender else "disable", clave], capture_output=True, text=True)
        if r.returncode: sys.exit(r.stderr.strip() or "systemctl falló")
        marca = os.path.join(CFG, "irokai", "arranque-apagados", clave)   # para seguir mostrándolo apagado
        if encender:
            try: os.remove(marca)
            except OSError: pass
        else:
            os.makedirs(os.path.dirname(marca), exist_ok=True); open(marca, "w").close()
    print(("Encendido: " if encender else "Apagado: ") + item["nombre"] + " (se nota al volver a iniciar sesión)")


def apps():
    vistos, r = set(), []
    for carpeta in APLICACIONES:
        for p in sorted(glob.glob(os.path.join(carpeta, "*.desktop"))):
            base = os.path.basename(p)
            if base in vistos: continue
            vistos.add(base); d = desktop(p)
            if d.get("NoDisplay", "").lower() == "true" or d.get("Type") != "Application" or not d.get("Exec"): continue
            r.append({"archivo": base, "nombre": d.get("Name", base), "icono": d.get("Icon", "")})
    return sorted(r, key=lambda x: x["nombre"].lower())


def anadir(base):
    if "/" in base or not base.endswith(".desktop"): sys.exit("Archivo no válido")
    fuente = next((os.path.join(c, base) for c in APLICACIONES if os.path.exists(os.path.join(c, base))), None)
    if not fuente: sys.exit("No encuentro esa app")
    s = re.sub(r"(?m)^Hidden=.*\n?", "", open(fuente, encoding="utf-8", errors="ignore").read())
    s = s.replace("[Desktop Entry]\n", "[Desktop Entry]\nX-Irokai-Anadida=true\n", 1)   # la puso el usuario: se puede apagar sin aviso
    escribir(os.path.join(XDG_USUARIO, base), s)
    print("Añadida al inicio: " + desktop(fuente).get("Name", base))


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["listar"]: print(json.dumps(listar(), ensure_ascii=False))
    elif a[:1] == ["apps"]: print(json.dumps(apps(), ensure_ascii=False))
    elif len(a) == 2 and a[0] in ("apagar", "encender"): cambiar(a[1], a[0] == "encender")
    elif len(a) == 2 and a[0] == "anadir": anadir(a[1])
    else: sys.exit(__doc__)
