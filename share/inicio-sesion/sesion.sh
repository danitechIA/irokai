#!/bin/sh
# 色界 Irokai · lo que greetd ejecuta para la pantalla de inicio de sesión.
# Red de seguridad: si la de Irokai no arranca (sale con error en menos de 15 s), se abre la que había antes.
inicio=$(date +%s)
Hyprland -c /usr/share/irokai-greeter/hyprland.lua >/dev/null 2>&1
rc=$?
if [ "$rc" -ne 0 ] && [ $(( $(date +%s) - inicio )) -lt 15 ] && [ -s /etc/irokai-greeter/anterior ]; then
    logger -t irokai-greeter "La pantalla de Irokai no arrancó (código $rc): se usa la anterior"
    exec sh -c "$(cat /etc/irokai-greeter/anterior)"
fi
exit "$rc"
