"""Hyprland 0.57 dumps core on "--verify-config" if the config creates a timer while loading (there are no displays
when it only checks). The full CI (install on Arch/CachyOS) then said "Hyprland rejects the configuration". Any
timer created at load time has to be behind a "there are displays" check."""
import re, unittest, pathlib
R = pathlib.Path(__file__).resolve().parents[3] / "config/hypr"


class SinTimerAlValidar(unittest.TestCase):
    def test_ordenar_luego_solo_con_pantallas(self):
        t = (R / "irokai-atajos.lua").read_text()
        f = re.search(r"local function ordenar_luego\(\)(.*?)\nend", t, re.S).group(1)
        self.assertIn("#ms > 0", f)
        self.assertLess(f.index("#ms > 0"), f.index("hl.timer"))


if __name__ == "__main__":
    unittest.main()
