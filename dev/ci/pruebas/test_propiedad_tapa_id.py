"""Una propiedad no puede llamarse igual que un id del mismo archivo: dentro del archivo el nombre suelto es el id
(un objeto, siempre «verdadero»), no la propiedad. Pasó con `lista` en el lanzador (06/12/2026): la cara «lista»
se ponía siempre y las demás caras perdían la rejilla."""
import re
import unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"
ID = re.compile(r"(?:^|[{;])\s*id:\s*(\w+)\s*(?=[;}\n]|$)", re.M)
PROP = re.compile(r"property\s+(?!alias\b)[\w<>.]+\s+(\w+)")


class PropiedadTapaId(unittest.TestCase):
    def test_sin_choques(self):
        malos = []
        for p in sorted(R.rglob("*.qml")):
            t = p.read_text()
            choque = set(ID.findall(t)) & set(PROP.findall(t))
            if choque:
                malos.append(f"{p.relative_to(R)}: {sorted(choque)}")
        self.assertEqual(malos, [])


if __name__ == "__main__":
    unittest.main()
