# Contribuir a Irokai

¡Gracias por querer ayudar! Irokai está en español: issues, commits y comentarios del código, mejor en español (si no lo hablas, en inglés también vale).

## Antes de empezar

- **Fallos:** abre un *issue* con la plantilla «Algo no funciona» y la salida de `irokai diagnostico`.
- **Ideas grandes:** coméntalas antes en el [Discord](https://discord.gg/xhvK4FKjq3) o en un *issue*, para no hacer trabajo que luego no encaje.
- **Fallos de seguridad:** nunca en público; mira [SECURITY.md](SECURITY.md).

## Cómo está hecho

- `bin/irokai`: el comando que lo hace todo (bash). Sus funciones están en `lib/irokai/*.sh`, una por tema.
- `shell/`: el escritorio, en Quickshell (QML). Los ajustes se declaran solo en `shell/nucleo/Esquema.js`.
- `config/`: Hyprland (Lua), fish, kitty y fastfetch.
- `share/`: estéticas, scripts de Python y plantillas.
- `dev/ci/`: las pruebas.

Más detalle (en inglés, como el código): [ARCHITECTURE.md](ARCHITECTURE.md).

**Estilo visual:** cristal, sencillo y legible. Usa las piezas de `shell/componentes` en vez de hacer otras.

## Reglas para un *pull request*

1. **Licencia:** tu aporte entra como GPL-3.0 o posterior. Firma cada commit con `git commit -s` (*Developer Certificate of Origin*): declaras que el código es tuyo o que puedes aportarlo.
2. **Pruebas:** cada función nueva lleva su prueba y cada fallo arreglado, su prueba de regresión. Pasa `dev/ci/pruebas` (`python3 -m unittest discover dev/ci/pruebas`) y `dev/ci/qml.sh`.
3. **Sin nada ajeno:** ni imágenes, fuentes o sonidos con derechos, ni nombres de marcas o franquicias, ni datos personales.
4. **Que no rompa equipos ya instalados:** si cambias dónde se guarda algo, añade su migración en `post_actualizar` (`lib/irokai/91-updates.sh`).
5. **Rendimiento:** el escritorio tiene que ir fluido en gráficas integradas. Si tocas animaciones o paneles, mídelo con `dev/medir-shell.sh`.

## Código de conducta

Trata bien a la gente. Las normas son las mismas que las del Discord: respeto, nada de odio ni acoso, y ayuda a quien empieza.
