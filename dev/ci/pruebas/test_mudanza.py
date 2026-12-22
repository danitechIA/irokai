"""Cambiar de escritorio: lo de antes se desvanece, todo cambia sin verse y lo nuevo entra suave (sin la barra vieja en el borde nuevo)."""
import unittest
from pathlib import Path

SH = Path(__file__).resolve().parents[3] / "shell"
lee = lambda r: (SH / r).read_text(encoding="utf-8")


class Mudanza(unittest.TestCase):
    def test_todo_lo_que_cambia_se_desvanece(self):
        for r in ("modulos/barra/BarraBase.qml", "modulos/barra/Barra.qml", "modulos/dock/Dock.qml", "modulos/widgets/Widgets.qml"):
            self.assertIn("contentItem.opacity: Mudanza.asomo", lee(r), r)

    def test_los_ajustes_cambian_cuando_no_se_ve(self):
        p = lee("servicios/Perfiles.qml")
        self.assertIn("mudar(id, () => { Ajustes.ponerLook(e[4], e[8], id); widgets(id, e[6]) })", p)
        for l in p.splitlines():
            if "Ajustes.ponerLook(" in l:
                self.assertIn("mudar(", l)

    def test_siguiente_dos_veces_avanza_dos(self):
        self.assertIn("l.findIndex(e => e[0] === vigente)", lee("servicios/Perfiles.qml"))

    def test_tus_escritorios_guardados_tampoco_saltan(self):
        self.assertIn("Mudanza.llegar(() => raiz.aplicar(o, true))", lee("nucleo/Ajustes.qml"))

    def test_nunca_se_queda_invisible(self):
        m = lee("nucleo/Mudanza.qml")
        self.assertIn("finally { hueco.restart() }", m)      # aunque el cambio falle, vuelve a verse
        self.assertIn("if (Estilo.factor <= 0.01) { fn(); return }", m)

    def test_quitar_copias_encima_de_las_tarjetas(self):
        f = lee("modulos/centro/Filas.js")
        self.assertLess(f.index("d.perfilesRepetidos > 0"), f.index('add("perfiles", "MIS ESCRITORIOS"'))


if __name__ == "__main__":
    unittest.main()
