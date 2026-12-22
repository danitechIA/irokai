// 色界 irokai 1-5: the brand kanji as real objects: red lacquer, blossom porcelain, blue glass, gold leaf, ink on paper.
#include "trazado.h"
struct Letra { Mascara d; float px, alto; float en(float x, float y) const { float u = (x / alto + .5f) * d.w, v = (.5f - y / alto) * d.h; float a = d.lee(u, v) * alto / d.w; float fx = max(0.f, std::fabs(x) - alto * .5f), fy = max(0.f, std::fabs(y) - alto * .5f); return a + std::hypot(fx, fy); } };
static Letra letra(const char *t, float alto, int peso = 700, const char *fu = "Noto Serif CJK JP, Noto Sans CJK JP") { int n = 1400; Letra l; l.d = distancia(letras(t, n, n, n * .86f, fu, peso)); l.alto = alto; return l; }
static float extruir(float d, float z, float medio, float r) { v2 w{d + r, std::fabs(z) - medio + r}; return min(max(w.x, w.y), 0.f) + largo(v2{max(w.x, 0.f), max(w.y, 0.f)}) - r; }
static void irokai1(Lienzo &L) {   // red lacquer resting on black lacquer
    Letra K = letra("色", 2.5f); Rayos R; float suelo = -.955f;
    R.sdf = [&](v3 p, int &m) { float a = extruir(K.en(p.x, p.y), p.z, .24f, .035f), b = p.y - suelo; m = a < b ? 0 : 1; return min(a * .85f, b); };
    R.mat.resize(2); R.mat[0].color = {.62f, .012f, .010f}; R.mat[0].laca = 1; R.mat[1].color = {.008f, .005f, .006f}; R.mat[1].metal = .35f; R.mat[1].rug = .16f; R.mat[1].laca = 1;
    R.textura = [](v3 p, int m, Material &M) { if (m == 1) { float d = std::hypot(p.x, p.z); M.color = mix(v3{.05f, .008f, .009f}, v3{.012f, .003f, .005f}, paso(.5f, 6, d)); } };
    R.focos = {{{7, 5.6f, 4.9f}, {-.75f, .75f, .45f}, .42f, .28f, .08f}, {{3.4f, 1.0f, .8f}, {1, .25f, -.15f}, .16f, .8f, .06f}, {{2.0f, .5f, .42f}, {-1, .12f, -.55f}, .1f, .7f, .05f}};
    R.luz = [](v3 r) { v3 c = mix(v3{.012f, .003f, .005f}, v3{.06f, .010f, .014f}, paso(-.1f, .5f, r.y)); c += v3{.075f, .004f, .006f} * std::exp(-(r.x * r.x * 2.2f + (r.y - .12f) * (r.y - .12f) * 5)) * paso(-.2f, -1, r.z); return c; };
    R.ojo = {-1.5f, -.05f, 9.2f}; R.mira = {0, .05f, 0}; R.foco = 4.0f; R.diafragma = .03f; R.enfoque = 9.1f; R.lejos = 60;
    render(L, R, 100); brillo(L, .8f, .28f, {.01f, .05f, .14f}); revelar(L, {1.15f, 1.04f, 1.05f, .16f});
}
static void irokai2(Lienzo &L) {   // porcelain on blossom pink with scattered petals
    Letra K = letra("色", 2.4f); Rayos R; struct P { v3 c, u, v, n; float r; }; vector<P> ps; Dado d(8); for (int i = 0; i < 46; i++) { P p; float x = d.entre(-4.4f, 4.4f); p.c = {x, d.entre(-2.3f, 2.3f), .06f + .05f * d()}; if (std::fabs(p.c.x) < 1.5f && d() < .75f) p.c.x += p.c.x > 0 ? 1.6f : -1.6f; p.n = norma({d.entre(-.35f, .35f), d.entre(-.35f, .35f), 1}); float a = d() * 6.28f; p.u = norma(cruz(p.n, v3{std::cos(a), std::sin(a), 0})); p.v = cruz(p.n, p.u); p.r = d.entre(.09f, .17f); ps.push_back(p); }
    R.sdf = [&](v3 p, int &m) { float a = extruir(K.en(p.x, p.y), p.z - .2f, .2f, .05f) * .85f, b = p.z; m = a < b ? 0 : 1; float h = min(a, b); if (p.z < .5f) for (auto &q : ps) { v3 e = p - q.c; float l = largo(e) - q.r * 1.3f; if (l > h) continue; if (l > .05f) { h = l; m = 2; continue; } float x = dot(e, q.u) / q.r, y = dot(e, q.v) / q.r, z = dot(e, q.n) / q.r - .28f * (x * x + y * y); float w = .62f * std::sqrt(max(0.f, lim((y + 1) * .5f))) * std::sqrt(max(.0f, 1 - lim(y))) * 1.25f + .02f - .18f * std::exp(-x * x * 40) * paso(.6f, 1, y); float k = max(std::fabs(x) - w, std::fabs(y) - .96f), g = max(k * .6f, std::fabs(z) - .025f) * q.r * .75f; if (g < h) { h = g; m = 2; } } return h; };
    R.mat.resize(3); R.mat[0].color = {.93f, .80f, .80f}; R.mat[0].laca = 1; R.mat[1].color = {.78f, .40f, .46f}; R.mat[2].color = {.95f, .52f, .60f}; R.mat[2].laca = .3f;
    R.focos = {{{8.5f, 7.2f, 6.4f}, {-.8f, .75f, .55f}, .38f, .34f, .1f}};
    R.luz = [](v3 r) { v3 c = mix(v3{.42f, .26f, .32f}, v3{.75f, .60f, .66f}, paso(-1, 1, r.y)); return c; };
    R.ojo = {0, 0, 10}; R.mira = {0, 0, 0}; R.foco = 4.3f; R.lejos = 30; render(L, R, 81); revelar(L, {.62f, 1.05f, 1.12f, .2f});
}
static void irokai3(Lienzo &L) {   // clear blue glass over a deep gradient
    Letra K = letra("色", 2.4f, 900, "Noto Sans CJK JP"); Rayos R; R.sdf = [&](v3 p, int &m) { m = 0; return extruir(K.en(p.x, p.y), p.z, .26f, .09f) * .8f; }; R.mat.resize(1); R.mat[0].vidrio = 1; R.mat[0].rug = .015f; R.mat[0].ior = 1.5f; R.mat[0].absorbe = {.9f, .25f, .04f}; R.mat[0].color = {.75f, .9f, 1};
    auto fon = [](float x, float y) { float a = .5f + .5f * std::sin(x * .9f + y * 1.6f + 1.2f * fbm(x * .5f, y * .6f, 3, 4)), b = std::exp(-((x - .5f) * (x - .5f) + (y - .15f) * (y - .15f)) * 1.1f), c = std::exp(-((x + .75f) * (x + .75f) + (y + .55f) * (y + .55f)) * 1.0f); return mix(v3{.008f, .022f, .085f}, v3{.018f, .07f, .24f}, a) + v3{.012f, .11f, .30f} * (b * .8f) + v3{.12f, .05f, .30f} * (c * .55f); };
    R.focos = {{{9, 11, 13}, {-.6f, .9f, .5f}, .8f, .22f, .05f}, {{3, 6.4f, 10}, {1, .2f, .25f}, .1f, 1.1f, .05f}, {{2.4f, 1.6f, 4.5f}, {-1, -.3f, .1f}, .09f, .9f, .05f}};
    R.fondo = fon; R.luz = [fon](v3 r) { if (r.z < -.25f) { float k = -1 / r.z; return fon(r.x * k * 2.4f, r.y * k * 2.4f) * 2.6f; } v3 c = v3{.02f, .06f, .16f}; return c; };
    R.ojo = {1.7f, .35f, 9}; R.mira = {0, 0, 0}; R.foco = 3.9f; R.saltos = 10; render(L, R, 100); brillo(L, .7f, .35f, {.01f, .05f, .15f}); revelar(L, {1.1f, 1.04f, 1.05f, .16f});
}
static float grieta(float x, float y) {   // kintsugi: edges of warped cells, thicker at the knots, some of them missing
    x = x * .62f + .10f * fbm(x * 1.3f, y * 1.3f, 5, 1) + 3.3f; y = y * .62f + .10f * fbm(x * 1.3f + 7, y * 1.3f, 5, 2) + 1.7f; int X = (int)std::floor(x), Y = (int)std::floor(y); float a = 9, b = 9; int ia = 0, ib = 0; v2 pa, pb;
    for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { int cx = X + i, cy = Y + j; v2 q{cx + .1f + .8f * azar(cx, cy, 5), cy + .1f + .8f * azar(cx, cy, 6)}; float d = std::hypot(q.x - x, q.y - y); if (d < a) { b = a; ib = ia; pb = pa; a = d; ia = cx * 57 + cy; pa = q; } else if (d < b) { b = d; ib = cx * 57 + cy; pb = q; } }
    float e = (b * b - a * a) / (2 * max(.05f, largo(pb - pa))); if (azar(min(ia, ib), max(ia, ib), 8) < .24f) return 0; float g = .0075f + .006f * (1 + ruido(x * 3, y * 3, 9)); return paso(g + .003f, g - .003f, e); }
