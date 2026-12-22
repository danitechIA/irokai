"""Abrir el Centro lee el estado entero: esa orden no puede arrancar un proceso por cada texto ni «powerprofilesctl» (Python) solo para mirar."""
import json, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


def funcion(archivo, nombre):
    t = (R / "lib/irokai" / archivo).read_text()
    i = t.index(f"\n{nombre}() {{") + 1
    return t[i:].split("\n", 1)[0] if t[i:].split("\n", 1)[0].rstrip().endswith("JSON") else t[i:t.index("\n}\n", i) + 3]


def bash(guion, **env):
    return subprocess.run(["bash", "-c", guion], capture_output=True, text=True, env={"PATH": "/usr/bin:/bin", "LANG": "C.UTF-8", **env}).stdout


class CentroLigero(unittest.TestCase):
    def test_escapar_sin_proceso_da_lo_mismo(self):
        f = funcion("10-desktop.sh", "jstr") + "\n" + funcion("10-desktop.sh", "jstrv")
        for t in ('normal', 'con "comillas"', 'barra \\ y \\"', 'dos\nlíneas', 'a & b / 色界', ''):
            a, b = bash(f + '\na="$T"; jstrv a; printf "%s\\x01%s" "$a" "$(jstr "$T")"', T=t).split("\x01")
            self.assertEqual(a, b); self.assertEqual(json.loads(f'"{a}"'), t.replace("\n", " "))

    def test_energia_por_dbus_y_si_no_por_la_herramienta(self):
        f = funcion("71-energy.sh", "energia_puesta")
        self.assertEqual(bash(f + "\nbusctl() { echo 's \"power-saver\"'; }; powerprofilesctl() { echo MAL; }; energia_puesta"), "power-saver\n")
        self.assertEqual(bash(f + "\nbusctl() { return 1; }; powerprofilesctl() { echo balanced; }; energia_puesta"), "balanced\n")

    def test_linea_de_un_archivo(self):
        f = funcion("72-settings.sh", "_linea")
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "a").write_text("juego\n"); (Path(d) / "b").write_text("sin salto"); (Path(d) / "c").write_text("")
            self.assertEqual(bash(f + '\nfor x in a b c no; do _linea "$D/$x" normal; echo -n "|"; done', D=d), "juego|sin salto|normal|normal|")

    def test_bucles_sin_subprocesos(self):
        c = funcion("72-settings.sh", "centro_json")
        self.assertNotIn("powerprofilesctl", c)
        self.assertNotIn("$(cat ", c)
        for l in c.splitlines():
            if "while " in l and "read -r" in l:
                self.assertNotIn("$(jstr", l.split("while ", 1)[1].split("done", 1)[0])


if __name__ == "__main__":
    unittest.main()
