"""La marca «pantalla bloqueada» (para volver a bloquear si el escritorio se reinicia) era una sola para todo el equipo:
un escritorio de pruebas que se cerró bloqueado bloqueó la pantalla de verdad al reiniciar el escritorio real
(auditoría de robustez, 05/12/2026). Ahora lleva la firma de la sesión de Hyprland."""
import unittest
from pathlib import Path

S = (Path(__file__).resolve().parents[3] / "shell/servicios/Sesion.qml").read_text(encoding="utf-8")


class BloqueoMarcaPorSesion(unittest.TestCase):
    def test_marca_por_sesion(self):
        self.assertIn('"/irokai-bloqueada-" + (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")', S)
        self.assertNotIn('+ "/irokai-bloqueada";', S)


    def test_temporales_por_sesion(self):
        """Capturas y visualizador: también por sesión (un escritorio de pruebas pisaba los del de verdad)."""
        base = Path(__file__).resolve().parents[3] / "shell"
        self.assertIn('readonly property string temporal:', (base / "servicios/Irokai.qml").read_text(encoding="utf-8"))
        for f in ("servicios/Captura.qml", "servicios/Visualizador.qml", "modulos/captura/Editor.qml"):
            t = (base / f).read_text(encoding="utf-8")
            self.assertIn("Irokai.temporal", t, f)
            self.assertNotIn('"/irokai-captura', t, f); self.assertNotIn('"/irokai-cava', t, f)


if __name__ == "__main__":
    unittest.main()
