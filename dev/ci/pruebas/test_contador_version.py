"""Anonymous active-users counter: counts again as soon as the version changes (the admin panel shows it the same day)."""
import pathlib
import unittest

LIB = pathlib.Path(__file__).resolve().parents[3] / "lib" / "irokai" / "92-misc.sh"


class ContadorVersion(unittest.TestCase):
    def test_marca_lleva_dia_y_version(self):
        s = LIB.read_text(encoding="utf-8")
        self.assertIn('hoy="$(date +%F) $(cat "$IROKAI_HOME/VERSION" 2>/dev/null)"', s)
        self.assertIn('[ "$(cat "$STATE/.contado" 2>/dev/null)" = "$hoy" ] && return 0', s)


if __name__ == "__main__":
    unittest.main()
