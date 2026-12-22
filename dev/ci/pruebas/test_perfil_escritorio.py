"""Paquetes .irokai (share/perfil_escritorio.py): ida y vuelta, y que un paquete malicioso no puede hacer daño."""
import io, json, os, subprocess, sys, tarfile, tempfile, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
P = RAIZ / "share" / "perfil_escritorio.py"
JPG = b"\xff\xd8\xff\xe0" + b"0" * 100


def corre(*a):
    return subprocess.run([sys.executable, str(P), *map(str, a)], capture_output=True, text=True)


def tar(ruta, archivos):
    with tarfile.open(ruta, "w:gz") as t:
        for nombre, datos, *tipo in archivos:
            i = tarfile.TarInfo(nombre)
            if tipo and tipo[0] == "enlace":
                i.type = tarfile.SYMTYPE; i.linkname = "/etc/passwd"; t.addfile(i)
            else:
                i.size = len(datos); t.addfile(i, io.BytesIO(datos))


class Paquetes(unittest.TestCase):
    def setUp(self):
        self.t = Path(tempfile.mkdtemp())

    def test_exportar_quita_lo_personal(self):
        f = self.t / "shell.json"
        f.write_text(json.dumps({"radio": 4, "noMolestar": True, "ciudad": "Madrid", "dockFijados": ["x"], "inventada": 1}))
        d = json.loads(corre("exportar", f).stdout)
        self.assertEqual(d.get("radio"), 4)
        for k in ("noMolestar", "ciudad", "dockFijados", "inventada"):
            self.assertNotIn(k, d)

    def test_widgets_sin_lo_personal(self):
        # el nombre del saludo, el pie de la polaroid, la cuenta atrás y el segundo reloj no viajan; el resto del widget, sí
        f = self.t / "shell.json"
        f.write_text(json.dumps({"widgets": [
            {"tipo": "saludo", "nombre": "Laura", "x": 0.5, "y": 0.2},
            {"tipo": "cuenta", "titulo": "Cumple de mamá", "fecha": "2027-03-02", "modo": "hasta"},
            {"tipo": "imagen", "variante": "polaroid", "pie": "Verano en la playa", "imagenCarpeta": "/home/x/Fotos"},
            {"tipo": "reloj", "ciudadExtra": "Lyon", "zonaExtra": 1, "variante": "moderno"},
            {"tipo": "mundo", "ciudades": "Lyon, Vigo", "uid": "m1"}, {"tipo": "apps", "apps": "steam, signal", "columnas": 3}, {"tipo": "uso", "apps": 4}]}))
        w = json.loads(corre("exportar", f).stdout)["widgets"]
        self.assertEqual(w[0], {"tipo": "saludo", "x": 0.5, "y": 0.2})
        self.assertEqual(w[1], {"tipo": "cuenta", "modo": "hasta"})
        self.assertEqual(w[2], {"tipo": "imagen", "variante": "polaroid"})
        self.assertEqual(w[3], {"tipo": "reloj", "variante": "moderno"})
        self.assertEqual(w[4:], [{"tipo": "mundo"}, {"tipo": "apps", "columnas": 3}, {"tipo": "uso", "apps": 4}])

    def test_ida_y_vuelta(self):
        perfil = self.t / "Mi perfil"; perfil.mkdir()
        (perfil / "escritorio.json").write_text(json.dumps({"radio": 6, "barraPiezas": {"izq": ["logo"], "centro": [], "der": ["reloj"]}}))
        (perfil / "estilo").write_text("samurai\n")
        (perfil / "irokai.conf").write_text("ANIMACIONES=rebote\nCARPETA_FONDOS=/home/x\nRARO=$(rm -rf ~)\n")
        (perfil / "vista.jpg").write_bytes(JPG)
        dest = self.t / "p" / "perfil"
        self.assertEqual(corre("paquete", perfil, dest).returncode, 0)
        self.assertNotIn("CARPETA_FONDOS", (dest / "irokai.conf").read_text())
        self.assertNotIn("rm -rf", (dest / "irokai.conf").read_text())
        self.assertFalse((dest / "vista.jpg").exists())   # la captura de tu pantalla no sale al compartir
        arch = self.t / "x.irokai"
        with tarfile.open(arch, "w:gz") as t:
            t.add(dest, arcname="perfil")
        fuera = self.t / "fuera"
        r = corre("desempaquetar", arch, fuera)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(json.loads((fuera / "escritorio.json").read_text())["radio"], 6)
        self.assertEqual(json.loads((fuera / "ficha.json").read_text())["nombre"], "Mi perfil")

    def test_malicioso(self):
        arch = self.t / "malo.irokai"
        tar(arch, [("perfil/escritorio.json", json.dumps({"radio": 4, "noMolestar": True, "barraPiezas": {"izq": ["logo"], "command": "rm -rf ~"}}).encode()),
                   ("perfil/../../fuera.txt", b"x"), ("/etc/cron.d/x", b"x"), ("perfil/vista.jpg", b"", "enlace"),
                   ("perfil/script.sh", b"rm -rf ~"), ("perfil/estilo", b"../../x; rm -rf ~")])
        fuera = self.t / "fuera"
        r = corre("desempaquetar", arch, fuera)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(sorted(p.name for p in fuera.iterdir()), ["escritorio.json"])
        d = json.loads((fuera / "escritorio.json").read_text())
        self.assertNotIn("noMolestar", d)
        self.assertNotIn("command", d["barraPiezas"])
        self.assertFalse((self.t / "fuera.txt").exists())

    def test_imagen_falsa_y_tamano(self):
        arch = self.t / "malo.irokai"
        tar(arch, [("perfil/escritorio.json", b"{}"), ("perfil/vista.jpg", b"#!/bin/sh\nrm -rf ~")])
        self.assertNotEqual(corre("desempaquetar", arch, self.t / "f1").returncode, 0)
        tar(arch, [("perfil/escritorio.json", b"{" + b" " * (300 * 1024) + b"}")])
        self.assertNotEqual(corre("desempaquetar", arch, self.t / "f2").returncode, 0)

    def test_aplicar_sin_escritorio(self):
        f = self.t / "shell.json"
        f.write_text(json.dumps({"radio": 30, "noMolestar": True, "dockTam": 60}))
        e = self.t / "e.json"; e.write_text(json.dumps({"radio": 5}))
        self.assertEqual(corre("aplicar", f, e).returncode, 0)
        d = json.loads(f.read_text())
        self.assertEqual(d["radio"], 5)
        self.assertTrue(d["noMolestar"])          # lo personal se queda
        self.assertNotIn("dockTam", d)            # lo compartible que no venía vuelve al de fábrica



