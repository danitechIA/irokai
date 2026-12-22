"""El dock tiene tres formas (cristal, losetas, estante), tres marcas de app abierta y un globo con los avisos nuevos de cada app."""
import json, re, shutil, subprocess, unittest
from pathlib import Path
S = Path(__file__).resolve().parents[3] / "shell"
D = (S / "modulos/dock/Dock.qml").read_text(encoding="utf-8")
V = (S / "servicios/Dock.qml").read_text(encoding="utf-8")
E = (S / "nucleo/Esquema.js").read_text(encoding="utf-8")

class Caras(unittest.TestCase):
    def test_de_pie_el_estante_es_cristal_entero(self):
        """Media balda a un lado de la pantalla cortaba los iconos por la mitad (escritorio Faro)."""
        self.assertIn('vert && Ajustes.a.dockCara === "estante" ? "cristal"', D)

    def test_cada_opcion_se_dibuja(self):
        for k, resto in (("dockCara", D), ("dockMarca", D)):
            linea = next(l for l in E.split("\n") if f'k: "{k}"' in l)
            for v in re.findall(r'\["(\w+)", "', linea.split("ops:")[1]):
                if v != "puntos": self.assertIn(f'=== "{v}"', resto, (k, v))
        self.assertIn('pegado || !Ajustes.a.dockFondo ? "" : vert &&', D)
    def test_un_look_no_deja_la_del_anterior(self):
        self.assertIn('"dockCara", "dockMarca"', (S / "nucleo/Looks.js").read_text(encoding="utf-8"))

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_avisos(self):
        c = re.search(r"readonly property var avisos: (\{.*?\n    \})\n", V, re.S).group(1)
        js = ("const Ajustes = {a: {dockAvisos: true}}, arranque = 100, vistaEn = {fx: 200}, idDe = c => c, f = (l, delante) => { const Notificaciones = {lista: l};" + c[1:-1] + "};"
              "const n = (app, hora, entrada) => ({app, hora, entrada});"
              "console.log(JSON.stringify([f([n('fx', 300), n('Fx', 250, 'fx'), n('fx', 150), n('k', 120), n('k', 90)], ''), f([n('fx', 300), n('k', 120)], 'fx')]))")
        r = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r, [{"fx": 2, "k": 1}, {"k": 1}])     # (ni los ya vistos, ni los de otra sesión, ni los de la app que tienes delante)

class IconosQueSeQuedan(unittest.TestCase):
    def test_abrir_una_app_no_rehace_los_demas(self):
        """Con una lista corriente, abrir o cerrar una app sin fijar rehacía todos los iconos del dock."""
        t = (Path(__file__).resolve().parents[3] / "shell/modulos/dock/Dock.qml").read_text(encoding="utf-8")
        self.assertIn("model: ScriptModel { values: S.Dock.ids }", t)
        self.assertIn("property real nace: caja.asentado ? 0 : 1", t)


if __name__ == "__main__": unittest.main()
