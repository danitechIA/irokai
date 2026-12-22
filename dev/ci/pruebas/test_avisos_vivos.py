"""Avisos que cambian, que no caducan, pasajeros y con progreso (22/12/2026: el historial se quedaba en «20 %»)."""
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"
SER = (R / "servicios/Notificaciones.qml").read_text(encoding="utf-8")
EME = (R / "modulos/notificaciones/Emergentes.qml").read_text(encoding="utf-8")
AVI = (R / "modulos/notificaciones/Aviso.qml").read_text(encoding="utf-8")


class AvisosVivos(unittest.TestCase):
    def test_el_historial_guarda_el_ultimo_texto(self):
        self.assertIn("n.bodyChanged.connect(cambia)", SER)
        self.assertIn("n.summaryChanged.connect(cambia)", SER)
        self.assertIn("raiz.ponerAlDia(); delete raiz.cambiadas[e.id]", SER)      # y al cerrarse, sin esperar

    def test_los_pasajeros_no_se_guardan(self):
        self.assertLess(SER.index("if (!n.transient)"), SER.index("raiz.lista = Repetidos.poner"))

    def test_una_descarga_ocupa_un_solo_sitio(self):
        """Con «No molestar», cada tanto por ciento era una entrada nueva y echaba a los demás del historial."""
        self.assertIn("x.avanza && x.app === e.app && x.titulo === e.titulo", SER)

    def test_plazo(self):
        """0 = no caduca (norma de freedesktop); con el ratón encima espera; si la app lo cambia, vuelve a contar."""
        self.assertIn("av.noti.expireTimeout !== 0 && !av.encima", EME)
        for s in ("onBodyChanged", "onSummaryChanged", "onHintsChanged"):
            self.assertIn(f"function {s}() {{ if (plazo.running) plazo.restart(); av.copia = ventana.copiar(av.noti) }}", EME)

    def test_se_van_con_animacion(self):
        """Desaparecían en un fotograma; se quedan con lo que decían hasta salir del todo."""
        self.assertIn('lista.setProperty(i, "fuera", fuera)', EME)
        self.assertIn("n: noti || copia; viva: true", EME)
        self.assertIn("onTriggered: ventana.quitar(av.nid)", EME)
        self.assertIn("lista.count > 0) && Paneles", EME)        # la ventana espera al último

    def test_progreso_y_raton(self):
        self.assertIn('n.hints["value"]', AVI)
        self.assertNotIn("zona.containsMouse", AVI)        # sobre un botón, la píldora se encogía
        self.assertEqual(AVI.count('text: "󰂚"'), 2)       # sin icono, campana (también en la píldora)


if __name__ == "__main__":
    unittest.main()
