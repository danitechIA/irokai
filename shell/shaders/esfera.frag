#version 440
// Esfera de música (Irokai, original): una bola de puntos que gira y late con la música. Los puntos de abajo
// responden a los graves y los de arriba a los agudos; detrás se ven los de la cara oculta, más tenues.
// Se compila con: /usr/lib/qt6/bin/qsb --glsl 100es,120,150 --hlsl 50 --msl 12 -o esfera.frag.qsb esfera.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float tiempo;     // segundos
    float giro;       // ángulo acumulado (radianes)
    float filas;      // filas de puntos (densidad)
    float brillo;     // 0..1, halo
    float aurora;     // 0..1, cuánto se retuerce
    float latido;     // 0..1, cuánto crece con los graves
    vec4 c1;
    vec4 c2;
    vec4 b1;          // 8 bandas 0..1 (graves → agudos)
    vec4 b2;
};
const float PI = 3.14159265;
// banda interpolada en x (0 = graves, 1 = agudos), sin índices dinámicos (GLSL ES 1.0)
float banda(float x) {
    float f = clamp(x, 0.0, 1.0) * 7.0;
    float v = b1.x;
    v = mix(v, b1.y, clamp(f, 0.0, 1.0));
    v = mix(v, b1.z, clamp(f - 1.0, 0.0, 1.0));
    v = mix(v, b1.w, clamp(f - 2.0, 0.0, 1.0));
    v = mix(v, b2.x, clamp(f - 3.0, 0.0, 1.0));
    v = mix(v, b2.y, clamp(f - 4.0, 0.0, 1.0));
    v = mix(v, b2.z, clamp(f - 5.0, 0.0, 1.0));
    v = mix(v, b2.w, clamp(f - 6.0, 0.0, 1.0));
    return v;
}
mat3 rotY(float a) { float c = cos(a), s = sin(a); return mat3(c, 0.0, -s, 0.0, 1.0, 0.0, s, 0.0, c); }
mat3 rotX(float a) { float c = cos(a), s = sin(a); return mat3(1.0, 0.0, 0.0, 0.0, c, s, 0.0, -s, c); }
// punto de la rejilla de la esfera más cercano a n (vector unitario): cobertura del punto y su energía
float puntos(vec3 n, out float en) {
    float lat = asin(clamp(n.y, -1.0, 1.0));
    float lon = atan(n.z, n.x);
    lon += aurora * sin(lat * 3.0 + tiempo * 0.9) * (0.25 + 0.5 * b1.z);
    float d = PI / filas;
    float fi = floor((lat + PI * 0.5) / d);
    float latc = -PI * 0.5 + (fi + 0.5) * d;
    float m = max(1.0, floor(2.0 * filas * cos(latc) + 0.5));   // menos puntos cerca de los polos: reparto parejo
    float dl = 2.0 * PI / m;
    float lonc = -PI + (floor((lon + PI) / dl) + 0.5) * dl;
    float dist = length(vec2((lon - lonc) * cos(lat), lat - latc)) / d;
    en = banda(1.0 - (fi + 0.5) / filas);
    float r = 0.2 + 0.26 * en;
    return smoothstep(r, r * 0.45, dist);
}
void main() {
    vec2 p = qt_TexCoord0 * 2.0 - 1.0;
    p.y = -p.y;
    float graves = (b1.x + b1.y) * 0.5;
    float R = 0.6 * (1.0 + latido * 0.18 * graves);
    float dc = length(p);
    vec3 col = vec3(0.0);
    float a = 0.0;
    if (dc < R) {
        float z = sqrt(R * R - dc * dc);
        mat3 rot = rotY(giro) * rotX(0.38);
        float e1; float e2;
        vec3 delante = vec3(p, z) / R;
        float f = puntos(rot * delante, e1);
        float b = puntos(rot * vec3(p, -z) / R, e2) * 0.3;
        float luz = 0.65 + 0.35 * delante.z;
        vec3 cf = mix(c1.rgb, c2.rgb, clamp(e1 * 1.3, 0.0, 1.0));
        float af = f * luz;
        col = cf * af + mix(c1.rgb, c2.rgb, e2) * b * (1.0 - af);
        a = af + b * (1.0 - af);
        // cuerpo de la bola, muy suave (da volumen y se lee sobre fondos claros)
        float cuerpo = 0.10 * (1.0 - delante.z * 0.5);
        col += c1.rgb * cuerpo * (1.0 - a) * 0.4;
        a += cuerpo * (1.0 - a);
    }
    // halo que crece con los graves
    float halo = brillo * (0.12 + 0.5 * graves) * exp(-pow(max(dc - R * 0.92, 0.0) / (0.06 + 0.22 * graves), 2.0));
    halo *= smoothstep(1.0, 0.85, dc);
    col += c1.rgb * halo * (1.0 - a);
    a += halo * (1.0 - a);
    fragColor = vec4(min(col, vec3(a)), a) * qt_Opacity;
}