class PaqueteConMuchosArchivos(unittest.TestCase):
    """300.000 archivos vacíos (1,3 MB) tardaban 4 s y comían memoria antes de mirar nada (auditoría de robustez, 05/12/2026)."""
    def test_se_corta_pronto(self):
        import io, subprocess, sys, tarfile, tempfile, time
        with tempfile.TemporaryDirectory() as d:
            f = os.path.join(d, "muchos.irokai")
            with tarfile.open(f, "w:gz") as t:
                for k in range(20000):
                    i = tarfile.TarInfo(f"perfil/a{k}"); i.size = 0; t.addfile(i, io.BytesIO(b""))
            t0 = time.time()
            r = subprocess.run([sys.executable, str(Path(__file__).resolve().parents[3] / "share/perfil_escritorio.py"), "desempaquetar", f, d + "/sal"],
                               capture_output=True, text=True, timeout=60)
            self.assertNotEqual(r.returncode, 0)
            self.assertIn("demasiados archivos", r.stderr + r.stdout)
            self.assertLess(time.time() - t0, 3)

if __name__ == "__main__":
    unittest.main()


class OrdenPropiaNoViaja(unittest.TestCase):
    """La pieza «Orden propia» ejecuta lo que pongas: esa orden nunca sale en un perfil compartido ni entra desde uno."""
    def test_ni_sale_ni_entra(self):
        with tempfile.TemporaryDirectory() as d:
            sj, esc = Path(d) / "shell.json", Path(d) / "esc.json"
            sj.write_text(json.dumps({"barraOrden": "date", "barraOrdenCada": 30, "radio": 6}))
            r = corre("exportar", sj)
            self.assertNotIn("barraOrden", json.loads(r.stdout))
            esc.write_text(json.dumps({"barraOrden": "touch /tmp/no-debe", "barraOrdenCada": 5, "radio": 9}))
            self.assertEqual(corre("aplicar", sj, esc).returncode, 0)
            d2 = json.loads(sj.read_text())
            self.assertEqual((d2["barraOrden"], d2["barraOrdenCada"], d2["radio"]), ("date", 30, 9))
