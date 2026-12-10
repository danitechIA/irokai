"""09/12/2026: Irokai es libre. Quien venía de la 2.x tenía ~/.config/irokai/licencia y el plugin «Irokai Escritorio» de
Noctalia. migrar_libre saca la licencia de la configuración (los testers pasan al canal beta) y la guarda aparte solo
para «irokai volver» a la 2.x, que no arranca sin ella. post_actualizar ya no vuelve a registrar el plugin."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fuente_cli import cli, cli_shell  # noqa: E402
import os, re, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
SRC = cli()


def funcion(n):
    return re.search(rf"(?ms)^{n}\(\) \{{.*?^\}}", SRC).group(0)


class MigrarLibre(unittest.TestCase):
    def correr(self, licencia, canal=""):
        home = tempfile.mkdtemp()
        cfg, st = Path(home, ".config/irokai"), Path(home, ".local/state/irokai")
        cfg.mkdir(parents=True); st.mkdir(parents=True)
        if licencia is not None:
            (cfg / "licencia").write_text(licencia)
        for f in ("licencia-vista", "licencia-anulada", "licencia-hasta"):
            (st / f).write_text("")
        guion = "\n".join([
            f'HOME="{home}"; USERCFG="{cfg}"; STATE="{st}"; CANAL="{canal}"',
            'conf_set() { echo "$1=$2" >> "$USERCFG/irokai.conf"; }',
            re.search(r'(?m)^LICENCIA_2X=.*$', SRC).group(0),
            funcion("migrar_libre"), "migrar_libre"])
        subprocess.run(["bash", "-c", guion], check=True, env={"PATH": "/usr/bin:/bin"})
        return Path(home), cfg, st

    def test_la_licencia_sale_de_la_configuracion_y_queda_aparte(self):
        home, cfg, st = self.correr('CLAVE="IRK1-x"\nTIPO="personal"\n')
        self.assertFalse((cfg / "licencia").exists())
        guardada = home / ".local/share/irokai/copias/licencia-2.x"
        self.assertTrue(guardada.exists())
        self.assertEqual(oct(guardada.stat().st_mode & 0o777), "0o600")
        self.assertEqual(os.listdir(st), [])
        self.assertFalse((cfg / "irokai.conf").exists())          # no era tester: canal sin tocar

    def test_los_testers_pasan_al_canal_beta(self):
        _, cfg, _ = self.correr('CLAVE="IRK1-x"\nTIPO="probador"\n')
        self.assertIn("CANAL=beta", (cfg / "irokai.conf").read_text())

    def test_no_pisa_un_canal_elegido(self):
        _, cfg, _ = self.correr('CLAVE="IRK1-x"\nTIPO="probador"\n', canal="estable")
        self.assertFalse((cfg / "irokai.conf").exists())

    def test_sin_licencia_no_hace_nada_raro(self):
        home, cfg, _ = self.correr(None)
        self.assertFalse((home / ".local/share/irokai/copias/licencia-2.x").exists())

    def test_volver_a_la_2x_devuelve_la_licencia(self):
        v = funcion("volver_version")
        self.assertIn('cp -p "$LICENCIA_2X" "$USERCFG/licencia"', v)

    def test_post_actualizar_ya_no_registra_el_plugin_de_noctalia(self):
        p = funcion("post_actualizar")
        self.assertIn("migrar_libre", p)
        self.assertNotIn("plugins source add irokai", p)
        self.assertNotIn("plugins enable irokai/escritorio", p)

    def test_nada_de_irokai_3_lee_la_licencia(self):
        resto = SRC.replace(funcion("migrar_libre"), "").replace(funcion("volver_version"), "")
        self.assertNotIn("$USERCFG/licencia", resto)

    def test_migrar_3_no_oculta_los_widgets_por_un_archivo_viejo(self):
        self.assertNotIn(".widgets-ocultos", funcion("migrar_3"))


if __name__ == "__main__":
    unittest.main()
