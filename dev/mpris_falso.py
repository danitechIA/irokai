#!/usr/bin/env python3
"""Reproductor MPRIS falso «Playing» durante N segundos (para probar el widget de música sin sonido)."""
import sys
from gi.repository import Gio, GLib
XML = """<node><interface name="org.mpris.MediaPlayer2"><property name="Identity" type="s" access="read"/>
<property name="CanQuit" type="b" access="read"/><property name="CanRaise" type="b" access="read"/></interface>
<interface name="org.mpris.MediaPlayer2.Player"><property name="PlaybackStatus" type="s" access="read"/>
<property name="Metadata" type="a{sv}" access="read"/><property name="Position" type="x" access="read"/>
<property name="CanPlay" type="b" access="read"/><property name="CanPause" type="b" access="read"/>
<property name="CanGoNext" type="b" access="read"/><property name="CanGoPrevious" type="b" access="read"/>
<property name="CanControl" type="b" access="read"/><property name="CanSeek" type="b" access="read"/></interface></node>"""
PROPS = {"Identity": GLib.Variant("s", "Prueba Irokai"), "CanQuit": GLib.Variant("b", False), "CanRaise": GLib.Variant("b", False),
 "PlaybackStatus": GLib.Variant("s", "Playing"), "Position": GLib.Variant("x", 0),
 "Metadata": GLib.Variant("a{sv}", {"mpris:trackid": GLib.Variant("o", "/t/1"), "xesam:title": GLib.Variant("s", "Prueba"),
   "xesam:artist": GLib.Variant("as", ["Irokai"]), "mpris:length": GLib.Variant("x", 180000000)}),
 **{k: GLib.Variant("b", True) for k in ("CanPlay", "CanPause", "CanGoNext", "CanGoPrevious", "CanControl", "CanSeek")}}
node = Gio.DBusNodeInfo.new_for_xml(XML)
def prop(c, s, o, i, n): return PROPS.get(n)
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
for iface in node.interfaces: bus.register_object("/org/mpris/MediaPlayer2", iface, None, prop, None)
Gio.bus_own_name_on_connection(bus, "org.mpris.MediaPlayer2.irokaiprueba", 0, None, None)
GLib.timeout_add_seconds(int(sys.argv[1]), lambda: loop.quit()); loop = GLib.MainLoop(); loop.run()
