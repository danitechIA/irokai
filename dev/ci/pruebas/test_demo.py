"""irokai demo: pasa por los escritorios y devuelve siempre el que había, también si se corta; el historial no se llena de paradas."""
import os, shutil, signal, subprocess, tempfile, time, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class Demo(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.h = Path(t.name)
        (self.h / "bin").mkdir(); (self.h / "stub").mkdir(); (self.h / "estado/irokai").mkdir(parents=True); shutil.copytree(R / "share/idiomas", self.h / "share/idiomas")
        shutil.copy(R / "share/idioma.sh", self.h / "share"); shutil.copy(R / "bin/irokai-demo", self.h / "bin")
        for p, c in (("bin/irokai", 'echo "$*" >> "$HOME/ordenes"; [ "$1 $2" = "historial lista" ] && printf "_h-nuevo\\tAntes\\n_h-viejo\\tOtro\\n"; exit 0'),
                     ("stub/qs", 'echo "$*" >> "$HOME/ipc"; case "$*" in *obtener*) echo false ;; esac'), ("stub/sleep", 'exec /usr/bin/sleep "${LENTO:-0}"')):
            (self.h / p).write_text("#!/bin/sh\n" + c + "\n"); (self.h / p).chmod(0o755)
        self.env = {"HOME": t.name, "XDG_STATE_HOME": str(self.h / "estado"), "PATH": f"{self.h}/stub:/usr/bin:/bin", "LANG": "es_ES.UTF-8"}
        self.orden = ["bash", str(self.h / "bin/irokai-demo"), "bosque", "radio"]

    def acaba_bien(self):
        o = (self.h / "ordenes").read_text().splitlines()
        self.assertEqual(o[-1], "historial volver _h-nuevo"); self.assertIn("notificaciones noMolestar no", (self.h / "ipc").read_text())
        self.assertFalse((self.h / "estado/irokai/.demo").exists()); return o

    def test_vuelve_al_acabar(self):
        self.assertEqual(subprocess.run(self.orden, env=self.env, timeout=20).returncode, 0)
        self.assertEqual([x for x in self.acaba_bien() if x.startswith("escritorio")], ["escritorio poner bosque", "escritorio poner radio"])

    def test_vuelve_si_se_corta(self):
        p = subprocess.Popen(self.orden, env=dict(self.env, LENTO="0.4"))
        for _ in range(100):
            if "poner bosque" in ((self.h / "ordenes").read_text() if (self.h / "ordenes").exists() else ""): break
            time.sleep(0.05)
        p.send_signal(signal.SIGTERM); p.wait(10); self.assertNotIn("escritorio poner radio", self.acaba_bien())

    def test_el_historial_no_guarda_las_paradas(self):
        f = (R / "lib/irokai/85-profiles.sh").read_text(); f = f[f.index("historial_guardar() {"):]; f = f[:f.index("\n}\n") + 3]
        perfiles = self.h / "perfiles"; (perfiles / "_h-20260101-000000").mkdir(parents=True)
        def guarda(**e):
            subprocess.run(["bash", "-c", f + 'cmd_perfil() { mkdir "$PERFILES/$2"; }; historial_guardar x'], check=True,
                           env=dict(self.env, STATE=str(self.h / "estado/irokai"), PERFILES=str(perfiles), HISTORIAL_MAX="9", **e))
            return len(list(perfiles.iterdir()))
        self.assertEqual(guarda(), 1)                                   # hay uno de hace nada
        (self.h / "estado/irokai/.demo").write_text(str(os.getpid())); self.assertEqual(guarda(IROKAI_PUNTO_YA="1"), 1)      # demo en marcha
        (self.h / "estado/irokai/.demo").write_text("999999999"); self.assertEqual(guarda(IROKAI_PUNTO_YA="1"), 2)           # demo muerta: no estorba


if __name__ == "__main__": unittest.main()
