"""Mosaico automático (05/12/2026): con «Mosaico automático» apagado, las ventanas nuevas flotan por una regla de Irokai.
Al volver a encenderlo solo se quitaba la regla y las ventanas abiertas se quedaban flotando por encima del mosaico (una
terminal grande tapaba las nuevas: «se ha quedado como detrás»). Ahora la regla marca las ventanas con la etiqueta
irokai-flotante, y al volver se devuelven al mosaico solo esas (las demás flotantes, como el volumen o imagen en imagen,
siguen igual). Las etiquetas se leen ANTES de recargar: al recargar, Hyprland las quita."""
import json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
CLIENTES = [
    {"address": "0xa", "floating": True, "pinned": False, "tags": ["irokai-flotante*"]},    # flotó por la regla → mosaico
    {"address": "0xb", "floating": False, "pinned": False, "tags": ["irokai-flotante*"]},   # ya en mosaico → nada
    {"address": "0xc", "floating": True, "pinned": False, "tags": []},                      # flota a propósito → nada
    {"address": "0xd", "floating": True, "pinned": True, "tags": ["irokai-flotante*"]},     # fijada (imagen en imagen) → nada
]


class MosaicoDevuelveFlotantes(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.mkdtemp(prefix="irokai-mosaico-")
        self.stubs = os.path.join(self.t, "stub"); os.makedirs(self.stubs)
        self.home = os.path.join(self.t, "home"); os.makedirs(self.home)
        self.log = os.path.join(self.t, "hyprctl.log")
        json.dump(CLIENTES, open(os.path.join(self.t, "clientes.json"), "w"))
        # hyprctl falso: apunta cada llamada; «clients -j» devuelve la lista solo ANTES de recargar (después, sin etiquetas)
        self.falso("hyprctl", f'''echo "$*" >> "{self.log}"
case "$1" in
  clients) if grep -q "^reload" "{self.log}"; then echo "[]"; else cat "{self.t}/clientes.json"; fi ;;
esac
exit 0''')

    def tearDown(self):
        shutil.rmtree(self.t, ignore_errors=True)

    def falso(self, nombre, cuerpo):
        p = os.path.join(self.stubs, nombre)
        open(p, "w").write(f"#!/bin/sh\n{cuerpo}\n"); os.chmod(p, 0o755)

    def mosaico(self, v):
        env = {"HOME": self.home, "PATH": f"{self.stubs}:/usr/bin:/bin", "LANG": "C.UTF-8", "TERM": "dumb", "XDG_RUNTIME_DIR": self.t,
               "IROKAI_PRUEBAS": "1", "IROKAI_HOME": str(R)}      # (sin licencia, como el resto de pruebas del CLI)
        subprocess.run(["bash", str(R / "bin/irokai"), "_mosaico", v], env=env, capture_output=True, timeout=30)
        return open(self.log).read().splitlines() if os.path.exists(self.log) else []

    def regla(self):
        return open(os.path.join(self.home, ".config/hypr/config/irokai/mosaico.lua")).read()

    def test_apagar_marca_las_flotantes(self):
        self.mosaico("no")
        self.assertIn('float = true, tag = "+irokai-flotante"', self.regla())

    def test_volver_devuelve_solo_las_de_la_regla(self):
        l = self.mosaico("si")
        quitadas = [x for x in l if 'action = "disable"' in x]
        self.assertEqual(len(quitadas), 1, l)
        self.assertIn("address:0xa", quitadas[0])
        self.assertLess(l.index("reload"), l.index(quitadas[0]))       # después de recargar (si no, la regla las volvía a flotar)
        self.assertNotIn("irokai-flotantes", self.regla())


if __name__ == "__main__":
    unittest.main()
