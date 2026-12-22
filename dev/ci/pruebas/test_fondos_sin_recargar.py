"""Selector de fondos ligero (04/12/2026, dev/rendimiento.py): reabrirlo no rehace la lista si no ha cambiado (costaba
~260 ms de CPU cada vez con 500 fondos) y la tarjeta central usa la copia a tamaño de pantalla, no el original de 4K."""
import json, os, subprocess, sys, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class FondosSinRecargar(unittest.TestCase):
    def test_lista_igual_no_se_toca(self):
        f = (R / "shell/servicios/Fondos.qml").read_text(encoding="utf-8")
        self.assertIn("if (fondos === raiz.ultimaLista && raiz.todos.length) { raiz.cargando = false; return }", f)
        self.assertIn('{ f: si }) : x); ultimaLista = "";', f)          # favorito: la próxima lectura cuenta
        self.assertIn('todos = todos.filter(x => x.o !== f.o); ultimaLista = "";', f)

    def test_copia_de_pantalla(self):
        with tempfile.TemporaryDirectory() as t:
            w, c = Path(t, "w/anime"), Path(t, "cache")
            w.mkdir(parents=True); (c / "miniaturas").mkdir(parents=True); (c / "pantalla/anime").mkdir(parents=True)
            for n in ("a.png", "b.png"): (w / n).write_bytes(b"x")
            (c / "pantalla/anime/a.png").write_bytes(b"x")
            env = dict(os.environ, HOME=t, XDG_CONFIG_HOME=t + "/cfg")
            o = subprocess.run([sys.executable, str(R / "share/fondos_lista.py"), str(w.parent), str(c / "miniaturas"), ""],
                               capture_output=True, text=True, env=env).stdout
            d = {x["n"]: x for x in json.loads(o)["fondos"]}
            self.assertEqual(d["a"]["g"], str(c / "pantalla/anime/a.png"))
            self.assertEqual(d["b"]["g"], "")
        m = (R / "shell/modulos/fondos/Miniatura.qml").read_text(encoding="utf-8")
        self.assertIn("(fondo.g || fondo.o)", m)

    def test_solo_la_vista_que_se_ve(self):
        s = (R / "shell/modulos/fondos/Selector.qml").read_text(encoding="utf-8")
        self.assertEqual(s.count("model: visible ? panel.lista : []"), 4)        # carrusel, panal, sesgo y rejilla
        # la posición la manda el panel: al recibir la lista la vista se ponía en el 0 y abría en el 1/455, no en tu fondo
        self.assertEqual(s.count("onCurrentIndexChanged: if (visible && count && !panel.saltar) panel.idx = currentIndex"), 3)
        self.assertIn("Binding on currentIndex { value: panel.idx; when: carrusel.count > 0 }", s)
        self.assertIn("Binding on currentIndex { value: panel.idx; when: panal.count > 0 }", s)
        self.assertIn("interval: 250; running: true;", s)
        self.assertIn("(f.g && f.g === Fondo.actual)", s)
        self.assertIn("panal.positionViewAtIndex(panel.idx, GridView.Center)", s)
        h = (R / "shell/modulos/fondos/Hexagono.qml").read_text(encoding="utf-8")
        self.assertIn("sourceSize: Qt.size(202, 233)", h)
        self.assertIn("clip: true; cacheBuffer: 160", s)      # a su tamaño, sin ampliar la miniatura      # Fondo.actual es la copia de pantalla: abría en el 1/455
        self.assertIn("highlightMoveDuration: panel.saltar ? 0 : Estilo.normal", s)   # al abrir, directo al tuyo
        self.assertIn("saltar = true; finSalto.restart()", s)


if __name__ == "__main__":
    unittest.main()
