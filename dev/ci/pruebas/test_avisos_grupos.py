"""Centro de avisos (modulos/notificaciones/Grupos.js): cada app como mucho 3 avisos y «Ver N más»; desplegada, todos y «Ver menos»."""
import json, shutil, subprocess, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]


def vista(agrupada, desplegadas):
    src = (RAIZ / "shell/modulos/notificaciones/Grupos.js").read_text(encoding="utf-8").replace(".pragma library", "")
    js = src + f"\nconsole.log(JSON.stringify(vista({json.dumps(agrupada)}, {json.dumps(desplegadas)})))"
    r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=30)
    assert r.returncode == 0, r.stderr
    return json.loads(r.stdout)


@unittest.skipIf(shutil.which("node") is None, "sin node")
class AvisosGrupos(unittest.TestCase):
    L = [{"id": i, "app": "Chat"} for i in range(6)] + [{"id": 10, "app": "Firefox"}, {"id": 11, "app": "Firefox"}]

    def test_plegada(self):
        v = vista(self.L, [])
        self.assertEqual([x["id"] for x in v], [0, 1, 2, "mas:Chat", 10, 11])     # Firefox se ve sin bajar
        self.assertEqual(v[3]["mas"], 3); self.assertEqual(v[3]["app"], "Chat")    # (app: sigue en su sección)

    def test_desplegada(self):
        v = vista(self.L, ["Chat"])
        self.assertEqual([x["id"] for x in v], [0, 1, 2, 3, 4, 5, "menos:Chat", 10, 11])

    def test_tres_o_menos_sin_fila(self):
        self.assertEqual([x["id"] for x in vista(self.L[:3], [])], [0, 1, 2])
        self.assertEqual(vista([], []), [])


    def test_fila_de_acciones_solo_con_botones(self):
        aviso = (Path(__file__).resolve().parents[3] / "shell/modulos/notificaciones/Aviso.qml").read_text(encoding="utf-8")
        self.assertIn("visible: botonesAccion.count > 0", aviso)
        self.assertIn('a.identifier !== "default" && a.text !== ""', aviso)


class HistorialVivo(unittest.TestCase):
    def test_quitar_uno_no_rehace_los_demas(self):
        t = (Path(__file__).resolve().parents[3] / "shell/modulos/notificaciones/Centro.qml").read_text(encoding="utf-8")
        self.assertIn("model: ScriptModel { values: panel.filas.map(f => f.id) }", t)
        # la marca del teclado va con su aviso, no con el hueco: si llegaba otro, Supr borraba el que no era
        self.assertIn("filas.findIndex(f => f.id === marcada)", t)


if __name__ == "__main__":
    unittest.main()
