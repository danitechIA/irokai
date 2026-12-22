#!/usr/bin/env python3
"""Pretend music players (MPRIS) for the cage: there's no other way to press the music buttons there.

    musica-falsa.py <name> <playing|paused> [seconds of the track, 0 = live] [orders file]

Every order it gets (PlayPause, Next, Seek, LoopStatus=Track…) goes to the file, so a test can check the button did its job.
"""
import os
import sys

from gi.repository import Gio, GLib

if not os.environ.get("WAYLAND_DISPLAY") or os.environ.get("IROKAI_PRUEBAS") != "1":
    sys.exit("solo dentro de la jaula (dev/probar-compositor.sh)")
NAME, STATE = sys.argv[1], sys.argv[2]
LENGTH = int(sys.argv[3]) if len(sys.argv) > 3 else 200
LOG = sys.argv[4] if len(sys.argv) > 4 else os.devnull
XML = """<node><interface name="org.mpris.MediaPlayer2"><method name="Raise"/><method name="Quit"/>
<property name="CanQuit" type="b" access="read"/><property name="CanRaise" type="b" access="read"/><property name="HasTrackList" type="b" access="read"/>
<property name="Identity" type="s" access="read"/><property name="DesktopEntry" type="s" access="read"/>
<property name="SupportedUriSchemes" type="as" access="read"/><property name="SupportedMimeTypes" type="as" access="read"/></interface>
<interface name="org.mpris.MediaPlayer2.Player"><method name="Next"/><method name="Previous"/><method name="Pause"/><method name="PlayPause"/>
<method name="Stop"/><method name="Play"/><method name="Seek"><arg type="x" direction="in"/></method>
<method name="SetPosition"><arg type="o" direction="in"/><arg type="x" direction="in"/></method>
<property name="PlaybackStatus" type="s" access="read"/><property name="LoopStatus" type="s" access="readwrite"/>
<property name="Shuffle" type="b" access="readwrite"/><property name="Rate" type="d" access="readwrite"/><property name="Volume" type="d" access="readwrite"/>
<property name="MinimumRate" type="d" access="read"/><property name="MaximumRate" type="d" access="read"/><property name="Position" type="x" access="read"/>
<property name="Metadata" type="a{sv}" access="read"/><property name="CanGoNext" type="b" access="read"/><property name="CanGoPrevious" type="b" access="read"/>
<property name="CanPlay" type="b" access="read"/><property name="CanPause" type="b" access="read"/><property name="CanSeek" type="b" access="read"/>
<property name="CanControl" type="b" access="read"/></interface></node>"""
track = 1
start = GLib.get_monotonic_time()
P = {"PlaybackStatus": GLib.Variant("s", STATE.capitalize()), "LoopStatus": GLib.Variant("s", "None"), "Shuffle": GLib.Variant("b", False),
     "Rate": GLib.Variant("d", 1), "MinimumRate": GLib.Variant("d", 1), "MaximumRate": GLib.Variant("d", 1), "Volume": GLib.Variant("d", 1),
     "Identity": GLib.Variant("s", NAME), "DesktopEntry": GLib.Variant("s", ""), "SupportedUriSchemes": GLib.Variant("as", []),
     "SupportedMimeTypes": GLib.Variant("as", []), "HasTrackList": GLib.Variant("b", False)}


def log(line):
    with open(LOG, "a") as f:
        f.write(f"{NAME}: {line}\n")


def metadata():
    d = {"mpris:trackid": GLib.Variant("o", f"/falsa/{track}"), "xesam:title": GLib.Variant("s", f"Canción {track} de {NAME}"),
         "xesam:artist": GLib.Variant("as", [f"Grupo {track}"])}
    if LENGTH:
        d["mpris:length"] = GLib.Variant("x", LENGTH * 1_000_000)
    return GLib.Variant("a{sv}", d)


def get(_c, _s, _p, _i, prop):
    if prop == "Metadata":
        return metadata()
    if prop == "Position":
        return GLib.Variant("x", (GLib.get_monotonic_time() - start) if P["PlaybackStatus"].unpack() == "Playing" else 0)
    if prop == "CanSeek":
        return GLib.Variant("b", LENGTH > 0)
    return P[prop] if prop in P else GLib.Variant("b", True)


def changed(con, props):
    con.emit_signal(None, "/org/mpris/MediaPlayer2", "org.freedesktop.DBus.Properties", "PropertiesChanged",
                    GLib.Variant("(sa{sv}as)", ("org.mpris.MediaPlayer2.Player", props, [])))


def call(con, _s, _p, _i, method, args, inv):
    global track
    log(f"{method}{args.unpack() if args.n_children() else ''}")
    if method in ("PlayPause", "Play", "Pause", "Stop"):
        new = {"Play": "Playing", "Pause": "Paused", "Stop": "Stopped"}.get(method) or ("Paused" if P["PlaybackStatus"].unpack() == "Playing" else "Playing")
        P["PlaybackStatus"] = GLib.Variant("s", new)
        changed(con, {"PlaybackStatus": P["PlaybackStatus"]})
    elif method in ("Next", "Previous"):
        track = max(1, track + (1 if method == "Next" else -1))
        changed(con, {"Metadata": metadata()})
    inv.return_value(None)


def put(con, _s, _p, _i, prop, value):
    log(f"{prop}={value.unpack()}")
    P[prop] = value
    changed(con, {prop: value})
    return True


def ready(con, _name):
    for iface in Gio.DBusNodeInfo.new_for_xml(XML).interfaces:
        con.register_object("/org/mpris/MediaPlayer2", iface, call, get, put)


Gio.bus_own_name(Gio.BusType.SESSION, f"org.mpris.MediaPlayer2.{NAME}", Gio.BusNameOwnerFlags.NONE, ready, None, None)
GLib.MainLoop().run()
