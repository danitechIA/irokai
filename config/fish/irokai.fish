# 色界 Irokai · fish shell (loaded automatically from ~/.config/fish/conf.d)

if status is-interactive
    # Japanese prompt (starship) and smart directory jumps (zoxide)
    type -q starship; and starship init fish | source
    type -q zoxide;   and zoxide init fish | source
end

# (only for you, not for scripts; and only if it's there: Debian and Ubuntu call it batcat)
if status is-interactive
    if type -q bat; alias cat 'bat --style=plain --paging=never'
    else if type -q batcat; alias cat 'batcat --style=plain --paging=never'; end
end
alias guia 'irokai guia'
alias GUIA 'irokai guia'
alias ayuda 'irokai ayuda'
alias actualizar 'irokai actualizar'

# Fresh greeting: when the wallpaper changes, Irokai regenerates the fastfetch greeting and flips a universal
# variable. Terminals you haven't typed in yet redraw it; ones you're using are left alone.
if status is-interactive; and test "$TERM" = xterm-kitty
    set -g __irokai_sin_usar 1
    function __irokai_usada --on-event fish_preexec
        set -g __irokai_sin_usar 0
        functions -e __irokai_usada __irokai_bienvenida   # this terminal no longer needs to listen
    end
    function __irokai_bienvenida --on-variable irokai_bienvenida
        test "$__irokai_sin_usar" = 1; or return
        clear; fastfetch; commandline -f repaint
    end
end

# Zen corner: a random relaxing animation
function zen --description 'Animación relajante al azar'
    set -l o
    type -q cbonsai;      and set -a o "cbonsai -li"
    type -q cmatrix;      and set -a o "cmatrix -b -C red"
    type -q pipes.sh;     and set -a o "pipes.sh -t 1"
    type -q asciiquarium; and set -a o asciiquarium
    type -q tty-clock;    and set -a o "tty-clock -c -C 1 -s"
    test (count $o) -gt 0; and eval (random choice $o); or echo "Instala alguna: cbonsai, cmatrix, asciiquarium, tty-clock"
end

# Tab completion
complete -c irokai -f -n '__fish_use_subcommand' -a 'menu ajustes estilo fondo fondos animado pantallas escritorio-gpu diagnostico soporte modo tiempo animaciones sonidos atajos guia comunidad estado actualizar limpiar apps buscar selector rendimiento dock discord vscode spotify-tema captura color grabar demo japones originales minimizar restaurar ayuda apariencia app-rapida arreglar colores compatible grabar hercios juegos ocr perfil perfiles reparar texto widgets version canal escritorio historial paleta tienda'
complete -c irokai -f -n '__fish_seen_subcommand_from escritorio' -a '(irokai escritorio lista 2>/dev/null | awk \'{print $1}\') lista poner siguiente anterior azar actual'
complete -c irokai -f -n '__fish_seen_subcommand_from perfil perfiles' -a 'lista guardar poner borrar duplicar renombrar exportar importar'
complete -c irokai -f -n '__fish_seen_subcommand_from estilo' -a '(irokai estilo lista 2>/dev/null | awk \'{print $1}\') lista nuevo auto aplicar'
complete -c irokai -f -n '__fish_seen_subcommand_from fondo' -a '(ls (irokai _carpeta-fondos) 2>/dev/null) aleatorio siguiente anterior categorias actual abrir auto'
complete -c irokai -f -n '__fish_seen_subcommand_from escritorio-gpu' -a 'auto integrada dedicada estado'
complete -c irokai -f -n '__fish_seen_subcommand_from animado' -a 'elegir aleatorio siguiente parar lista'
complete -c irokai -f -n '__fish_seen_subcommand_from pantallas' -a 'menu ciclo externa portatil ambas espejo izquierda derecha arriba abajo estado'
complete -c irokai -f -n '__fish_seen_subcommand_from animaciones' -a 'auto fluida suave rapida rebote dramatica minima siguiente'
complete -c irokai -f -n '__fish_seen_subcommand_from sonidos' -a 'si no todo normal volumen probar'
complete -c irokai -f -n '__fish_seen_subcommand_from fondos' -a 'buscar descargar packs'
complete -c irokai -f -n '__fish_seen_subcommand_from captura' -a 'zona pantalla'
complete -c irokai -f -n '__fish_seen_subcommand_from color' -a 'ver'
complete -c irokai -f -n '__fish_seen_subcommand_from grabar' -a 'pantalla zona parar'
complete -c irokai -f -n '__fish_seen_subcommand_from modo' -a 'juego ahorro normal'
complete -c irokai -f -n '__fish_seen_subcommand_from tiempo' -a 'sincronizar ciudad auto'
complete -c irokai -f -n '__fish_seen_subcommand_from rendimiento' -a 'auto alto equilibrado ligero'
complete -c irokai -f -n '__fish_seen_subcommand_from dock' -a 'lista poner quitar subir bajar'
complete -c irokai -f -n '__fish_seen_subcommand_from discord' -a 'activar desactivar'
complete -c irokai -f -n '__fish_seen_subcommand_from vscode' -a 'es'
complete -c irokai -f -n '__fish_seen_subcommand_from canal' -a 'estable beta'
complete -c irokai -f -n '__fish_seen_subcommand_from spotify-tema' -a 'activar desactivar'
for c in fondo estilo animado
    complete -c $c -w "irokai $c"
end
