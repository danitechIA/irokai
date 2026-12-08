"""Atajos de Irokai (config/hypr/irokai-atajos.lua): cada orden tiene que poder arrancar desde Hyprland.
- Hyprland no tiene ~/.local/bin en su PATH: «irokai tema alternar» (Super+Alt+T) no hacía nada → siempre R o la ruta entera.
- «uwsm app --» no entiende «VAR=1 orden»: «uwsm app -- IROKAI_AVISAR=1 …» (Super+Intro) daba «Command not found»."""
import re, shutil, unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
LUA = (REPO / "config/hypr/irokai-atajos.lua").read_text(encoding="utf-8")
R = re.search(r'local R\s*=\s*"([^"]*)"', LUA).group(1)
# programas que hay en /usr/bin de cualquier instalación de Irokai (el PATH de Hyprland no incluye ~/.local/bin)
DEL_SISTEMA = {"qs", "kitty", "hyprctl", "uwsm", "sh", "grim", "slurp", "wl-copy", "notify-send", "playerctl", "wpctl", "brightnessctl", "hyprpicker"}


def ordenes():
    for l in LUA.splitlines():
        m = re.search(r'hl\.dsp\.exec_cmd\((.+?)\)(?:,\s*\{[^}]*\})?\)\s*(?:--.*)?$', l)
        if not m:
            continue
        e = m.group(1)
        e = re.sub(r'\bR \.\. "', '"' + R, e)                     # R .. "x"  →  "<R>x"
        e = re.sub(r'"\s*\.\.\s*"', "", e)                          # "a" .. "b" → "ab"
        yield l.strip(), e.strip('"')


class AtajosOrdenes(unittest.TestCase):
    def test_hay_ordenes(self):
        self.assertGreater(len(list(ordenes())), 30)

    def test_cada_orden_arranca_desde_hyprland(self):
        for linea, orden in ordenes():
            palabras = orden.split()
            while palabras and re.match(r"^[A-Z_]+=", palabras[0]):   # VAR=valor delante: lo entiende el sh de Hyprland
                palabras.pop(0)
            prog = palabras[0]
            self.assertTrue(prog in DEL_SISTEMA or prog.startswith(("~/", "/")), f"{prog!r} no está en el PATH de Hyprland: {linea}")
            if prog == "uwsm":                                         # tras «uwsm app --» va un programa, sin VAR=
                tras = orden.split("--", 1)[1].split()
                self.assertFalse(re.match(r"^[A-Z_]+=", tras[0]), linea)

    @unittest.skipUnless(shutil.which("qs"), "sin Quickshell")
    def test_programas_del_sistema_existen(self):
        usados = {o.split()[0] for _, o in ordenes()} & DEL_SISTEMA
        for p in usados:
            self.assertTrue(shutil.which(p) or p in ("uwsm", "kitty", "hyprctl"), p)


if __name__ == "__main__":
    unittest.main()
