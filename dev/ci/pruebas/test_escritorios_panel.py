"""Panel «Escritorios» (Super+Alt+E): sale todo lo que hay, se puede volver atrás y el Centro sabe cuál está puesto."""
import os, pathlib, subprocess, tempfile, unittest
R = pathlib.Path(__file__).resolve().parents[3]
P = (R / "shell/modulos/escritorios/EscritoriosPanel.qml").read_text(encoding="utf-8")


class PanelEscritorios(unittest.TestCase):
    def test_registrado(self):
        self.assertIn('nombre: "escritorios"', (R / "shell/shell.qml").read_text())
        self.assertIn('panel alternar escritorios', (R / "config/hypr/irokai-atajos.lua").read_text())
        self.assertIn('|escritorios|', (R / "config/hypr/irokai.lua").read_text())     # sin animación doble de Hyprland

    def test_se_ve_el_escritorio_detras(self):
        self.assertIn("verDetras: true", P)
        self.assertIn("cristalSolo && (verDetras ||", (R / "shell/componentes/Panel.qml").read_text())

    def test_esc_borra_antes_de_cerrar(self):
        self.assertIn("alEscapar: () =>", P)
        self.assertIn("!ventana.alEscapar()", (R / "shell/componentes/Panel.qml").read_text())

    def irokai(self, casa, *a):
        e = {"HOME": casa, "PATH": os.environ["PATH"], "LANG": "es_ES.UTF-8", "IROKAI_PRUEBAS": "1", "XDG_STATE_HOME": "", "XDG_CONFIG_HOME": ""}
        return subprocess.run([str(R / "bin/irokai"), *a], env=e, capture_output=True, text=True, timeout=60)

    def test_soltar_y_volver(self):
        with tempfile.TemporaryDirectory() as d:
            est = pathlib.Path(d, ".local/state/irokai"); est.mkdir(parents=True)
            (est / "perfil").write_text("mio\n")
            self.assertEqual(self.irokai(d, "perfil", "soltar").returncode, 0)
            self.assertFalse((est / "perfil").exists())
            s = self.irokai(d, "historial", "volver", "ultimo")
            self.assertNotEqual(s.returncode, 0); self.assertIn("vacío", s.stdout + s.stderr)

    def test_poner_un_ejemplo_suelta_el_tuyo(self):
        t = (R / "shell/servicios/Perfiles.qml").read_text()
        self.assertIn('Centro.orden(["perfil", "soltar"])', t[t.index("function punto"):t.index("function conUid")])


if __name__ == "__main__":
    unittest.main()
