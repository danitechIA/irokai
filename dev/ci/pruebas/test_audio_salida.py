"""Ajustes rápidos → Sonido: elegir salida o entrada cambia la de verdad (wpctl set-default). Asignar solo
Pipewire.preferredDefaultAudioSink no llegaba a PipeWire y el clic no hacía nada (04/12/2026, probado con ratón real)."""
import unittest
from pathlib import Path

R = (Path(__file__).resolve().parents[3] / "shell/modulos/rapidos/VistaConexion.qml").read_text(encoding="utf-8")


class AudioSalida(unittest.TestCase):
    def test(self):
        self.assertIn('Pipewire.preferredDefaultAudioSink = modelData; Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)])', R)
        self.assertIn('Pipewire.preferredDefaultAudioSource = modelData; Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)])', R)


if __name__ == "__main__":
    unittest.main()
