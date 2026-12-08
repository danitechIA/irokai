"""La tienda leía la respuesta entera, sin tope (auditoría de robustez, 05/12/2026). Ahora como mucho MAX_RESPUESTA."""
import http.server, importlib.util, tempfile, threading, unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location("tc", Path(__file__).resolve().parents[3] / "share/tienda_cliente.py")
tc = importlib.util.module_from_spec(spec); spec.loader.exec_module(tc)


class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        s.send_response(200); s.end_headers(); s.wfile.write(b"\x1f\x8b" + b"0" * 5000)

    def log_message(*a): pass


class TiendaTope(unittest.TestCase):
    def test_tope(self):
        srv = http.server.HTTPServer(("127.0.0.1", 0), H); threading.Thread(target=srv.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{srv.server_port}"
        antes = tc.MAX_RESPUESTA
        try:
            with tempfile.TemporaryDirectory() as d:
                tc.MAX_RESPUESTA = 1000
                self.assertNotEqual(tc.bajar(url, "abcdef12", d + "/a.irokai"), "")
                self.assertFalse(Path(d + "/a.irokai").exists())
                tc.MAX_RESPUESTA = 10000
                self.assertEqual(tc.bajar(url, "abcdef12", d + "/b.irokai"), "")
        finally:
            tc.MAX_RESPUESTA = antes; srv.shutdown()


if __name__ == "__main__":
    unittest.main()
