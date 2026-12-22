.pragma library
// What each PipeWire node is for the Sound view and the "microphone in use" notice (tested with node in CI).
// Quickshell only fills "properties" in for the nodes somebody tracks: never use them to choose among devices.
function dato(n, k) { return String((n && n.properties && n.properties[k]) || "") }
function esSalida(n) { return !!n && n.isSink && !n.isStream && !!n.audio }
function esMicro(n) { return !!n && !n.isSink && !n.isStream && !!n.audio }
// streams whose volume never arrived (their ids)
function sinVolumen(l) { return l.filter(n => n && n.audio && !(n.audio.volumes && n.audio.volumes.length)).map(n => n.id) }
// speakers, headphones or the monitor's own sound, by the output's names (they all showed a speaker)
function iconoSalida(n) {
    const t = n ? [n.description, n.nickname, n.name].join(" ") : ""
    if (/head(phone|set)|earbud|\bbuds|airpods|auricular|cascos|casque|kopfh|cuffie|\bWH-|\bWF-/i.test(t)) return "󰋋"
    return /hdmi|display ?port|monitor|\bdp\b/i.test(t) ? "󰍹" : "󰓃"
}
// an app playing something. (Not by isSink: Quickshell says true for these, and the list was always empty)
function suena(n) { return !!n && n.isStream && !!n.audio && dato(n, "media.class") === "Stream/Output/Audio" }
// an app listening to a microphone: whoever records what the speakers play (visualisers, screen recorders) or
// only draws a level meter isn't listening to you
function escucha(n) {
    return !!n && n.isStream && dato(n, "media.class") === "Stream/Input/Audio" && dato(n, "stream.capture.sink") !== "true"
        && dato(n, "stream.monitor") !== "true" && dato(n, "application.name") !== "cava" && n.name !== "cava"
}
function video(n) { return !!n && n.isStream && dato(n, "media.class").indexOf("Video") >= 0 }
function nombre(n) { return dato(n, "application.name") || (n ? n.description || n.nickname || n.name : "") }
// names without repeats: ["Firefox", "OBS"]
function nombres(l) { const r = []; for (const n of l) { const x = nombre(n); if (x && r.indexOf(x) < 0) r.push(x) } return r }
// a web browser, by any of its names (its player's or its sound's)
function navegador(textos) { return /chrom|firefox|librewolf|waterfox|floorp|brave|vivaldi|opera|edge|browser|epiphany|falkon|thorium|\bzen\b/i.test(textos.join(" ")) }
// Does this player count as music? Browsers announce every video, also the silent ones that decorate a page ("playing" all day, with
// the bar moving). A tab counts once it's been heard; paused and never heard, only if it looks like music (it has an artist)
function cuenta(esWeb, haySonido, sonando, seOye, oido, artista) { return !esWeb || !haySonido || oido || (sonando ? seOye : !!artista) }
// what to look an app up by, from the most precise to the least
function pistas(n) { return ["application.id", "application.icon-name", "application.icon_name", "application.process.binary", "application.name"].map(k => dato(n, k)).filter(x => x) }
