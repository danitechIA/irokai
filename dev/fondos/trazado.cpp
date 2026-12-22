#include "trazado.h"
static v3 lobulo(v3 n, float cosmin, Dado &d) { float z = mix(1, cosmin, d()), s = std::sqrt(max(0.f, 1 - z * z)), f = d() * 6.2831853f; v3 a = norma(std::fabs(n.x) > .7f ? cruz(n, v3{0, 1, 0}) : cruz(n, v3{1, 0, 0})), b = cruz(n, a); return norma(a * (s * std::cos(f)) + b * (s * std::sin(f)) + n * z); }
static v3 coseno(v3 n, Dado &d) { float z = 1 - 2 * d(), s = std::sqrt(max(0.f, 1 - z * z)), f = d() * 6.2831853f; return norma(n + v3{s * std::cos(f), s * std::sin(f), z} * .999f); }
static float softbox(v3 r, v3 c, float a, float b, float s) { v3 n = norma(c), u = norma(cruz(n, v3{0, 1, .01f})), v = cruz(u, n); float k = dot(r, n); if (k <= 0) return 0; float x = dot(r, u) / k, y = dot(r, v) / k; return paso(a + s, a - s, std::fabs(x)) * paso(b + s, b - s, std::fabs(y)); }
v3 Rayos::trazar(float x, float y, Dado &d) const {
    v3 f = norma(mira - ojo), a = norma(cruz(f, v3{0, 1, 0})), b = cruz(a, f), r = norma(f * foco + a * x + b * y), o = ojo, col, pes{1, 1, 1};
    if (diafragma > 0) { v3 q = ojo + r * (enfoque / dot(r, f)); float an = d() * 6.2831853f, u = std::sqrt(d()) * diafragma; o = ojo + a * (std::cos(an) * u) + b * (std::sin(an) * u); r = norma(q - o); }
    bool dentro = false, mate = false;
    for (int n = 0; n <= saltos; n++) {
        float t = .002f; int m = 0; bool choca = false; for (int i = 0; i < 220; i++) { float s = sdf(o + r * t, m); if (dentro) s = -s; if (s < .0004f + .0002f * t) { choca = true; break; } t += s * .9f; if (t > lejos) break; }
        if (!choca) { if (!mate && !(n == 0 && fondo)) for (auto &q : focos) col += pes * q.col * softbox(r, q.c, q.a, q.b, q.s); return col + pes * (n == 0 && fondo ? fondo(x, y) : luz(r)); }
        v3 p = o + r * t; int k; float e = .0012f; auto D = [&](v3 q) { return sdf(q, k); }; v3 g = norma({D(p + v3{e, 0, 0}) - D(p - v3{e, 0, 0}), D(p + v3{0, e, 0}) - D(p - v3{0, e, 0}), D(p + v3{0, 0, e}) - D(p - v3{0, 0, e})});
        Material M = mat[m]; if (textura) textura(p, m, M); col += pes * M.emite;
        if (dentro) { pes *= v3{std::exp(-M.absorbe.x * t), std::exp(-M.absorbe.y * t), std::exp(-M.absorbe.z * t)}; g = -g; }
        float c = lim(-dot(r, g)), f0 = dentro ? .04f : .04f, fr = f0 + (1 - f0) * std::pow(1 - c, 5.f);
        if (M.vidrio > 0 && d() < M.vidrio) {
            float eta = dentro ? M.ior : 1 / M.ior, k2 = 1 - eta * eta * (1 - c * c); v3 h = M.rug > 0 ? lobulo(g, 1 - M.rug * M.rug * .5f, d) : g;
            if (k2 < 0 || d() < fr) { r = norma(reflejo(r, h)); if (dot(r, g) < 0) r = reflejo(r, g); o = p + g * .003f; } else { float c2 = lim(-dot(r, h)); k2 = max(0.f, 1 - eta * eta * (1 - c2 * c2)); r = norma(r * eta + h * (eta * c2 - std::sqrt(k2))); o = p - g * .003f; dentro = !dentro; if (!dentro) pes *= mix(v3{1, 1, 1}, M.color, .5f); }
        } else if (float pl = n < 2 && M.laca > 0 ? lim(fr * M.laca, .4f, 1) : fr * M.laca, u = d(); M.laca > 0 && (u < pl || ((pes = pes * ((1 - fr * M.laca) / max(.02f, 1 - pl))), false))) { mate = false; pes = pes * (fr * M.laca / pl); r = norma(reflejo(r, lobulo(g, 1 - .00012f, d))); if (dot(r, g) < 0) r = reflejo(r, g); o = p + g * .002f; }
        else if (d() < M.metal) { mate = false; v3 h = lobulo(g, 1 - M.rug * M.rug * .5f, d); r = norma(reflejo(r, h)); if (dot(r, g) < 0) r = reflejo(r, g); pes *= mix(M.color, v3{1, 1, 1}, std::pow(1 - c, 5.f)); o = p + g * .002f; }
        else { pes *= M.color; o = p + g * .002f; mate = true;
            if (!focos.empty()) { const Foco &q = focos[d.ent((int)focos.size())]; v3 N = norma(q.c), U = norma(cruz(N, v3{0, 1, .01f})), V = cruz(U, N); float X = d.entre(-q.a, q.a), Y = d.entre(-q.b, q.b), k = 1 + X * X + Y * Y; v3 l = norma(N + U * X + V * Y); float co = dot(l, g);
                if (co > 0) { float t2 = .01f; int m2; bool tapa = false; for (int i = 0; i < 120 && t2 < lejos; i++) { float s = sdf(o + l * t2, m2); if (s < .0006f) { tapa = true; break; } t2 += max(.002f, s * .9f); } if (!tapa) col += pes * q.col * (co * 4 * q.a * q.b / (3.14159f * k * std::sqrt(k)) * focos.size()); } }
            r = coseno(g, d); }
        if (n > 2) { float q = lim(max(pes.x, max(pes.y, pes.z)), .05f, .97f); if (d() > q) break; pes = pes / q; }
    }
    return col;
}
void limpiar(Lienzo &L, const Lienzo &V, int pasos) {   // à-trous wavelet: averages neighbours that differ less than the measured noise
    Lienzo var = V;
    for (int s = 0; s < pasos; s++) { Lienzo o = L, ov = var; int e = 1 << s; const float k[3] = {.375f, .25f, .0625f}; Lienzo vs = var; desenfocar(vs, 2.f / L.h);
#pragma omp parallel for schedule(dynamic, 8) num_threads(HILOS)
        for (int j = 0; j < L.h; j++) for (int i = 0; i < L.w; i++) { v3 c = L.en(i, j), su; float w = 0, sv = 0; v3 ve = vs.en(i, j); float de = std::sqrt(max(0.f, ve.x)) * 3.8f + 1e-4f;
            for (int q = -2; q <= 2; q++) for (int p = -2; p <= 2; p++) { int x = min(max(i + p * e, 0), L.w - 1), y = min(max(j + q * e, 0), L.h - 1); v3 b = L.en(x, y), df = b - c; float u = k[std::abs(p)] * k[std::abs(q)] * std::exp(-std::fabs(luz(df)) / de - (std::fabs(df.x - df.y) + std::fabs(df.y - df.z)) / (de * 9)); su += b * u; w += u; sv += u * u * var.en(x, y).x; }
            o.en(i, j) = su / w; ov.en(i, j) = v3{sv / (w * w), 0, 0}; }
        L = o; var = ov; }
}
void render(Lienzo &L, const Rayos &R, int spp, float escala) {
    int w = (int)std::lround(L.w * escala), h = (int)std::lround(L.h * escala); Lienzo a(w, h), v(w, h); int n = max(2, (int)std::lround(std::sqrt(spp * (ESC > .7f ? .4f : 1))));   // at 4K the eye averages the rest
#pragma omp parallel for schedule(dynamic, 2) num_threads(HILOS)
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) { Dado d(clave(i, j, 17)); v3 s; float m = 0, m2 = 0; for (int k = 0; k < n * n; k++) { v3 c = R.trazar(((i + (k % n + d()) / n) / w * 2 - 1) * w / h, 1 - (j + (k / n + d()) / n) / h * 2, d); float l = luz(c); uint32_t bits; std::memcpy(&bits, &l, 4); if ((bits & 0x7f800000u) == 0x7f800000u || l < 0) { c = {}; l = 0; } if (l > 12) { c = c * (12 / l); l = 12; } s += c; m += l; m2 += l * l; }
        int N = n * n; m /= N; a.en(i, j) = s / N; v.en(i, j) = v3{max(0.f, m2 / N - m * m) / N, 0, 0}; }
    limpiar(a, v); L = (w == L.w && h == L.h) ? a : ampliar(a, L.w, L.h);
}
