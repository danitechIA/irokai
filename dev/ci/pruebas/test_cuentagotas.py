"""El cuentagotas funciona también donde no hay hyprpicker (Debian, Ubuntu…): allí el botón no hacía nada (2026-12-22)."""
import os, re, subprocess, tempfile, unittest
from pathlib import Path
REPO = Path(__file__).resolve().parents[3]
SH = (REPO / "lib/irokai/72-settings.sh").read_text(encoding="utf-8")
FUN = "\n".join(re.search(rf"^{f}\(\) \{{.*?^\}}", SH, re.M | re.S).group(0) for f in ("color_pantalla", "cmd_color"))


def correr(d, *args, hay=(), **progs):
    for n, c in progs.items():
        p = Path(d, "bin", n.replace("_", "-")); p.parent.mkdir(exist_ok=True); p.write_text("#!/bin/sh\n" + c + "\n"); p.chmod(0o755)
    guion = ('set -o pipefail\ntiene() { case " $HAY " in *" $1 "*) ;; *) return 1 ;; esac; }; sleep() { :; }; die() { echo "$1"; exit 1; }\n'
             'como_instalar() { echo instala "$@"; }; aviso() { echo "$1|$2" > "$D/aviso"; }\n' + FUN + '\ncmd_color "$@"')
    return subprocess.run(["bash", "-c", guion, "_", *args], capture_output=True, text=True,
                          env={"PATH": f"{d}/bin:{os.environ['PATH']}", "D": d, "HAY": " ".join(hay)})


PPM = r"printf 'P6\n1 1\n255\n\022\253\315'"


class Cuentagotas(unittest.TestCase):
    def test_sin_hyprpicker_lee_el_pixel(self):
        with tempfile.TemporaryDirectory() as d:
            r = correr(d, hay=("slurp", "grim"), slurp='echo "10,20 1x1"', grim='echo "$*" > "$D/grim"; ' + PPM, wl_copy='cat > "$D/copiado"')
            self.assertEqual(r.stdout.strip(), "#12abcd", r.stderr)
            self.assertEqual(Path(d, "copiado").read_text(), "#12abcd")
            self.assertEqual(Path(d, "aviso").read_text().strip(), "Color copiado|#12abcd")
            self.assertIn("-g 10,20 1x1", Path(d, "grim").read_text())

    def test_cancelar_no_toca_el_portapapeles(self):
        for hay, progs in ((("slurp", "grim"), {"slurp": "exit 1"}), (("hyprpicker",), {"hyprpicker": "exit 1"})):
            with tempfile.TemporaryDirectory() as d:
                r = correr(d, hay=hay, wl_copy='cat > "$D/copiado"', **progs)
                self.assertEqual((r.returncode, r.stdout), (0, ""))
                self.assertFalse(Path(d, "copiado").exists())

    def test_ver_solo_lo_escribe(self):
        with tempfile.TemporaryDirectory() as d:
            r = correr(d, "ver", hay=("hyprpicker",), hyprpicker="echo '#AABBCC'", wl_copy='cat > "$D/copiado"')
            self.assertEqual(r.stdout.strip(), "#AABBCC"); self.assertFalse(Path(d, "copiado").exists())

    def test_sin_nada_dice_que_falta(self):
        with tempfile.TemporaryDirectory() as d:
            r = correr(d); self.assertEqual(r.returncode, 1); self.assertIn("instala slurp", r.stdout)

    def test_nadie_llama_a_hyprpicker_por_su_cuenta(self):
        malos = [str(p.relative_to(REPO)) for p in (REPO / "shell").rglob("*") if p.suffix in (".qml", ".js") and "hyprpicker" in p.read_text(encoding="utf-8")]
        self.assertEqual(malos, [])


if __name__ == "__main__":
    unittest.main()
