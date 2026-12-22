"""Paneles fluidos (05/12/2026, dev/fps.py): el cristal de los paneles lo hace el shell con una captura desenfocada al abrir,
no Hyprland. Con la regla de capa «blur» en los paneles de pantalla completa, cada fotograma del scroll volvía a
desenfocar toda la pantalla y la Intel no pasaba de ~45 fps (tirones de 50-70 ms); sin ella, 143 fps."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
LUA = (R / "config/hypr/irokai.lua").read_text(encoding="utf-8")
PANEL = (R / "shell/componentes/Panel.qml").read_text(encoding="utf-8")
PANELES = ["rapidos", "lanzador", "centro", "notificaciones", "hoy", "rueda", "sesion", "fondos", "sistema", "vista", "atajos",
           "cambiador", "imagenes", "letras", "escritorios"]


class PanelesCristalPropio(unittest.TestCase):
    def test_hyprland_no_desenfoca_los_paneles(self):
        for regla in re.findall(r"hl\.layer_rule\(\{.*?\}\)\n", LUA, re.S):
            m = re.search(r'namespace = "\^irokai-\(([^)]*)\)\$"', regla)
            if m and "blur = true" in regla:
                for p in PANELES:
                    self.assertNotIn(p, m.group(1).split("|"), f"irokai-{p} con blur de Hyprland")
        # y siguen sin la animación de Hyprland
        self.assertRegex(LUA, r'name = "irokai-paneles".*no_anim = true')

    def test_captura_una_vez(self):
        self.assertIn("live: false; paintCursor: false", PANEL)
        self.assertNotIn("captureFrame()\n", PANEL)       # captura sola; llamarla a mano llegaba antes de tiempo
        self.assertIn("captureSource: ventana.abierto && ventana.cristalPropio && ventana.capturar ? ventana.screen : null", PANEL)
        self.assertIn("readonly property bool cristalPropio: Rendimiento.vidrioPanel", PANEL)
        self.assertIn("layer.enabled: visible", PANEL)          # el desenfoque se calcula una vez, no en cada fotograma

    def test_sin_desenfoque_del_compositor_se_lee(self):
        """niri, sway y labwc no desenfocan: barra, dock y avisos casi opacos; los paneles siguen con su cristal (22/12/2026)."""
        REND = (R / "shell/nucleo/Rendimiento.qml").read_text(encoding="utf-8")
        TAR = (R / "shell/componentes/Tarjeta.qml").read_text(encoding="utf-8")
        self.assertIn("readonly property bool vidrio: vidrioPanel && Escena.hyprland", REND)
        self.assertIn("conCristal: cristalPropio && hayFoto", PANEL)
        self.assertIn("QsWindow.window.conCristal", TAR)

    def test_pausa_el_desenfoque_mientras_tapa(self):
        REND = (R / "shell/nucleo/Rendimiento.qml").read_text(encoding="utf-8")
        self.assertIn("onTapaChanged: Rendimiento.tapar(tapa)", PANEL)
        self.assertIn("if (tapa) Rendimiento.tapar(false)", PANEL)          # si se destruye abierto, lo devuelve
        self.assertIn("function desenfoqueHyprSet(v) { if (!desenfoquePausado)", REND)   # sin bucle: la pausa no apaga el cristal
        self.assertIn(".desenfoque-pausado", REND)                          # si el shell muere en pausa, al arrancar lo quita
        self.assertIn("_pausaInvalida = true", REND)                        # modo juego/recarga durante la pausa: no lo pisa
        # un solo proceso en orden: abrir y cerrar muy deprisa no deja el desenfoque apagado (auditoría de robustez)
        self.assertIn("Process { id: aplicaBlur; onExited: _lanzarBlur() }", REND)
        self.assertNotIn("execDetached([\"sh\", \"-c\", \"touch", REND)


if __name__ == "__main__":
    unittest.main()
