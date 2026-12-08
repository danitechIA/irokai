#!/bin/bash
# Prueba Irokai 3 (el escritorio nuevo) DENTRO DE UNA VENTANA, sin tocar tu escritorio de verdad.
# Se cierra cerrando la ventana (o con Ctrl+C aquí). Atajos dentro de la ventana (con ALT):
#   Alt+M Centro · Alt+Espacio buscar apps · Alt+N fondos · Alt+O Hoy · Alt+K rueda · Alt+X ajustes rápidos
#   Alt+A avisos · Alt+Tab vista general · Alt+H atajos · Alt+Esc apagar · Alt+Shift+E mover widgets · Alt+Enter terminal
#   Alt+L bloquea (para desbloquear, tu contraseña)
cd "$(dirname "$0")/.." || exit 1
R="$PWD"
export IROKAI_QS="$R/shell"
export IROKAI_PRUEBA_ARRANQUE="sh -c 'IROKAI_QS=$R/shell IROKAI_HOME=$R IROKAI_BIN=$R/bin/irokai QSG_RENDER_LOOP=basic qs -p $R/shell'"
echo "Abriendo Irokai 3 en una ventana… (Alt+M abre el Centro)"
exec dbus-run-session -- Hyprland -c "$R/dev/anidado/probar.lua" >/dev/null 2>&1
