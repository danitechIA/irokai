"""Temporizadores y alarmas desde el lanzador («temporizador 10 min», «alarma 7:30»): el texto se entiende bien
(Tempo.js), el servicio los guarda y avisa con sonido, y la barra enseña la cuenta atrás."""
import shutil, subprocess, unittest
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from fuente_qml import leer as leer_qml  # noqa: E402

AQUI = Path(__file__).resolve().parent
S = AQUI.parents[2] / "shell"


class Temporizadores(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "sin node")
    def test_texto(self):
        subprocess.run(["node", str(AQUI / "lanzador_tempo.js")], check=True, capture_output=True)

    def test_piezas(self):
        self.assertIn("singleton Temporizadores 1.0 Temporizadores.qml", (S / "servicios/qmldir").read_text(encoding="utf-8"))
        t = leer_qml(S / "servicios/Temporizadores.qml")
        self.assertIn("alarm-clock-elapsed.oga", t)
        self.assertIn('"-u", "critical"', t)
        self.assertIn("/irokai/temporizadores.json", t)
        self.assertIn('" · terminó hace " + (Idioma.ingles ? Idioma.hace(', t)      # (suspendido: no «escritorio cerrado»)
        # el aviso trae su botón: «Quitar» al ponerlo y «5 min más» al sonar
        self.assertIn('"-t", "4000"], "Quitar", ', t)
        self.assertIn('"critical"], "5 min más"', t)
        self.assertIn("() => raiz.anadir(300000, t.nombre, t.etiqueta)", t)
        l = leer_qml(S / "modulos/lanzador/Lanzador.qml")
        self.assertIn("Temporizadores.anadir(tm.ms, tm.nombre, tm.etiqueta)", l)
        self.assertIn("!Tempo.leer(expr)", l)
        self.assertIn('campo.text = q.trim().indexOf("alarm") === 0 ? "alarma 7:30" : "temporizador 10 min"; panel.consulta = campo.text; return true', l)   # pista          # «t 5» no va a la calculadora
        f = (S / "modulos/centro/Filas.js").read_text(encoding="utf-8")
        self.assertIn('() => P.panel("lanzador", "temporizador ")', f)          # tarjeta del Centro
        self.assertIn('() => P.panel("rapidos", "wifi")', f)
        self.assertIn('w.startsWith(q.trim())', l)                             # («temporizador » con espacio también da la pista)
        bl = leer_qml(S / "modulos/bloqueo/Pantalla_.qml")
        self.assertIn('import "../lanzador/Tempo.js" as Tempo', bl)                  # también en la pantalla de bloqueo
        self.assertIn("Tempo.queda(Temporizadores.proximo.fin - Temporizadores.ahora)", bl)
        b = leer_qml(S / "modulos/barra/Barra.qml")
        self.assertIn('import "../lanzador/Tempo.js" as Tempo', b)
        self.assertIn("Temporizadores.proximo.fin - Temporizadores.ahora", b)


if __name__ == "__main__":
    unittest.main()
