"""Al parar una grabación, el aviso lleva a su vídeo: pulsarlo lo abre (era un cartel de 1,5 s sin más) (2026-12-22)."""
import os, re, subprocess, tempfile, time, unittest
from pathlib import Path
REPO = Path(__file__).resolve().parents[3]
SH = (REPO / "lib/irokai/72-settings.sh").read_text(encoding="utf-8")
FUN = re.search(r"^grabacion_guardada\(\) \{.*?^\}", SH, re.M | re.S).group(0)


def correr(d, pulsa, archivo):
    for n, c in (("notify-send", 'printf "%s\\n" "$@" > "$D/aviso"; ' + ("echo default" if pulsa else ":")), ("xdg-open", 'echo "$1" > "$D/abierto"'), ("ffmpeg", "exit 1")):
        p = Path(d, "bin", n); p.parent.mkdir(exist_ok=True); p.write_text("#!/bin/sh\n" + c + "\n"); p.chmod(0o755)
    guion = 'tiene() { command -v "$1" >/dev/null; }; t() { echo "$1"; }; aviso() { echo "$1" > "$D/cartel"; }\n' + FUN + '\ngrabacion_guardada "$1"; r=$?; wait; exit $r'
    r = subprocess.run(["bash", "-c", guion, "_", str(archivo)], env={"PATH": f"{d}/bin:{os.environ['PATH']}", "HOME": d, "D": d, "XDG_RUNTIME_DIR": d}, capture_output=True, text=True)
    fin = time.time() + 3
    while pulsa and r.returncode == 0 and time.time() < fin and not Path(d, "abierto").exists(): time.sleep(0.05)
    if not pulsa: time.sleep(0.4)
    return r


class Guardada(unittest.TestCase):
    def test_pulsar_abre_el_video(self):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d, "mi vídeo.mp4"); f.write_text("x")
            self.assertEqual(correr(d, True, f).returncode, 0)
            self.assertEqual(Path(d, "abierto").read_text().strip(), str(f))
            self.assertIn("~/mi vídeo.mp4", Path(d, "aviso").read_text())

    def test_sin_pulsar_no_abre_nada(self):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d, "a.mp4"); f.write_text("x"); correr(d, False, f)
            self.assertTrue(Path(d, "aviso").exists()); self.assertFalse(Path(d, "abierto").exists())

    def test_vacia_no_dice_guardada(self):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d, "a.mp4"); f.write_text("")
            self.assertEqual(correr(d, True, f).returncode, 1)
            self.assertFalse(Path(d, "aviso").exists()); self.assertIn("No se pudo grabar", Path(d, "cartel").read_text())


if __name__ == "__main__":
    unittest.main()
