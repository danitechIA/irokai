#!/usr/bin/env python3
"""UPower de mentira (batería de portátil) para la jaula: dev/upower-falso.py unix:path=<bus privado> <archivo de órdenes>.
En el archivo, «80 bateria», «35 cargando» o «100 llena»: se lee cada medio segundo."""
import sys
from pathlib import Path

import dbus, dbus.mainloop.glib, dbus.service
from gi.repository import GLib

U, D, P = "org.freedesktop.UPower", "org.freedesktop.UPower.Device", "org.freedesktop.DBus.Properties"
ESTADO = {"cargando": 1, "bateria": 2, "llena": 4}
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.bus.BusConnection(sys.argv[1]); nombre = dbus.service.BusName(U, bus)
ordenes = Path(sys.argv[2])


class Obj(dbus.service.Object):
    def __init__(self, ruta, interfaz, props):
        self.interfaz, self.p = interfaz, props
        super().__init__(bus, ruta)

    @dbus.service.method(P, in_signature="ss", out_signature="v")
    def Get(self, i, k): return self.p[k]

    @dbus.service.method(P, in_signature="s", out_signature="a{sv}")
    def GetAll(self, i): return dbus.Dictionary(self.p if i == self.interfaz else {}, signature="sv")

    @dbus.service.signal(P, signature="sa{sv}as")
    def PropertiesChanged(self, i, c, inv): pass

    def pon(self, **k):
        self.p.update(k); self.PropertiesChanged(self.interfaz, dbus.Dictionary(k, signature="sv"), dbus.Array([], signature="s"))


class Raiz(Obj):
    @dbus.service.method(U, out_signature="ao")
    def EnumerateDevices(self): return [dbus.ObjectPath(BAT)]

    @dbus.service.method(U, out_signature="o")
    def GetDisplayDevice(self): return dbus.ObjectPath(PANT)

    @dbus.service.method(U, out_signature="s")
    def GetCriticalAction(self): return "PowerOff"

    @dbus.service.signal(U, signature="o")
    def DeviceAdded(self, o): pass

    @dbus.service.signal(U, signature="o")
    def DeviceRemoved(self, o): pass


BAT, PANT = "/org/freedesktop/UPower/devices/battery_BAT0", "/org/freedesktop/UPower/devices/DisplayDevice"


def valores(pc, estado):
    e = ESTADO[estado]
    return dict(Percentage=dbus.Double(pc), State=dbus.UInt32(e), Energy=dbus.Double(pc * .5), EnergyRate=dbus.Double(0 if e == 4 else 9.5),
                TimeToEmpty=dbus.Int64(int(pc * 190) if e == 2 else 0), TimeToFull=dbus.Int64(int((100 - pc) * 60) if e == 1 else 0),
                IconName="battery-good-symbolic")


def bateria(ruta, pc, estado):
    return Obj(ruta, D, dict(valores(pc, estado), NativePath="BAT0", Type=dbus.UInt32(2), PowerSupply=True, IsPresent=True, IsRechargeable=True, Online=False,
                             EnergyFull=dbus.Double(50), EnergyFullDesign=dbus.Double(57), EnergyEmpty=dbus.Double(0), Capacity=dbus.Double(87.7), Model="Falsa",
                             Vendor="Irokai", Serial="1", WarningLevel=dbus.UInt32(1), ChargeCycles=dbus.Int32(120)))


raiz = Raiz("/org/freedesktop/UPower", U, dict(DaemonVersion="1.90", OnBattery=True, LidIsClosed=False, LidIsPresent=True))
aparatos = [bateria(BAT, 76, "bateria"), bateria(PANT, 76, "bateria")]
antes = ""


def mirar():
    global antes
    t = ordenes.read_text().strip() if ordenes.exists() else ""
    if t and t != antes:
        antes = t; pc, estado = t.split()
        for a in aparatos: a.pon(**valores(float(pc), estado))
        raiz.pon(OnBattery=estado == "bateria")
    return True


GLib.timeout_add(500, mirar); print("listo", flush=True); GLib.MainLoop().run()
