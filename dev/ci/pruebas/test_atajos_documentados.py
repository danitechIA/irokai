"""09/12/2026: el README y la guía (también la de la web) enseñaban atajos de la 2.x (Super+F7…F10, Super+F1)
y algunos que ya hacían otra cosa. Cada atajo que documentan tiene que existir en la configuración de Hyprland."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]
TECLA = {"↓": "Down", "↑": "Up", "←": "Left", "→": "Right", "Esc": "Escape", "Enter": "Return", "Espacio": "Space",
         "º": "masculine", "ImprPant": "Print", "Ctrl": "CONTROL", ".": "period"}


def normal(combo):
    partes = [TECLA.get(p.strip(), p.strip()) for p in combo.split("+")]
    mods = sorted(p.upper() for p in partes[:-1])
    return " + ".join(mods + [partes[-1].upper()])


def definidos():
    textos = [(R / "config/hypr/irokai-atajos.lua").read_text(), (R / "share/base-hypr/config/binds.lua").read_text()]
    hechos = set()
    for t in textos:
        for m in re.finditer(r'(?:hl\.bind|tomar)\(\s*(?:(?:mod|mainMod) \.\. )?"([^"]+)"', t):
            k = m.group(1).lstrip(" +")
            k = k if k.startswith("SUPER") or not m.group(0).count("..") else "SUPER + " + k
            hechos.add(normal(k))
    hechos |= {normal(f"SUPER + {n}") for n in range(1, 10)} | {normal(f"SUPER + SHIFT + {n}") for n in range(1, 10)}
    return hechos


class AtajosDocumentados(unittest.TestCase):
    def test_readme(self):
        hechos, malos = definidos(), []
        uso = (R / "README.md").read_text().split("## Uso rápido", 1)[1].split("\n## ", 1)[0]
        for fila in re.findall(r"^\| `([^|]+?)` \|", uso, re.M):
            for combo in re.findall(r"`?(Super[^`/]*)`?", fila.replace("` / `", "`/`")):
                if normal(combo) not in hechos:
                    malos.append(combo)
        self.assertEqual(malos, [])

    def test_guia_atajos_de_irokai(self):
        hechos, malos = definidos(), []
        g = (R / "docs/guia/index.html").read_text()
        for celda in re.findall(r'<tr class="nuevo"><td>((?:<kbd>[^<]+</kbd>\+?)+)</td>', g):
            combo = "+".join(re.findall(r"<kbd>([^<]+)</kbd>", celda))
            if normal(combo) not in hechos:
                malos.append(combo)
        self.assertEqual(malos, [])

    def test_sin_teclas_de_la_2x(self):
        self.assertNotRegex((R / "README.md").read_text(), r"`Super \+ (Shift \+ )?F\d+`")


if __name__ == "__main__":
    unittest.main()
