"""Búsqueda de apps del lanzador (servicios/Puntuar.js): sin ruido de letras sueltas, con descripción y categorías en español."""
import shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipIf(shutil.which("node") is None, "sin node")
class AppsBuscar(unittest.TestCase):
    def test_buscar(self):
        r = subprocess.run(["node", str(AQUI / "apps_buscar.js")], capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)


class SinLanzador(unittest.TestCase):
    """«org.kde.dolphin» en el tiempo de pantalla cuando la app ya no está instalada (22/12/2026)."""
    def test_nombre(self):
        import json, subprocess
        from pathlib import Path
        js = (Path(__file__).resolve().parents[3] / "shell/servicios/Puntuar.js").read_text().replace(".pragma library", "")
        r = subprocess.run(["node", "-e", js + ';console.log(JSON.stringify(["org.kde.dolphin", "com.spotify.Client", "kitty", "steam_app_570", "gimp-3.0", "Mi app.desktop", "", null].map(nombreDeClase)))'], capture_output=True, text=True, check=True)
        self.assertEqual(json.loads(r.stdout), ["Dolphin", "Spotify", "Kitty", "Steam app 570", "Gimp 3.0", "Mi app", "", ""])


@unittest.skipIf(shutil.which("node") is None, "sin node")
class AccionPrimero(unittest.TestCase):
    """«captura» abría Spectacle, que fuera de KDE solo da un error; la captura de Irokai salía la séptima (22/12/2026)."""
    def test_quien_va_primero(self):
        js = (AQUI.parents[2] / "shell/servicios/Puntuar.js").read_text(encoding="utf-8").replace(".pragma library", "")
        r = subprocess.run(["node", "-e", js + """
const a = require("assert"), spec = { name: "Spectacle", genericName: "Utilidad de capturas" }, spo = { name: "Spotify" }
a(accionPrimero("Captura de zona", "captura", spec, 0)); a(accionPrimero("Bloquear", "blo", null, 0))
a(!accionPrimero("Captura de zona", "captura", spec, 5))                 // la usa a menudo: sigue la suya
a(!accionPrimero("Captura de zona", "captura", { name: "Mi Captura" }, 0))   // una app que se llama así
a(!accionPrimero("Música", "musica", spo, 0)); a(!accionPrimero("Captura de zona", "zona", null, 0)); a(!accionPrimero("Captura de zona", "ca", null, 0))"""], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)


class SinIcono(unittest.TestCase):
    """Una ventana cuyo icono no está en ningún tema dejaba un hueco en el dock, las barras y el lanzador (22/12/2026)."""
    def test_dibujo_propio(self):
        raiz = AQUI.parents[2] / "shell"
        self.assertIn("<svg", (raiz / "datos/app.svg").read_text(encoding="utf-8"))
        self.assertIn('if (!r && (!generico || generico === "application-x-executable")) return sinIcono', (raiz / "servicios/Irokai.qml").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
