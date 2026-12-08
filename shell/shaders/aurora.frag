#version 440
// Fondo vivo «Aurora»: bandas de luz que se mueven despacio con los colores de la paleta (Irokai, original).
// Se compila con: /usr/lib/qt6/bin/qsb --glsl 100es,120,150 --hlsl 50 --msl 12 -o aurora.frag.qsb aurora.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float tiempo;
    float aspecto;
    vec4 c1;
    vec4 c2;
    vec4 c3;
    vec4 fondo;
};
// cortina: se apaga deprisa por debajo de la línea y se alarga hacia arriba, como una aurora
float cortina(float d, float abajo, float arriba) { return d > 0.0 ? exp(-pow(d * abajo, 2.0)) : exp(-pow(d * arriba, 2.0)); }
void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = vec2(uv.x * aspecto, uv.y);
    float t = tiempo * 0.06;
    float y1 = 0.42 + 0.10 * sin(p.x * 1.9 + t * 1.5) + 0.04 * sin(p.x * 4.7 - t * 2.1);
    float y2 = 0.58 + 0.08 * sin(p.x * 1.4 - t * 1.1 + 1.7) + 0.03 * sin(p.x * 3.9 + t * 1.7);
    float y3 = 0.74 + 0.06 * sin(p.x * 2.5 + t * 0.8 + 3.1);
    // rayos finos y cambiantes
    float r = 0.82 + 0.18 * sin(p.x * 95.0 + sin(p.x * 6.0 + t * 1.3) * 5.0) * sin(p.x * 31.0 - t * 0.7);
    float w1 = cortina(uv.y - y1, 14.0, 3.2) * (0.7 + 0.3 * sin(p.x * 2.6 + t * 1.8));
    float w2 = cortina(uv.y - y2, 16.0, 4.0) * (0.65 + 0.35 * sin(p.x * 2.1 - t * 1.4));
    float w3 = cortina(uv.y - y3, 18.0, 6.0) * (0.6 + 0.4 * sin(p.x * 3.3 + t));
    vec3 col = fondo.rgb * (0.8 + 0.35 * uv.y);
    col += c1.rgb * w1 * r * 0.8;
    col += c2.rgb * w2 * r * 0.55;
    col += c3.rgb * w3 * r * 0.4;
    float v = 1.0 - 0.4 * length(uv - vec2(0.5, 0.55));
    fragColor = vec4(min(col * v, vec3(1.0)), 1.0) * qt_Opacity;
}
