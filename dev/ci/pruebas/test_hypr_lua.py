"""Las órdenes de Hyprland en Lua que construye el escritorio (shell/servicios/Lua.js), con node."""
import shutil, subprocess, unittest
from pathlib import Path


@unittest.skipIf(shutil.which("node") is None, "sin node")
class HyprLua(unittest.TestCase):
    def test_ordenes(self):
        r = subprocess.run(["node", str(Path(__file__).with_name("hypr_lua.js"))], capture_output=True, text=True, timeout=30)
        self.assertEqual(r.returncode, 0, r.stderr)


if __name__ == "__main__":
    unittest.main()
