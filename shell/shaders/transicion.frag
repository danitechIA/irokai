#version 440
// Cambio de fondo (Irokai, original): máscara con la que la imagen NUEVA aparece sobre la vieja.
// Wallpaper transition masks; own code.
// progreso 0 → no se ve nada de la nueva; 1 → se ve entera (así quitar el efecto al final no da salto).
// Se compila con: /usr/lib/qt6/bin/qsb --glsl 100es,120,150 --hlsl 50 --msl 12 -o transicion.frag.qsb transicion.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progreso;
    float modo;       // 1 barrido · 2 círculo · 3 franjas · 4 píxeles · 5 disolver · 6 ondas · 7 rombos · 8 persiana
                      // 9 cortina · 10 reloj · 11 panal · 12 tinta · 13 derretir · 14 glitch · 15 iris · 16 cuadros · 17 deslizar (solo inverso)
    float angulo;     // dirección (radianes)
    float cx;         // origen (0..1)
    float cy;
    float ancho;      // px
    float alto;
    float semilla;
    float inverso;    // 1: lo contrario, la imagen de delante (sin deformar) se va por donde entraría la nueva (Telon.qml)
};
const float PI = 3.14159265;

float azar(vec2 p) { return fract(sin(dot(p + semilla, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * ruido(p); p *= 2.03; a *= 0.5; } return v; }
// t (0..1) = cuándo se descubre este punto; s = borde suave. Exacto en los extremos.
float revela(float t, float p, float s) { float q = p * (1.0 + s); return 1.0 - smoothstep(q - s, q, t); }

void main() {
    vec2 uv = qt_TexCoord0;
    float p = clamp(progreso, 0.0, 1.0);
    float asp = ancho / max(alto, 1.0);
    vec2 res = vec2(ancho, alto);
    vec2 muestra = uv;
    float a = p;
    vec3 brillo = vec3(0.0);
    int m = int(modo + 0.5);
    vec2 d = vec2(cos(angulo), sin(angulo));
    vec2 c = vec2(cx, cy);
    vec2 q = (uv - c) * vec2(asp, 1.0);
    // distancia máxima del origen a una esquina (para que el círculo acabe justo al cubrir todo)
    float dmax = 0.0;
    dmax = max(dmax, length((vec2(0, 0) - c) * vec2(asp, 1.0)));
    dmax = max(dmax, length((vec2(1, 0) - c) * vec2(asp, 1.0)));
    dmax = max(dmax, length((vec2(0, 1) - c) * vec2(asp, 1.0)));
    dmax = max(dmax, length((vec2(1, 1) - c) * vec2(asp, 1.0)));
    float r = 0.5 * (abs(d.x) + abs(d.y));
    float tLin = (dot(uv - 0.5, d) + r) / (2.0 * r);          // 0..1 a lo largo de la dirección

    if (m == 1) {                                             // barrido suave en diagonal
        a = revela(tLin, p, 0.12);
    } else if (m == 2) {                                      // círculo que crece desde un punto
        a = revela(length(q) / dmax, p, 0.04);
    } else if (m == 3) {                                      // franjas que entran alternadas
        vec2 n = vec2(-d.y, d.x);
        float k = 10.0, f = dot(uv, n) * k;
        float loc = fract(f); if (mod(floor(f), 2.0) > 0.5) loc = 1.0 - loc;
        a = revela(0.55 * tLin + 0.45 * loc, p, 0.06);
    } else if (m == 4) {                                      // píxeles que se afinan
        float tam = max(1.0, pow(1.0 - p, 2.2) * 90.0);
        muestra = (floor(uv * res / tam) + 0.5) * tam / res;
        if (tam <= 1.0) muestra = uv;
        a = smoothstep(0.0, 0.45, p);
    } else if (m == 5) {                                      // disolver en grano
        float g = azar(floor(uv * res / 5.0));
        a = revela(0.75 * g + 0.25 * tLin, p, 0.05);
    } else if (m == 6) {                                      // onda: círculo con borde ondulado que deforma la imagen
        float ang = atan(q.y, q.x);
        float t = length(q) / dmax;
        float borde = 0.035 * sin(ang * 9.0 + p * 14.0) + 0.02 * sin(ang * 23.0 - p * 9.0);
        a = revela(t + borde * (1.0 - p), p, 0.05);
        float banda = exp(-pow((t - p) * 14.0, 2.0)) * (1.0 - p);
        muestra = uv - normalize(q + 1e-5) / vec2(asp, 1.0) * banda * 0.03;
    } else if (m == 7) {                                      // rombos que se abren desde el origen
        float celda = 64.0;
        vec2 g = uv * res / celda, id = floor(g), f = fract(g) - 0.5;
        vec2 cc = ((id + 0.5) * celda / res - c) * vec2(asp, 1.0);
        float lp = clamp(p * 1.8 - 0.8 * length(cc) / dmax, 0.0, 1.0);
        a = 1.0 - smoothstep(lp * 1.1 - 0.1, lp * 1.1, abs(f.x) + abs(f.y));
    } else if (m == 8) {                                      // persiana horizontal
        float n = 14.0, f = uv.y * n;
        a = revela(0.65 * fract(f) + 0.35 * floor(f) / n, p, 0.04);
    } else if (m == 9) {                                      // cortina que se abre desde el centro
        float t = abs(dot(uv - 0.5, d)) / r;
        a = revela(t, p, 0.08);
    } else if (m == 10) {                                     // reloj: barre en círculo
        float ang = atan(q.x, -q.y) - angulo;
        float t = fract(ang / (2.0 * PI));
        a = revela(t, p, 0.04);
    } else if (m == 11) {                                     // panal de hexágonos
        float s = 46.0;
        vec2 px = uv * res / s;
        vec2 rr = vec2(1.0, 1.7320508), h = rr * 0.5;
        vec2 ga = mod(px, rr) - h, gb = mod(px - h, rr) - h;
        vec2 gv = dot(ga, ga) < dot(gb, gb) ? ga : gb;
        vec2 cid = px - gv;
        vec2 cc = (cid * s / res - c) * vec2(asp, 1.0);
        float lp = clamp(p * 1.8 - 0.8 * (0.8 * length(cc) / dmax + 0.2 * azar(cid)), 0.0, 1.0);
        float hx = max(abs(gv.x) * 0.8660254 + abs(gv.y) * 0.5, abs(gv.y)) * 2.0;
        a = 1.0 - smoothstep(lp * 1.2 - 0.12, lp * 1.2, hx);
    } else if (m == 12) {                                     // tinta: mancha orgánica que se extiende
        float t = length(q) / dmax;
        t = 0.65 * t + 0.35 * fbm(uv * vec2(asp, 1.0) * 3.5);
        a = revela(t, p, 0.03);
        brillo = vec3(0.0);
    } else if (m == 13) {                                     // derretir: columnas que caen
        float col = floor(uv.x * res.x / 18.0);
        float ret = 0.35 * azar(vec2(col, 1.0)) + 0.1 * sin(col * 0.4);
        float lp = clamp(p * 1.5 - ret, 0.0, 1.0);
        lp = lp * lp * (3.0 - 2.0 * lp);
        a = step(uv.y, lp * 1.02);
        muestra = vec2(uv.x, uv.y + (1.0 - lp) * 0.25);
    } else if (m == 14) {                                     // glitch: bandas que saltan con los colores separados
        float fila = floor(uv.y * 28.0 + floor(p * 9.0) * 3.0);
        float j = (azar(vec2(fila, floor(p * 12.0))) - 0.5) * 0.08 * (1.0 - p);
        muestra = vec2(uv.x + j, uv.y);
        a = revela(azar(vec2(fila, 7.0)) * 0.7 + 0.3 * tLin, p, 0.03);
        if (inverso > 0.5) { fragColor = texture(source, uv) * (1.0 - a) * qt_Opacity; return; }
        float sep = 0.012 * (1.0 - p);
        vec4 rojo = texture(source, muestra + vec2(sep, 0.0));
        vec4 azul = texture(source, muestra - vec2(sep, 0.0));
        vec4 base = texture(source, muestra);
        fragColor = vec4(rojo.r, base.g, azul.b, base.a) * a * qt_Opacity;
        return;
    } else if (m == 15) {                                     // iris: círculo con un aro de luz
        float t = length(q) / dmax;
        a = revela(t, p, 0.025);
        float aro = exp(-pow((t - p * 1.025 + 0.0125) * 45.0, 2.0)) * (1.0 - p) * 1.6;
        brillo = vec3(aro);
        a = max(a, clamp(aro, 0.0, 1.0) * step(0.001, p));
    } else if (m == 16) {                                     // cuadros que giran y aparecen
        float celda = 80.0;
        vec2 g = uv * res / celda, id = floor(g), f = fract(g) - 0.5;
        float lp = clamp(p * 1.6 - 0.6 * (0.6 * tLin + 0.4 * azar(id)), 0.0, 1.0);
        float rot = (1.0 - lp) * 1.2;
        vec2 fr = mat2(cos(rot), -sin(rot), sin(rot), cos(rot)) * f;
        float lado = lp * 0.5;
        a = (max(abs(fr.x), abs(fr.y)) <= lado + 0.001 || lp >= 1.0) ? 1.0 : 0.0;
    }
    else if (m == 17) a = step(1.0 - p, uv.x);                // deslizar: la nueva entra desde la derecha
    if (inverso > 0.5) { fragColor = texture(source, uv) * (1.0 - a) * qt_Opacity; return; }
    vec4 col = texture(source, muestra);
    fragColor = vec4(col.rgb + brillo * col.a, col.a) * a * qt_Opacity;
}