static void irokai4(Lienzo &L) {   // gold inlaid in dark slate
    Letra K = letra("色", 2.4f); Rayos R; const int PN = 3000; Mascara pz(PN, PN), go(PN, PN);
#pragma omp parallel for num_threads(HILOS)
    for (int j = 0; j < PN; j++) for (int i = 0; i < PN; i++) { float x = (i / (float)PN - .5f) * 7, y = (j / (float)PN - .5f) * 7; pz.en(i, j) = .030f * fbm(x * 1.6f, y * 1.6f, 9, 3) + .010f * cresta(x * 3, y * 3, 4, 9); go.en(i, j) = .004f * fbm(x * 7, y * 7, 3, 5); }
    auto pizarra = [&](v3 p) { return pz.lee((p.x / 7 + .5f) * PN, (p.y / 7 + .5f) * PN); };
    R.sdf = [&](v3 p, int &m) { float l = K.en(p.x, p.y), a = extruir(l, p.z, .055f, .03f) * .8f - (p.z > .02f ? go.lee((p.x / 7 + .5f) * PN, (p.y / 7 + .5f) * PN) : 0), b = max(p.z - pizarra(p), -(l - .022f)) * .7f; b = min(b, p.z + .22f); m = a < b ? 0 : 1; return min(a, b); };
    R.mat.resize(2); R.mat[0].color = {1.0f, .60f, .19f}; R.mat[0].metal = 1; R.mat[0].rug = .34f; R.mat[1].color = {.022f, .022f, .026f}; R.mat[1].metal = .12f; R.mat[1].rug = .5f;
    R.textura = [](v3 p, int m, Material &M) { if (m == 1) { float v = grieta(p.x, p.y) * paso(1.15f, 1.35f, std::hypot(p.x, p.y * 1.05f)); M.color = M.color * (1 + .8f * fbm(p.x * 4, p.y * 4, 5, 6)); if (v > .55f && std::hypot(p.x, p.y) > .2f) { M.color = {.95f, .56f, .18f}; M.metal = 1; M.rug = .4f; } } };
    R.focos = {{{11, 8.2f, 5.6f}, {-.95f, .75f, .42f}, .30f, .42f, .1f}, {{1.5f, 1.7f, 2.3f}, {1, -.2f, .5f}, .2f, .9f, .1f}, {{1.6f, 1.2f, .8f}, {.1f, .5f, 1}, .9f, .12f, .1f}};
    R.luz = [](v3 r) { v3 c = v3{.035f, .034f, .04f}; return c; };
    R.ojo = {-.9f, -.9f, 9.6f}; R.foco = 4.1f; R.saltos = 5; render(L, R, 100); brillo(L, .9f, .25f, {.008f, .04f}); revelar(L, {1.25f, 1.05f, 1.02f, .22f});
}
static void irokai5(Lienzo &L) {   // brush ink on washi with the red seal
    Mascara d = distancia(letras("色", 1800, 1800, 1500, "Noto Serif CJK JP", 900)); Mascara s = letras("界", 500, 500, 400, "Noto Serif CJK JP", 900);
    pintar(L, 4, [&](float x, float y, Dado &) { float fi = 0; for (int k = 0; k < 4; k++) { float an = .7f + k * .9f, u = x * std::cos(an) + y * std::sin(an), v = y * std::cos(an) - x * std::sin(an); fi += std::pow(max(0.f, 1 - std::fabs(ruido(u * 3 + ruido(v * 5, u * 2, k) * .7f, v * 60, 30 + k)) * 4), 3.f); } float nub = fbm(x * 1.5f, y * 1.5f, 6, 3); v3 pa = mix(v3{.80f, .755f, .66f}, v3{.89f, .855f, .775f}, .5f + nub) * (1 + .035f * fi + .03f * fbm(x * 90, y * 90, 3, 8));
        float g = 1.62f, u = (x / g + .5f) * 1800, v = (.5f - (y - .0f) / g) * 1800, wx = 26 * fbm(x * 2.4f, y * 2.4f, 5, 11) + 7 * fbm(x * 22, y * 22, 4, 12), wy = 26 * fbm(x * 2.4f + 9, y * 2.4f, 5, 13) + 7 * fbm(x * 22, y * 22 + 5, 4, 14), e = d.lee(u + wx, v + wy); if (u < -100 || u > 1900 || v < -100 || v > 1900) e = 300;
        float seco = fbm(x * 5 + y * 2, y * 46 - x * 16, 5, 21) + .35f * fbm(x * 2, y * 2, 3, 22), t = paso(2, -5, e) * (1 - .8f * paso(.24f, .55f, seco) * paso(-60, -2, e)), hal = std::exp(-max(0.f, e) / 16) * .20f * (.6f + nub), pro = .80f + .2f * paso(-2, -26, e) + .25f * nub; v3 ti = v3{.012f, .013f, .018f} + v3{.05f, .05f, .055f} * (1 - pro);
        v3 c = mix(pa, pa * v3{.25f, .26f, .29f}, lim(hal * paso(-1, 4, e))); c = mix(c, ti, lim(t));
        float sx = (x - .98f) / .20f, sy = (y + .60f) / .20f; float q = max(std::fabs(sx), std::fabs(sy)) - .5f + .03f * fbm(x * 30, y * 30, 3, 40); if (q < .05f) { float le = s.lee((sx * .86f + .5f) * 500, (.5f - sy * .86f) * 500), gr = paso(-.35f, .1f, fbm(x * 45, y * 45, 4, 41) + .22f); c = mix(c, v3{.58f, .028f, .020f}, paso(.012f, -.012f, q) * (1 - le) * (.55f + .42f * gr)); }
        // a few flicked drops
        for (int k = 0; k < 14; k++) { float gx = .72f + .5f * azar(k, 3) , gy = .35f - 1.0f * azar(k, 4), r = .003f + .012f * std::pow(azar(k, 5), 3.f), z = std::hypot(x - gx, y - gy) - r * (1 + .3f * ruido(x * 60, y * 60, k)); c = mix(c, ti, paso(.0012f, -.0012f, z) * .9f); }
        return c; }); revelar(L, {1, 1, 1, .22f, 0});
}
static Alta a1("irokai-1", irokai1), a2("irokai-2", irokai2), a3("irokai-3", irokai3), a4("irokai-4", irokai4), a5("irokai-5", irokai5);
