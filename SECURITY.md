# Seguridad

## Cómo avisar de un fallo de seguridad

**No abras un *issue* público.** Usa una de estas dos vías privadas:

1. En GitHub: pestaña **Security → Report a vulnerability** de este repositorio.
2. Por correo: **irokai.support@proton.me**, con «Seguridad» en el asunto.

Cuenta qué has encontrado, cómo reproducirlo y qué versión usas (`irokai version`). Te contestaremos en unos días. Cuando haya arreglo, saldrá en una versión nueva y, si quieres, aparecerás en las notas.

## Qué entra

- Cualquier forma de que Irokai ejecute algo que no debe, lea o filtre datos tuyos, o deje tu sesión sin bloquear.
- Actualizaciones que se puedan suplantar.
- Fallos en los scripts que se ejecutan con `sudo` (los marca el instalador y piden tu contraseña).

No entran los fallos de Hyprland, Quickshell u otros programas que Irokai instala: avísalos en su proyecto.

## Versiones con arreglos

Solo la última versión publicada. Actualiza con `irokai actualizar`.
