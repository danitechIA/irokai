"""Cliente de la Tienda (share/tienda_cliente.py) contra un servidor simulado en local."""
import base64, gzip, json, os, sys, tempfile, threading, unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "share"))

JPG = b"\xff\xd8\xff\xe0" + b"x" * 20
GZ = gzip.compress(b"tar de mentira")
RECIBIDO = {}


class Falso(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _r(self, cod, cuerpo, tipo="application/json"):
        self.send_response(cod); self.send_header("Content-Type", tipo); self.end_headers(); self.wfile.write(cuerpo)
    def do_GET(self):
        RECIBIDO.setdefault("get", []).append(self.path)
        self.path = self.path.split("?")[0]
        if self.path.startswith("/tienda/lista"):
            return self._r(200, json.dumps({"presets": [{"id": "abc123", "nombre": "Zen", "etiquetas": []}, {"id": "../x", "nombre": "malo"}]}).encode())
        if self.path == "/tienda/captura/abc123": return self._r(200, JPG, "image/jpeg")
        if self.path == "/tienda/paquete/abc123": return self._r(200, GZ, "application/gzip")
        if self.path == "/tienda/paquete/raro01": return self._r(200, b"#!/bin/sh", "application/gzip")
        return self._r(404, b'{"error":"No existe"}')
    def do_POST(self):
        if self.path.startswith("/tienda/descarga/"):
            RECIBIDO["contar"] = self.path; return self._r(200, b'{"ok": true}')
        RECIBIDO["subir"] = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        return self._r(200, b'{"ok": true, "id": "nuevo1", "estado": "pendiente"}')


class TiendaCliente(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.srv = HTTPServer(("127.0.0.1", 0), Falso)
        threading.Thread(target=cls.srv.serve_forever, daemon=True).start()
        cls.url = f"http://127.0.0.1:{cls.srv.server_port}"
        cls.tmp = tempfile.TemporaryDirectory(); os.environ["XDG_CACHE_HOME"] = cls.tmp.name
        import importlib, tienda_cliente; cls.T = importlib.reload(tienda_cliente)

    @classmethod
    def tearDownClass(cls):
        cls.srv.shutdown(); cls.tmp.cleanup()

    def test_lista_con_capturas_y_sin_ids_raros(self):
        d = self.T.lista(self.url)
        self.assertEqual([p["id"] for p in d["presets"]], ["abc123"])
        self.assertTrue(Path(d["presets"][0]["captura"]).read_bytes().startswith(b"\xff\xd8"))

    def test_bajar_solo_paquetes_de_verdad(self):
        dest = Path(self.tmp.name) / "a.irokai"
        self.assertEqual(self.T.bajar(self.url, "abc123", dest), ""); self.assertEqual(dest.read_bytes(), GZ)
        self.assertNotEqual(self.T.bajar(self.url, "raro01", dest), "")
        self.assertNotEqual(self.T.bajar(self.url, "../../etc", dest), "")

    def test_subir_anonimo(self):
        """No licence: a random id of this computer, created once and reused (nothing personal in it)."""
        d = Path(self.tmp.name)
        (d / "p.irokai").write_bytes(GZ); (d / "c.jpg").write_bytes(JPG)
        r = self.T.subir(self.url, d / "st/tienda-id", d / "p.irokai", d / "c.jpg", "Mi escritorio", "desc", "oscuro, zen", "yo")
        self.assertEqual(r["estado"], "pendiente")
        s = RECIBIDO["subir"]
        self.assertNotIn("clave", s); self.assertEqual(s["etiquetas"], ["oscuro", "zen"])
        self.assertRegex(s["instancia"], r"^[0-9a-f-]{36}$")
        self.assertEqual(base64.b64decode(s["paquete"]), GZ)
        self.T.subir(self.url, d / "st/tienda-id", d / "p.irokai", d / "c.jpg", "Otra")
        self.assertEqual(RECIBIDO["subir"]["instancia"], s["instancia"])

    def test_tienda_cerrada(self):
        self.assertEqual(self.T.lista("http://127.0.0.1:9")["presets"], [])


class ProbarNoCuenta(TiendaCliente):
    def test_probar_y_contar(self):
        d = Path(self.tmp.name) / "p.irokai"
        self.assertEqual(self.T.bajar(self.url, "abc123", str(d), prueba=True), "")
        self.assertTrue(RECIBIDO["get"][-1].endswith("?prueba=1"))
        self.assertEqual(self.T.bajar(self.url, "abc123", str(d)), "")
        self.assertFalse(RECIBIDO["get"][-1].endswith("?prueba=1"))
        self.T.main(["contar", self.url, "abc123"])
        self.assertEqual(RECIBIDO["contar"], "/tienda/descarga/abc123")
        with self.assertRaises(SystemExit): self.T.main(["contar", self.url, "../x"])


if __name__ == "__main__":
    unittest.main()
