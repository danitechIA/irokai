"""Regresión 22/12/2026: shell.json leído a medias (o vacío) devolvía todos los ajustes a los de fábrica; y «cambiar de colores
cada hora» no encendía el temporizador. El comportamiento del escritorio se comprobó en la jaula; aquí se protege la lógica."""
import os, re, subprocess, tempfile, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
Q = (R / "shell/nucleo/Ajustes.qml").read_text(encoding="utf-8")


class AMedias(unittest.TestCase):
    def test_a_medias(self):
        f = re.search(r"    (function aMedias\(t\) \{.*\})\n", Q).group(1)
        js = f + '; console.log(JSON.stringify(["", " \\n", "{\\"a\\": 1", "{\\"a\\": 1}", "{}"].map(aMedias)))'
        self.assertEqual(subprocess.run(["node", "-e", js], capture_output=True, text=True).stdout.strip(), "[true,true,true,false,false]")

    def test_recibir(self):
        f = re.search(r"    (function recibir\(t\) \{.*?\n    \})\n", Q, re.S).group(1)
        js = '''let cargado, relecturas, ultimoEscrito, h; const releer = { restart() { h.push("releer") }, stop() {} };
        const aMedias = t => { if (!t.trim()) return true; try { JSON.parse(t); return false } catch (e) { return true } };
        const escribir = () => h.push("escribir"), leer = () => h.push("leer"); %s
        const p = (c, r, t) => { cargado = c; relecturas = r; ultimoEscrito = "{}"; h = []; recibir(t); return h.join() };
        console.log([p(true, 0, ""), p(true, 3, ""), p(true, 0, "{"), p(true, 3, "{"), p(true, 0, '{"a":1}'), p(true, 0, "{}"), p(false, 0, ""), p(false, 0, "{")].join("|"))''' % f
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True)
        self.assertEqual(r.stdout.strip(), "releer|escribir|releer|leer|leer||leer|leer", r.stderr)

    def test_no_se_escribe_mientras_se_espera(self):
        self.assertIn("releer.running ? temporizador.restart() : raiz.escribir()", Q)
        self.assertIn("if (cargado) { guardarLuego.restart(); return }", Q)


class Temporizador(unittest.TestCase):
    def estado(self, **v):
        with tempfile.TemporaryDirectory() as d:
            b = Path(d, "bin"); b.mkdir(); s = b / "systemctl"; s.write_text(f'#!/bin/sh\necho "$*" >> {d}/hecho\n'); s.chmod(0o755)
            subprocess.run(["bash", "-c", f'source "{R}/lib/irokai/50-wallpaper.sh"; temporizador_fondo'], check=True,
                           env={"PATH": f"{b}:/usr/bin:/bin", "HOME": d, "CFG": d, "STATE": d, "CACHE": d, "USERCFG": d, "SHARE": str(R / "share"), "WALLS": d, **v})
            return "enable" if "enable --now" in Path(d, "hecho").read_text().replace("disable", "") else "disable"

    def test_quien_lo_enciende(self):
        self.assertEqual(self.estado(), "disable")
        self.assertEqual(self.estado(COLORES_ROTAR_CADA="no", FONDO_AUTO="no"), "disable")
        for v in ({"COLORES_ROTAR_CADA": "hora"}, {"FONDO_AUTO": "30"}, {"PERFIL_NOCHE": "x"}): self.assertEqual(self.estado(**v), "enable")

    def test_sin_systemd_lo_hace_el_escritorio(self):
        """En Void, Artix o Alpine no hay temporizador: el fondo por horario no cambiaba nunca y nadie lo decía (22/12/2026)."""
        for falla, puesto, sale in ((1, "30", "si"), (1, "no", "no"), (0, "30", "no")):
            with self.subTest(falla=falla, puesto=puesto), tempfile.TemporaryDirectory() as d:
                b = Path(d, "bin"); b.mkdir(); s = b / "systemctl"; s.write_text(f"#!/bin/sh\nexit {falla}\n"); s.chmod(0o755)
                subprocess.run(["bash", "-c", f'source "{R}/lib/irokai/50-wallpaper.sh"; temporizador_fondo'], check=True,
                               env={"PATH": f"{b}:/usr/bin:/bin", "HOME": d, "CFG": d, "STATE": d, "CACHE": d, "USERCFG": d, "SHARE": str(R / "share"), "WALLS": d, "FONDO_AUTO": puesto})
                self.assertEqual(Path(d, ".horario-shell").read_text().strip(), sale)
        q = (R / "shell/servicios/Irokai.qml").read_text(encoding="utf-8")
        self.assertIn('nombre: ".horario-shell"', q); self.assertIn('[raiz.bin, "_horario"]', q)

    def test_lo_llaman(self):
        self.assertRegex((R / "lib/irokai/45-paletas.sh").read_text(), r'COLORES_ROTAR_CADA="\$2"; temporizador_fondo')
        self.assertIn('source "$CONF"; temporizador_fondo', (R / "lib/irokai/85-profiles.sh").read_text())


if __name__ == "__main__":
    unittest.main()
