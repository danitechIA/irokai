#!/usr/bin/env bash
# ¿Despierta este comando la NVIDIA? Espera a que esté dormida, lo ejecuta y vigila 6 s.
# Uso: dev/nvidia_despierta.sh <comando…>     (para apps gráficas: ciérralas tú después)
N=$(for d in /sys/bus/pci/devices/*; do [ "$(cat $d/vendor)" = 0x10de ] && [ "$(cat $d/class)" = 0x030000 ] && echo $d/power/runtime_status; done | head -1)
[ -n "$N" ] || { echo "No hay NVIDIA"; exit 1; }
for i in $(seq 1 60); do [ "$(cat $N)" = suspended ] && { sleep 3; [ "$(cat $N)" = suspended ] && break; }; sleep 1; done
echo "antes: $(cat $N)"; "$@" </dev/null >/dev/null 2>&1 &
w=""; for i in $(seq 1 12); do [ "$(cat $N)" != suspended ] && w=DESPIERTA; sleep 0.5; done
echo "${w:-sigue dormida}"
