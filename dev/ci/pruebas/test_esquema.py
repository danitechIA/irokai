"""El esquema de ajustes (shell/nucleo/Esquema.js): coherente, valores de fábrica válidos y sin claves huérfanas en el QML."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[3]
SHELL = RAIZ / "shell"
ESQ = SHELL / "nucleo" / "Esquema.js"

JS = r"""
const fs = require('fs');
const src = fs.readFileSync(process.argv[1], 'utf8').replace(/^\.pragma library.*$/m, '');
const m = {}; new Function('exports', src + '\nexports.E = E; exports.validar = validar; exports.defecto = defecto; exports.codigoQml = codigoQml; exports.etiqueta = etiqueta;')(m);
const out = { claves: m.E.map(e => e.k), errores: [] };
const vistas = new Set();
for (const e of m.E) {
  if (vistas.has(e.k)) out.errores.push('clave repetida: ' + e.k); vistas.add(e.k);
  if (!/^[a-z][a-zA-Z0-9]*$/.test(e.k)) out.errores.push('clave con caracteres raros: ' + e.k);
  if (!['si','num','op','texto','color','dato'].includes(e.tipo)) out.errores.push('tipo desconocido: ' + e.k);
  if (e.tipo !== 'dato' && !e.oculto && !(e.p && e.s && e.i && e.t)) out.errores.push('sin p/s/i/t para el Centro: ' + e.k);
  if (e.tipo === 'num' && !(e.min < e.max && e.paso > 0)) out.errores.push('rango mal: ' + e.k);
  if (e.tipo === 'op' && !(Array.isArray(e.ops) && e.ops.length >= 2)) out.errores.push('opciones mal: ' + e.k);
  if (JSON.stringify(m.validar(e.k, m.defecto(e.k))) !== JSON.stringify(e.def)) out.errores.push('el valor de fábrica no es válido: ' + e.k);
  if (e.tipo === 'num') {
    if (m.validar(e.k, e.max + 1000) !== e.max) out.errores.push('no recorta por arriba: ' + e.k);
    if (m.validar(e.k, 'hola') !== undefined) out.errores.push('acepta texto en un número: ' + e.k);
  }
  if (e.tipo === 'op' && m.validar(e.k, '__no__') !== undefined) out.errores.push('acepta una opción que no existe: ' + e.k);
  if (String(m.etiqueta(e.k, e.def)).indexOf('[object') >= 0) out.errores.push('etiqueta ilegible: ' + e.k);
}
// auditoría 07/12/2026: «irokai ajuste poner widgets …» respondía «widgets = [object Object],[object Object]»
if (String(m.etiqueta('widgets', [{ tipo: 'dia' }, { tipo: 'sistema' }])).indexOf('[object') >= 0) out.errores.push('etiqueta de lista ilegible');
if (m.codigoQml().indexOf('QtObject') < 0) out.errores.push('codigoQml vacío');
console.log(JSON.stringify(out));
"""


@unittest.skipUnless(shutil.which("node"), "sin node")
class Esquema(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        r = subprocess.run(["node", "-e", JS, str(ESQ)], capture_output=True, text=True, timeout=30)
        assert r.returncode == 0, r.stderr
        cls.res = json.loads(r.stdout)

    def test_coherente(self):
        self.assertEqual(self.res["errores"], [])

    def test_sin_claves_huerfanas(self):
        """Cada Ajustes.a.X (o A.a.X) del QML/JS existe en el esquema: una errata daría undefined en silencio."""
        claves = set(self.res["claves"])
        usadas = set()
        for f in list(SHELL.rglob("*.qml")) + list(SHELL.rglob("*.js")):
            usadas |= set(re.findall(r"\b(?:Ajustes|A)\.a\.([a-zA-Z0-9]+)", f.read_text(encoding="utf-8")))
        self.assertEqual(sorted(usadas - claves), [])


if __name__ == "__main__":
    unittest.main()
