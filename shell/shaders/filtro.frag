#version 300 es
// Filtro de pantalla de Irokai: luz nocturna + filtros de accesibilidad. Lo rellena Pantalla.qml.
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;
const float CALIDEZ = @CALIDEZ@;    // 0 = nada, 1 = muy cálida
const int FILTRO = @FILTRO@;        // 0 ninguno, 1 grises, 2 protanopía, 3 deuteranopía, 4 tritanopía, 5 invertir
void main() {
    vec4 c = texture(tex, v_texcoord);
    vec3 r = c.rgb;
    if (FILTRO == 1) { float g = dot(r, vec3(0.2126, 0.7152, 0.0722)); r = vec3(g); }
    else if (FILTRO == 2) r = mat3(0.567, 0.558, 0.0, 0.433, 0.442, 0.242, 0.0, 0.0, 0.758) * r;
    else if (FILTRO == 3) r = mat3(0.625, 0.7, 0.0, 0.375, 0.3, 0.3, 0.0, 0.0, 0.7) * r;
    else if (FILTRO == 4) r = mat3(0.95, 0.0, 0.0, 0.05, 0.433, 0.475, 0.0, 0.567, 0.525) * r;
    else if (FILTRO == 5) r = 1.0 - r;
    r *= vec3(1.0, 1.0 - 0.28 * CALIDEZ, 1.0 - 0.62 * CALIDEZ);
    fragColor = vec4(r, c.a);
}
