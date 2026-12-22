# shellcheck shell=bash
# 色界 Irokai CLI module: Wallpaper pack downloads.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────────── wallpaper pack downloads ───────────────────────────────
cmd_fondos() {
    local packs="$SHARE/fondos/packs.conf"
    case "${1:-packs}" in
        carpeta)   # fondos carpeta [path]: the wallpaper folder (one subfolder per category); no path prints the current one
            [ -n "${2:-}" ] || { echo "$WALLS"; return 0; }
            local r; r="$(readlink -f "${2/#\~/$HOME}")"
            [ -d "$r" ] || die "No existe la carpeta: $2"
            [[ "$r" =~ [\"\$\`\\|] ]] && die "La ruta tiene caracteres que no se pueden usar (comillas, \$, \`, \\ o |)"
            local v="$r"; [[ "$r" == "$HOME/"* ]] && v="\$HOME/${r#"$HOME"/}"
            local vs="${v//&/\\&}"   # "&" in a sed replacement means "the match": "Anime & Arte" broke the line
            if grep -q '^WALLPAPERS=' "$CONF"; then sed -i "s|^WALLPAPERS=.*|WALLPAPERS=\"$vs\"   # carpeta de fondos (una subcarpeta por categoría)|" "$CONF"
            else echo "WALLPAPERS=\"$v\"" >> "$CONF"; fi
            WALLS="$r"; ANIM_DIR="$WALLS/animados"
            hecho "Carpeta de fondos: $r ($(lista_fondos | wc -l) fondos). Preparando las miniaturas…"
            ( sincronizar_pantalla ) >/dev/null 2>&1 &
            return 0 ;;
        packs) grep -v '^#' "$packs" | awk -F'|' 'NF>4{gsub(/ +$/,"",$1); gsub(/^ +| +$/,"",$2); printf "  %-11s %s\n",$1,$2}' ;;
        descargar)
            shift; local ids=("$@"); [ ${#ids[@]} -eq 0 ] && ids=($(grep -v '^#' "$packs" | awk -F'|' 'NF>4{gsub(/ /,"",$1); print $1}'))
            di "${c_d}" "Las imágenes son de sus autores (colecciones públicas en GitHub). Uso personal."
            local id
            for id in "${ids[@]}"; do
                local l; l=$(grep -E "^$id +\|" "$packs") || { echo "  ✘ pack desconocido: $id"; continue; }
                IFS='|' read -r _ desc repo ruta dest max <<<"$l"
                repo=$(echo $repo); ruta=$(echo $ruta); dest=$(echo $dest); max=$(echo $max)
                echo "  ${c_b}↓ $id${c_r} → $WALLS/$dest"
                python3 -I - "$repo" "$ruta" "$WALLS/$dest" "$max" <<'PY'
import json, os, random, subprocess, sys, urllib.parse, urllib.request, concurrent.futures as cf
repo, ruta, dest, maxn = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
try:
    meta = json.load(urllib.request.urlopen(f"https://api.github.com/repos/{repo}", timeout=20))
    rama = meta.get("default_branch", "main")
    arbol = json.load(urllib.request.urlopen(f"https://api.github.com/repos/{repo}/git/trees/{rama}?recursive=1", timeout=60))["tree"]
except Exception as e:
    sys.exit(f"    no se pudo leer {repo}: {e}")
ext = (".jpg", ".jpeg", ".png", ".webp", ".gif", ".mp4", ".webm")
cand = [x["path"] for x in arbol if x["type"] == "blob" and x["path"].startswith(ruta + "/")
        and x["path"].lower().endswith(ext) and x.get("size", 0) > 2000]
if "animated" in ruta or ruta == "images":
    cand = [c for c in cand if c.lower().endswith((".gif", ".mp4", ".webm"))]
random.seed(7); cand = random.sample(cand, min(maxn, len(cand)))
os.makedirs(dest, exist_ok=True)
def bajar(p):
    out = os.path.join(dest, os.path.basename(p))
    if os.path.exists(out) and os.path.getsize(out) > 2000: return 0
    r = subprocess.run(["curl", "-sfL", "--retry", "3", "--connect-timeout", "15", "-o", out + ".parte", f"https://raw.githubusercontent.com/{repo}/{rama}/{urllib.parse.quote(p)}"]).returncode
    if r == 0: os.replace(out + ".parte", out)     # whole or not at all: half a picture passed for a good one the next time
    elif os.path.exists(out + ".parte"): os.remove(out + ".parte")
    return r
with cf.ThreadPoolExecutor(6) as ex: res = list(ex.map(bajar, cand))
print(f"    {len(cand) - sum(1 for r in res if r)}/{len(cand)} fondos")
PY
            done ;;
        buscar)
            shift; local q="" cant=24 tipo=todo est="" si=no
            while [ $# -gt 0 ]; do case "$1" in
                --cantidad) cant="$2"; shift;; --anime) tipo=anime;; --general) tipo=general;;
                --estetica) est="$2"; shift;; --si) si=si;; *) q="${q:+$q }$1";; esac; shift; done
            [[ "$cant" =~ ^[0-9]{1,2}$ ]] || die "La cantidad es un número (1-99)"
            [ -n "$q" ] || die "Uso: irokai fondos buscar <lo que quieras> [--anime] [--cantidad 30] [--estetica shonen]"
            local slug; slug=$(echo "$q" | iconv -f utf8 -t ascii//TRANSLIT 2>/dev/null | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9-')
            [ -n "$slug" ] || slug="busqueda-$(date +%s)"   # "東京" has no Latin letters, so the slug came out empty (loose wallpapers in the root)
            local qn="${q//[\"\$\`\\\/&|]/}"            # for the look's NAME (goes through sed and source): no special characters
            di "${c_b}" "Buscar «$q» en Wallhaven (solo contenido apto para todos, SFW) → $WALLS/$slug"
            di "${c_d}" "Las imágenes son de sus autores y las descargas tú, para tu uso personal. Irokai no las aloja ni las elige."
            if [ "$si" != si ]; then si_o_no "¿Continuar?" s || return 0; fi
            python3 -I "$SHARE/buscar_fondos.py" "$WALLS/$slug" "$q" "$cant" "$tipo"
            ( sincronizar_pantalla ) 8>&- 9>&- &
            if [ -n "$est" ] && ruta_estilo "$est" >/dev/null; then   # the new folder uses that look
                mkdir -p "$USERCFG/estilos"
                sed "s/^CARPETA=.*/CARPETA=\"$slug\"/; s/^NOMBRE=.*/NOMBRE=\"$qn\"/" "$(ruta_estilo "$est")" > "$USERCFG/estilos/$slug.conf"
                hecho "estética «$q» (basada en $est) para la carpeta $slug"
            fi
            di "  " "Ponlos con: fondo $slug" ;;
        *) die "Uso: irokai fondos [packs|descargar [id…]|buscar <lo que quieras>]" ;;
    esac
}
