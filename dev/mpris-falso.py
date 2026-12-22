#!/usr/bin/env python3
"""Reproductor MPRIS de mentira para probar Irokai Shell (letras, widget de música, bloqueo) sin música de verdad.
Uso: [ARTE=imagen] [NOMBRE=firefox.instance_1] dev/mpris-falso.py [artista] [título] [segundos de inicio]   → «suena» y avanza la posición; Ctrl+C para salir."""
import os, sys, time
from gi.repository import Gio, GLib

ARTISTA = sys.argv[1] if len(sys.argv) > 1 else "Irokai Lo-Fi"
TITULO = sys.argv[2] if len(sys.argv) > 2 else "Atardecer en Kioto"
INICIO = float(sys.argv[3]) if len(sys.argv) > 3 else 30.0
XML = """<node>
 <interface name="org.mpris.MediaPlayer2"><property name="Identity" type="s" access="read"/>
  <property name="CanQuit" type="b" access="read"/><property name="CanRaise" type="b" access="read"/>
  <property name="HasTrackList" type="b" access="read"/><property name="DesktopEntry" type="s" access="read"/></interface>
 <interface name="org.mpris.MediaPlayer2.Player">
  <method name="PlayPause"/><method name="Play"/><method name="Pause"/><method name="Next"/><method name="Previous"/>
  <method name="Seek"><arg type="x" direction="in"/></method>
  <method name="SetPosition"><arg type="o" direction="in"/><arg type="x" direction="in"/></method>
  <property name="PlaybackStatus" type="s" access="read"/><property name="Metadata" type="a{sv}" access="read"/>
  <property name="Position" type="x" access="read"/><property name="CanPlay" type="b" access="read"/>
  <property name="CanPause" type="b" access="read"/><property name="CanSeek" type="b" access="read"/>
  <property name="CanGoNext" type="b" access="read"/><property name="CanGoPrevious" type="b" access="read"/>
  <property name="CanControl" type="b" access="read"/><property name="Volume" type="d" access="read"/>
 </interface></node>"""
estado = {"sonando": True, "desde": time.monotonic() - INICIO}

def pos():
    return int(((time.monotonic() if estado["sonando"] else estado["parada"]) - estado["desde"]) * 1e6)

def prop(_c, _s, _p, interfaz, nombre):
    v = {"Identity": GLib.Variant("s", "Prueba Irokai"), "CanQuit": GLib.Variant("b", False), "CanRaise": GLib.Variant("b", False),
         "HasTrackList": GLib.Variant("b", False), "DesktopEntry": GLib.Variant("s", ""),
         "PlaybackStatus": GLib.Variant("s", "Playing" if estado["sonando"] else "Paused"),
         "Metadata": GLib.Variant("a{sv}", {"mpris:trackid": GLib.Variant("o", "/org/irokai/prueba"), "xesam:title": GLib.Variant("s", TITULO), **({"mpris:artUrl": GLib.Variant("s", "file://" + os.environ["ARTE"])} if os.environ.get("ARTE") else {}),
                                             "xesam:artist": GLib.Variant("as", [ARTISTA]), "mpris:length": GLib.Variant("x", 369 * 10**6)}),
         "Position": GLib.Variant("x", pos()), "Volume": GLib.Variant("d", 1.0)}
    return v.get(nombre, GLib.Variant("b", True))

def metodo(c, _s, _p, _i, nombre, _a, inv):
    print(f"orden {nombre} {_a.unpack() if _a else ''}", flush=True)     # (para comprobar que cada botón llega)
    if nombre in ("PlayPause", "Play", "Pause"):
        antes, estado["sonando"] = estado["sonando"], not estado["sonando"] if nombre == "PlayPause" else nombre == "Play"
        if antes and not estado["sonando"]: estado["parada"] = time.monotonic()
        elif not antes and estado["sonando"]: estado["desde"] += time.monotonic() - estado["parada"]
        # (sin anunciarlo, la interfaz seguía creyendo que sonaba)
        c.emit_signal(None, "/org/mpris/MediaPlayer2", "org.freedesktop.DBus.Properties", "PropertiesChanged",
                      GLib.Variant("(sa{sv}as)", ("org.mpris.MediaPlayer2.Player", {"PlaybackStatus": GLib.Variant("s", "Playing" if estado["sonando"] else "Paused")}, [])))
    inv.return_value(None)

def con_bus(con, _n):
    nodo = Gio.DBusNodeInfo.new_for_xml(XML)
    for i in nodo.interfaces:
        con.register_object("/org/mpris/MediaPlayer2", i, metodo, prop, None)

Gio.bus_own_name(Gio.BusType.SESSION, "org.mpris.MediaPlayer2." + os.environ.get("NOMBRE", "irokaiprueba"), Gio.BusNameOwnerFlags.NONE, con_bus, None, None)
print(f"♪ sonando (de mentira): {ARTISTA} — {TITULO}", flush=True)
GLib.MainLoop().run()
