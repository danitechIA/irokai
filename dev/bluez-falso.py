#!/usr/bin/env python3
"""BlueZ de mentira para probar el panel de Bluetooth en la jaula: dev/bluez-falso.py unix:path=<bus privado> [archivo].
El archivo, si se da, lleva la batería (0-100) del último aparato, el ratón."""
import dbus, dbus.service, dbus.mainloop.glib, sys
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.bus.BusConnection(sys.argv[1]); name = dbus.service.BusName("org.bluez", bus)
D, A, P = "org.bluez.Device1", "org.bluez.Adapter1", "org.freedesktop.DBus.Properties"
B = "org.bluez.Battery1"
class Obj(dbus.service.Object):
    bat = None
    def __init__(s, path, iface, props): s.path, s.iface, s.p = path, iface, props; super().__init__(bus, path)
    @dbus.service.method(P, in_signature="ss", out_signature="v")
    def Get(s, i, k): return s.bat[k] if i == B else s.p[k]
    @dbus.service.method(P, in_signature="s", out_signature="a{sv}")
    def GetAll(s, i): return s.p if i == s.iface else s.bat if i == B and s.bat else dbus.Dictionary({}, signature="sv")
    @dbus.service.method(P, in_signature="ssv")
    def Set(s, i, k, v): print("set", s.p.get("Name"), k, v, flush=True); s.pon(**{k: v})
    @dbus.service.signal(P, signature="sa{sv}as")
    def PropertiesChanged(s, i, c, inv): pass
    def pon(s, **k): s.p.update(k); s.PropertiesChanged(s.iface, dbus.Dictionary(k, signature="sv"), [])
class Dev(Obj):
    modo = "bien"
    @dbus.service.method(D, async_callbacks=("ok", "mal"))
    def Pair(s, ok, mal):
        print("Pair", s.p["Name"], flush=True)
        def fin():
            if s.modo == "falla": mal(dbus.exceptions.DBusException("Page Timeout", name="org.bluez.Error.ConnectionAttemptFailed"))
            else: s.pon(Paired=True, Bonded=True); ok()
            return False
        GLib.timeout_add(2500, fin)
    @dbus.service.method(D, async_callbacks=("ok", "mal"))
    def Connect(s, ok, mal):
        print("Connect", s.p["Name"], flush=True)
        def fin():
            if s.modo == "lejos": mal(dbus.exceptions.DBusException("br-connection-page-timeout", name="org.bluez.Error.Failed"))
            else: s.pon(Connected=True); ok()
            return False
        GLib.timeout_add(2500, fin)
    @dbus.service.method(D)
    def Disconnect(s): print("Disconnect", s.p["Name"], flush=True); s.pon(Connected=False)
    @dbus.service.method(D)
    def CancelPairing(s): print("CancelPairing", s.p["Name"], flush=True)
class Ada(Obj):
    @dbus.service.method(A)
    def StartDiscovery(s): s.pon(Discovering=True)
    @dbus.service.method(A)
    def StopDiscovery(s): s.pon(Discovering=False)
    @dbus.service.method(A, in_signature="o")
    def RemoveDevice(s, o): print("RemoveDevice", o, flush=True); d = devs.pop(str(o)); d.remove_from_connection(); raiz.InterfacesRemoved(o, [D])
class Raiz(dbus.service.Object):
    @dbus.service.method("org.freedesktop.DBus.ObjectManager", out_signature="a{oa{sa{sv}}}")
    def GetManagedObjects(s): return {dbus.ObjectPath(o.path): {o.iface: dbus.Dictionary(o.p, signature="sv"), **({B: o.bat} if o.bat else {})} for o in [ada, *devs.values()]}
    @dbus.service.signal("org.freedesktop.DBus.ObjectManager", signature="oas")
    def InterfacesRemoved(s, o, i): pass
    @dbus.service.signal("org.freedesktop.DBus.ObjectManager", signature="oa{sa{sv}}")
    def InterfacesAdded(s, o, i): pass
raiz = Raiz(bus, "/"); H = "/org/bluez/hci0"
ada = Ada(H, A, dbus.Dictionary(dict(Address="00:11:22:33:44:55", Name="pc", Alias="pc", Powered=True, Discoverable=False, Discovering=False, Pairable=True, PairableTimeout=dbus.UInt32(0), DiscoverableTimeout=dbus.UInt32(180), PowerState="on"), signature="sv"))
devs = {}
for i, (n, ic, par, modo) in enumerate([("Cascos nuevos", "audio-headphones", False, "bien"), ("Mando raro", "input-gaming", False, "falla"), ("Altavoz del salón", "audio-card", True, "lejos"), ("Ratón", "input-mouse", True, "bien")]):
    mac = f"AA:BB:CC:00:00:0{i}"; path = H + "/dev_" + mac.replace(":", "_")
    d = Dev(path, D, dbus.Dictionary(dict(Address=mac, Name=n, Alias=n, Icon=ic, Paired=par, Bonded=par, Trusted=par, Blocked=False, Connected=False, WakeAllowed=False, Adapter=dbus.ObjectPath(H)), signature="sv")); d.modo = modo; devs[path] = d
def carga():
    try: n = int(open(sys.argv[2]).read())
    except (OSError, ValueError): return True
    if n != d.bat["Percentage"]: d.bat["Percentage"] = dbus.Byte(n); d.PropertiesChanged(B, d.bat, [])
    return True
if len(sys.argv) > 2:
    d.bat = dbus.Dictionary({"Percentage": dbus.Byte(60)}, signature="sv"); carga(); GLib.timeout_add(1000, carga)
print("listo", flush=True); GLib.MainLoop().run()
