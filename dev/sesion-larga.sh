#!/usr/bin/env bash
# Sesión larga de Irokai 3 en el PC del autor: ¿crece la memoria, se dispara la CPU o aparecen errores tras horas de uso,
# suspensiones y cambios de fondo? Toma una muestra cada 5 min (casi no gasta) y la apunta en un TSV.
#   dev/sesion-larga.sh empezar [horas]   en segundo plano (systemd-run --user), 24 h por defecto
#   dev/sesion-larga.sh informe           resumen: tendencia de memoria, picos de CPU, errores, reinicios, suspensiones
#   dev/sesion-larga.sh parar
#   dev/sesion-larga.sh muestrear [horas] (lo que lanza «empezar»)
set -uo pipefail
EST="${XDG_STATE_HOME:-$HOME/.local/state}/irokai"; mkdir -p "$EST"
TSV="$EST/sesion-larga.tsv"; ERR="$EST/sesion-larga-errores.log"
UNIDAD=irokai-sesion-larga
PASO="${SESION_PASO:-300}"

pid_shell() { pgrep -f "qs -c irokai" | head -1; }
log_shell() { local p; p="$(pid_shell)"; [ -n "$p" ] && readlink -f "/run/user/$(id -u)/quickshell/by-pid/$p/log.qslog" 2>/dev/null; }
ticks() { awk '{print $14+$15}' "/proc/$1/stat" 2>/dev/null || echo 0; }

muestrear() {
    local horas="${1:-24}" fin=$(( $(date +%s) + ${1:-24} * 3600 ))
    [ -f "$TSV" ] || printf 'hora\tpid\trss_mb\tcpu_pct\thilos\tfds\terrores_nuevos\tmpvpaper\thypr_rss_mb\tsuspensiones\n' > "$TSV"
    local pid_ant="" t_ant=0 s_ant=0 lineas_ant=0 hz; hz=$(getconf CLK_TCK)
    local desde; desde="$(date '+%F %T')"
    while [ "$(date +%s)" -lt "$fin" ]; do
        local p; p="$(pid_shell)"
        if [ -z "$p" ]; then printf '%s\t-\t-\t-\t-\t-\t-\t-\t-\t-\n' "$(date '+%F %R')" >> "$TSV"; sleep "$PASO"; continue; fi
        local t s; t=$(ticks "$p"); s=$(date +%s)
        local cpu="-"
        if [ "$p" = "$pid_ant" ] && [ "$s" -gt "$s_ant" ]; then cpu=$(awk -v a="$t_ant" -v b="$t" -v d="$((s - s_ant))" -v h="$hz" 'BEGIN{printf "%.2f", (b-a)/h/d*100}'); fi
        [ -n "$pid_ant" ] && [ "$p" != "$pid_ant" ] && { lineas_ant=0; echo "$(date '+%F %T') el escritorio se reinició (pid $pid_ant → $p)" >> "$ERR"; }
        local rss hilos fds; rss=$(awk '/VmRSS/{printf "%.0f", $2/1024}' "/proc/$p/status"); hilos=$(awk '/Threads/{print $2}' "/proc/$p/status")
        fds=$(ls "/proc/$p/fd" 2>/dev/null | wc -l)
        # errores nuevos en el registro del escritorio desde la muestra anterior (sin el aviso conocido de Qt)
        local l nuevos=0; l="$(log_shell)"
        if [ -n "$l" ]; then
            local todo; todo="$(qs log "$l" 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g')"
            local n; n=$(printf '%s\n' "$todo" | wc -l)
            local trozo; trozo="$(printf '%s\n' "$todo" | tail -n +$((lineas_ant + 1)) | grep -E "ERROR|TypeError|ReferenceError|is not defined|Cannot read" | grep -v "built against")"
            [ -n "$trozo" ] && { nuevos=$(printf '%s\n' "$trozo" | wc -l); printf '%s\n%s\n' "── $(date '+%F %T')" "$trozo" >> "$ERR"; }
            lineas_ant=$n
        fi
        local hyp; hyp=$(awk '/VmRSS/{printf "%.0f", $2/1024}' "/proc/$(pgrep -x Hyprland | head -1)/status" 2>/dev/null)
        local susp; susp=$(journalctl --since "$desde" -q -g "PM: suspend exit" -k 2>/dev/null | wc -l)
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date '+%F %R')" "$p" "$rss" "$cpu" "$hilos" "$fds" "$nuevos" "$(pgrep -c mpvpaper)" "${hyp:--}" "$susp" >> "$TSV"
        pid_ant=$p; t_ant=$t; s_ant=$s
        sleep "$PASO"
    done
}

informe() {
    [ -s "$TSV" ] || { echo "Aún no hay muestras ($TSV)"; return 1; }
    python3 - "$TSV" "$ERR" <<'PY'
import csv, sys, os
filas = [r for r in csv.DictReader(open(sys.argv[1]), delimiter="\t") if r["rss_mb"] not in ("-", "")]
if not filas: print("Sin muestras válidas"); sys.exit()
print(f"Muestras: {len(filas)} · de {filas[0]['hora']} a {filas[-1]['hora']}")
# memoria por tramo de un mismo proceso (un reinicio la pone a cero)
tramos, act = [], []
for r in filas:
    if act and r["pid"] != act[-1]["pid"]: tramos.append(act); act = []
    act.append(r)
tramos.append(act)
for t in tramos:
    a, b = int(t[0]["rss_mb"]), int(t[-1]["rss_mb"]); mx = max(int(r["rss_mb"]) for r in t)
    print(f"  pid {t[0]['pid']}: {len(t)} muestras · memoria {a} → {b} MB (máx {mx}) · {b - a:+d} MB"
          f" · hilos {t[0]['hilos']} → {t[-1]['hilos']} · archivos abiertos {t[0]['fds']} → {t[-1]['fds']}")
cpus = [float(r["cpu_pct"]) for r in filas if r["cpu_pct"] not in ("-", "")]
if cpus: print(f"CPU media {sum(cpus)/len(cpus):.2f} % · máx {max(cpus):.1f} % (muestras de 5 min)")
print(f"Reinicios del escritorio: {len(tramos) - 1} · suspensiones: {filas[-1]['suspensiones']}")
print(f"Errores nuevos en el registro: {sum(int(r['errores_nuevos']) for r in filas)}")
mp = [r for r in filas if r["mpvpaper"] not in ("0", "1", "-")]
if mp: print(f"⚠ varios mpvpaper a la vez en {len(mp)} muestras")
if os.path.exists(sys.argv[2]) and os.path.getsize(sys.argv[2]): print(f"Detalle de errores y reinicios: {sys.argv[2]}")
PY
}

case "${1:-informe}" in
    empezar)
        systemctl --user stop "$UNIDAD" 2>/dev/null
        systemd-run --user --unit "$UNIDAD" --description "Irokai: sesión larga (memoria, CPU y errores cada 5 min)" \
            --property=Nice=19 --property=IOSchedulingClass=idle "$(readlink -f "$0")" muestrear "${2:-24}" >/dev/null \
            && echo "✔ En marcha ${2:-24} h (cada $((PASO / 60)) min) → $TSV · «$0 informe» para ver cómo va" ;;
    muestrear) muestrear "${2:-24}" ;;
    informe)   informe ;;
    parar)     systemctl --user stop "$UNIDAD" && echo "✔ Parado" ;;
    *) echo "Uso: $0 empezar [horas] | informe | parar"; exit 1 ;;
esac
