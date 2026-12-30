"""Pressing a button in the Centre must not rebuild the whole menu (14/12/2026: «Fondo del dock» hid a row and every
row was destroyed and cascaded in again, moving the menu under the pointer)."""
import os, unittest
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
C = os.path.join(REPO, "shell", "modulos", "centro")

class SinRefresco(unittest.TestCase):
    def test_secciones_iguales_se_reutilizan(self):
        s = open(os.path.join(C, "CentroPanel.qml")).read()
        self.assertIn("ps[sec] = viejo[sec]", s)                       # unchanged sections keep their array
        self.assertIn('if (ss.join("\\n") !== secciones.join("\\n")) secciones = ss', s)
    def test_cascada_solo_al_abrir_cambiar_o_buscar(self):
        s = open(os.path.join(C, "CentroPanel.qml")).read()
        for donde in ("onPestanaChanged: { rumbo(); cambioPestana.restart(); entradaAnimada()", "onBuscaChanged: { entradaAnimada()", "animar: panel.animarEntrada"):
            self.assertIn(donde, s)
        f = open(os.path.join(C, "Fila.qml")).read()
        self.assertIn("Component.onCompleted: if (animar) { opacity = 0; aparecer.start() }", f)
    def test_reabrir_no_esconde_lo_que_ya_estaba(self):
        """Closed, the Centre stays loaded: an opacity bound to the entrance flag hid every row on reopening for ~1 s (30/12/2026)."""
        for a in ("Fila.qml", "CentroPanel.qml"):
            self.assertNotRegex(open(os.path.join(C, a)).read(), r"opacity:\s*(panel\.)?animar\w*\s*\?")



class DockClic(unittest.TestCase):
    def test_ventana_activa_solo_en_el_escritorio_visible(self):
        """Clicking kitty in the dock from an empty workspace minimised it instead of going to it (14/12/2026)."""
        s = open(os.path.join(REPO, "shell", "servicios", "Dock.qml")).read()
        self.assertIn("a.workspace.id === ws.id ? a : null", s)
if __name__ == "__main__": unittest.main()
