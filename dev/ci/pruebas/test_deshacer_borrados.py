"""Vaciar los avisos y quitar una tarea se deshacen durante unos segundos (2026-12-22)."""
import re, subprocess, unittest
from pathlib import Path
REPO = Path(__file__).resolve().parents[3]
AV = (REPO / "shell/servicios/Notificaciones.qml").read_text(encoding="utf-8")
TA = (REPO / "shell/componentes/ListaTareas.qml").read_text(encoding="utf-8")


def funciones(texto, *nombres): return "\n".join(re.search(r"^ *(function %s\(.*\}) *$" % n, texto, re.M).group(1) for n in nombres)


def node(caso, js):
    r = subprocess.run(["node", "-e", 'const a = require("assert");' + js], capture_output=True, text=True); caso.assertEqual(r.returncode, 0, r.stderr)


class Deshacer(unittest.TestCase):
    def test_avisos(self):
        node(self, "let lista=[1,2],limpiados=[];const t={restart(){},stop(){}},guardar=t,olvidarLimpiados=t;function retirar(){}\n" + funciones(AV, "limpiar", "recuperar") + """
limpiar(); a.deepEqual(lista, []); limpiar(); lista = [3]; recuperar(); a.deepEqual(lista, [3,1,2]); recuperar(); a.deepEqual(lista, [3,1,2])""")

    def test_tareas_vuelven_a_su_sitio(self):
        node(self, "let tareas=['a','b','c'],quitada=null;const olvidarQuitada={restart(){},stop(){}};function guardar(l){tareas=l}\n" + funciones(TA, "quitar", "deshacer") + """
quitar(1); a.deepEqual(tareas, ['a','c']); deshacer(); a.deepEqual(tareas, ['a','b','c']); deshacer(); a.deepEqual(tareas, ['a','b','c'])""")

    def test_no_se_comparan_objetos_del_repetidor(self):      # modelData es una copia: con === no se quitaba ni se marcaba nada
        self.assertNotRegex(TA, r"(alternar|quitar)\(fila\.modelData\)")
        node(self, "let tareas=[{t:'a',h:false},{t:'a',h:false}];function guardar(l){tareas=l}\n" + funciones(TA, "alternar") + "alternar(1); a.deepEqual(tareas.map(x => x.h), [false, true])")

    def test_habito_vuelve_con_su_historia(self):
        ha = (REPO / "shell/modulos/widgets/HabitosW.qml").read_text(encoding="utf-8")
        node(self, "let habitos=[{n:'a',d:[1]},{n:'b',d:[2,3]}],quitado=null;const olvidarQuitado={restart(){},stop(){}};function guardar(l){habitos=l}\n" + funciones(ha, "quitar", "deshacer") + """
quitar(1); a.equal(habitos.length, 1); deshacer(); a.deepEqual(habitos[1], {n:'b',d:[2,3]}); deshacer(); a.equal(habitos.length, 2)""")

    def test_fondo_favorito_y_oculto(self):
        fo = (REPO / "shell/servicios/Fondos.qml").read_text(encoding="utf-8")
        cuerpo = re.search(r"function mostrarUltimo\(\) \{.*?\n    \}", fo, re.S).group(0)
        node(self, "let todos=[{o:'a',f:false},{o:'b',f:false},{o:'c',f:false}],ocultados=[],ultimaLista='';const Quickshell={execDetached(){}},Irokai={bin:''};\n" + funciones(fo, "marcarFavorito", "ocultar") + cuerpo + """
const antes = todos[1]; marcarFavorito(antes); a(todos[1].f); a.notStrictEqual(todos[1], antes)      // el mismo objeto no avisaba a la pantalla
ocultar(todos[1]); ocultar(todos[1]); a.deepEqual(todos.map(x => x.o), ['a']); a.equal(mostrarUltimo().o, 'c'); mostrarUltimo(); a.deepEqual(todos.map(x => x.o), ['a','b','c']); a.equal(mostrarUltimo(), null)""")


if __name__ == "__main__":
    unittest.main()
