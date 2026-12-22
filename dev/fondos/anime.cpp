// 空 anime 1-3: summer thunderheads over the sea, sunset above the clouds, milky way with a lone tree.
#include "nube.h"
#include "terreno.h"
static v3 mirar(float x, float y, float foco, float alza) { float c = std::cos(alza), s = std::sin(alza); v3 r = norma({x, y, -foco}); return {r.x, r.y * c - r.z * s, r.y * s + r.z * c}; }
// Clouds are soft: they are marched at half size and enlarged.
template <class F> static void nublar(Lienzo &L, const Nubes &N, float foco, float alza, float refl, F bruma) {
    int w = L.w / 2, h = L.h / 2; Lienzo c(w, h), t(w, h);
#pragma omp parallel for schedule(dynamic, 4) num_threads(HILOS)
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) { Dado d(clave(i, j, 5)); v3 s; float tr = 0; for (int k = 0; k < 2; k++) { float x = ((i + d()) / w * 2 - 1) * w / h, y = 1 - (j + d()) / h * 2; v3 r = mirar(x, y, foco, alza), q; float u; N.trazar({0, 0, 0}, r, d, q, u); bruma(r, q, u); s += q; tr += u; } c.en(i, j) = s * .5f; t.en(i, j) = v3{tr, tr, tr} * .5f; }
    c = ampliar(c, L.w, L.h); t = ampliar(t, L.w, L.h); for (size_t i = 0; i < L.p.size(); i++) L.p[i] = L.p[i] * t.p[i].x + c.p[i];
}
static void hierba(Lienzo &L, int n, float base, float alto, v3 c0, v3 c1, int sem, std::function<float(float)> perfil) {   // blades of grass, back to front
    float as = (float)L.w / L.h; Dado d(sem);
    for (int k = 0; k < n; k++) { float pr = (float)k / n, x0 = d.entre(-as - .1f, as + .1f), y0 = perfil(x0) - pr * (perfil(x0) + 1.05f), al = alto * d.entre(.5f, 1.2f) * (.45f + pr), cu = (d.entre(-.5f, .7f) + .5f * ruido(x0 * 2, pr * 3, sem)) * al, gr = .0011f + .0042f * pr * d(); v3 c = mix(c0, c1, d()) * (.55f + .6f * pr);
        int pasos = max(6, (int)(al * L.h * .5f / 2)); for (int i = 0; i <= pasos * 2; i++) { float t = i / (pasos * 2.f), x = x0 + cu * t * t, y = y0 + al * t * (1 - .22f * t), g = gr * (1 - t * .92f) * L.h / 2, px = (x / as + 1) * .5f * L.w, py = (1 - y) * .5f * L.h; if (py < 0 || py >= L.h) continue;
            for (int q = (int)(px - g - 1); q <= (int)(px + g + 1); q++) if (q >= 0 && q < L.w) { float a = lim(g + .5f - std::fabs(q + .5f - px)); v3 &e = L.en(q, (int)py); e = mix(e, c * (.45f + .95f * t), a); } } }
}
static void anime1(Lienzo &L) {
    Nubes N; vector<Bola> v; auto mete = [&](v3 p, float an, float al, int s, float pu = .55f) { auto q = cumulo(p, an, al, s, pu); v.insert(v.end(), q.begin(), q.end()); };
    mete({3.0f, .3f, -9}, 1.75f, 3.0f, 3, .8f); mete({5.2f, .25f, -9.4f}, 1.5f, 1.9f, 4); mete({.9f, .2f, -9.6f}, 1.2f, 1.1f, 5); mete({-2.2f, .2f, -10}, 1.2f, .8f, 6); mete({-4.6f, .2f, -9.6f}, 1.3f, 1.35f, 7); mete({-.4f, .15f, -10.4f}, .9f, .45f, 8); mete({-6.7f, .2f, -10}, 1.2f, .9f, 9); mete({6.9f, .2f, -9}, 1.1f, .8f, 10);
    N.hornear(v, .12f); N.sol = norma({-.8f, .55f, .12f}); N.colSol = {1.45f, 1.32f, 1.16f}; N.colCielo = {.20f, .36f, .66f}; N.colBajo = {.17f, .32f, .56f}; N.frec = 1.7f; N.densidad = 34;
    float foco = 1.7f, alza = .27f;
    auto cielo = [](v3 r) { float h = lim(r.y * 1.55f); v3 c = mix(v3{.62f, .86f, 1.05f}, v3{.12f, .42f, .88f}, paso(0, .42f, h)); c = mix(c, v3{.018f, .12f, .46f}, paso(.25f, 1.05f, h)); float ci = fbm(r.x * 3.2f + r.y * 2, r.y * 13 - r.x * 1.5f, 6, 71); return c + v3{.8f, .85f, .9f} * (paso(.08f, .55f, ci) * .32f * paso(.18f, .5f, h)); };
    pintar(L, 1, [&](float x, float y, Dado &d) { return cielo(mirar(x, y, foco, alza)); });
    nublar(L, N, foco, alza, 0, [&](v3 r, v3 &c, float &t) { float k = .10f + .6f * std::exp(-max(0.f, r.y) * 16); c = mix(c, v3{.55f, .8f, 1.02f} * (1 - t), k * .75f); });
    Lienzo S = L; float hz = -foco * std::tan(alza);                                 // sea: mirrored sky with stretched ripples
    pintar(L, 4, [&](float x, float y, Dado &d) { if (y > hz) return S.leeP(x, y); float p = 1 / (hz - y + .004f), u = x * p * .9f, w = p * 5; float a = fbm(u * 1.4f, w * 1.1f, 5, 31) + .5f * fbm(u * 5, w * 4, 3, 32), am = lim(1.1f - p * .012f, .1f, 1);
        v3 re = S.leeP(x + a * .05f * am, 2 * hz - y + .02f + a * .13f * am); v3 f = mix(v3{.012f, .20f, .42f}, v3{.03f, .46f, .60f}, paso(.05f, -.45f, y - hz + .2f)); float fr = lim(.16f + .75f * std::exp((y - hz) * 5) + a * .5f, .05f, .95f); v3 c = mix(f, re * .92f, fr);
        float br = std::pow(lim(ruido(u * 9, w * 9, 40) * .9f), 6.f) * std::exp(-std::pow((x + .55f) / .6f, 2.f)); return c + v3{1.8f, 1.8f, 1.6f} * (br * 6 * paso(0, -.05f, y - hz)); });
    auto per = [](float x) { return -1.02f + .40f * paso(.2f, 1.9f, x) + .1f * paso(-.6f, -1.9f, x) + .012f * std::sin(x * 9); };
    cada(L, [&](float x, float y, v3 &c) { float b = per(x); if (y < b + .01f) c = mix(c, v3{.03f, .16f, .05f}, paso(b + .01f, b - .01f, y)); });
    hierba(L, 26000, 0, .10f, {.03f, .17f, .05f}, {.16f, .38f, .08f}, 9, per); brillo(L, .85f, .22f, {.01f, .05f}); revelar(L, {.92f, 1.05f, .98f, .08f});
}
static void anime2(Lienzo &L) {
    Nubes N; vector<Bola> v; Dado d(21); auto mete = [&](v3 p, float an, float al, int s, float pu = .55f) { auto q = cumulo(p, an, al, s, pu); v.insert(v.end(), q.begin(), q.end()); };
    for (int k = 0; k < 150; k++) { float z = d.entre(-17, -3.2f), x = d.entre(-1.3f, 1.3f) * -z; mete({x, -1.75f + .1f * d(), z}, d.entre(.7f, 1.3f), d.entre(.15f, .5f), 30 + k); }
    mete({-5.3f, -1.6f, -11}, 1.5f, 2.7f, 90, .7f); mete({-7.3f, -1.6f, -11}, 1.3f, 1.7f, 91); mete({-3.5f, -1.6f, -11.5f}, 1.1f, 1.1f, 92); mete({7.6f, -1.6f, -12}, 1.5f, 2.f, 93);
    N.hornear(v, -2.1f); N.sol = norma({.36f, .13f, -.9f}); N.colSol = {2.9f, 1.1f, .5f}; N.colCielo = {.27f, .17f, .38f}; N.colBajo = {.10f, .06f, .20f}; N.frec = 1.6f; N.densidad = 18; N.plata = 2.4f;
    float foco = 1.7f, alza = .06f;
    pintar(L, 1, [&](float x, float y, Dado &) { v3 r = mirar(x, y, foco, alza); float h = lim(r.y * 1.7f + .06f), s = lim(dot(r, N.sol)); v3 c = mix(v3{1.45f, .62f, .30f}, v3{.78f, .27f, .36f}, paso(0, .32f, h)); c = mix(c, v3{.23f, .13f, .36f}, paso(.22f, .7f, h)); c = mix(c, v3{.055f, .06f, .22f}, paso(.55f, 1.05f, h));
        float n = fbm(r.x * 2.6f, r.y * 22 + r.x * 2, 6, 77); c += v3{1.1f, .38f, .32f} * (paso(.05f, .5f, n) * .5f * paso(.12f, .3f, h) * paso(1, .5f, h)); c += v3{1.8f, .85f, .35f} * (std::pow(s, 40.f) * .4f) + v3{7, 4.6f, 2.6f} * paso(.99935f, .99955f, s); c = mix(c, v3{.20f, .10f, .24f}, paso(.0f, -.10f, r.y)); return c + v3{.8f, .8f, 1} * (estrellas(r, .12f, .13f) * paso(.6f, 1, h) * 1.2f); });
    nublar(L, N, foco, alza, 0, [&](v3 r, v3 &c, float &t) { float k = .12f + .6f * std::exp(-std::fabs(r.y + .05f) * 13), s = std::pow(lim(dot(r, N.sol)), 10.f); c = mix(c, mix(v3{.62f, .28f, .36f}, v3{1.7f, .85f, .4f}, s) * (1 - t), k); });
    brillo(L, .9f, .4f, {.01f, .06f, .18f}); revelar(L, {.88f, 1.05f, 1.1f});
}
static void arbol(Lienzo &L, v2 p, float an, float la, float gr, Dado &d, v3 c, int n, float hoja) {   // silhouette tree: tapered strokes and leaf dabs
    float as = (float)L.w / L.h; v2 q = p; int m = max(3, (int)(la * L.h / 3)); auto punto = [&](v2 o, float r, float al) { float X = (o.x / as + 1) * .5f * L.w, Y = (1 - o.y) * .5f * L.h, R = r * L.h / 2; for (int j = (int)(Y - R - 1); j <= Y + R + 1; j++) for (int i = (int)(X - R - 1); i <= X + R + 1; i++) if (i >= 0 && j >= 0 && i < L.w && j < L.h) { v3 &e = L.en(i, j); e = mix(e, c, al * lim(R + .5f - std::hypot(i + .5f - X, j + .5f - Y))); } };
    for (int i = 0; i < m; i++) { an += d.entre(-.05f, .05f); q = q + v2{std::cos(an), std::sin(an)} * (la / m); punto(q, gr * (1 - .4f * i / m), 1); }
    if (n == 0) { for (int i = 0; i < 26; i++) punto(q + v2{d.entre(-1, 1), d.entre(-.7f, .8f)} * hoja, d.entre(.0015f, .005f), 1); return; }
    int k = n > 4 ? 2 : 3; for (int i = 0; i < k; i++) arbol(L, q, an + (i - (k - 1) / 2.f) * d.entre(.45f, .8f) + d.entre(-.2f, .2f), la * d.entre(.66f, .86f), gr * .62f, d, c, n - 1, hoja); }
static void anime3(Lienzo &L) {
    float foco = 1.45f, alza = .36f, hz = -foco * std::tan(alza) + .10f;
    auto cielo = [&](float x, float y) { v3 r = mirar(x, y, foco, alza); float h = lim(r.y * 1.3f); v3 c = mix(v3{.16f, .34f, .46f}, v3{.035f, .085f, .25f}, paso(0, .4f, h)); c = mix(c, v3{.010f, .018f, .085f}, paso(.3f, 1, h)); c += v3{.42f, .22f, .28f} * std::exp(-h * 9);
        float u = x * .80f - y * .60f, w = x * .60f + y * .80f, cen = .18f, b = (u + cen) + .10f * fbm(w * 1.3f, 2, 3, 6), ban = std::exp(-b * b / .055f), nu = fbm(x * 2.1f + 5, y * 2.1f, 7, 8) + .5f, os = paso(-.12f, .30f, fbm(u * 4.5f + 2, w * 2.0f, 7, 12) - .55f * std::exp(-b * b / .006f) + .16f);
        c += mix(v3{.20f, .24f, .62f}, v3{.75f, .44f, .62f}, lim(std::exp(-b * b / .014f) * nu * 1.4f)) * (ban * nu * nu * 1.1f * (.18f + .82f * os)) + v3{.5f, .55f, .7f} * (std::exp(-b * b / .010f) * nu * os * .38f);
        float pol = std::exp(-b * b / .04f); for (int k = 0; k < 3; k++) { float f = 190.f + 130 * k, X = x * f, Y = y * f; int i = (int)std::floor(X), j = (int)std::floor(Y); float p = azar(i, j, 60 + k); if (p < (.014f + .22f * pol * os) * (1 - .22f * k)) { float dx = X - i - .3f - .4f * azar(i, j, 63), dy = Y - j - .3f - .4f * azar(i, j, 64), m = std::pow(azar(i, j, 65), 7.f); v3 t = mix(v3{.7f, .82f, 1.2f}, v3{1.2f, .9f, .7f}, azar(i, j, 66)); c += t * (std::exp(-(dx * dx + dy * dy) / (.012f + .05f * m)) * (.35f + 3.2f * m) * paso(0, .25f, h)); } }
        v2 e{x - .62f, y - .55f}; float lu = dot(e, v2{.86f, .51f}), pe = dot(e, v2{-.51f, .86f}); if (lu > 0 && lu < .34f) c += v3{.9f, 1.1f, 1.4f} * (std::exp(-pe * pe / (3e-6f * (.15f + 1 - lu / .34f))) * std::pow(1 - lu / .34f, 1.6f) * 1.5f); return c; };
    auto monte = [&](float x) { return hz + .035f + .07f * (fbm(x * 1.2f + 4, 1, 6, 14) + .35f) + .02f; };
    auto todo = [&](float x, float y) { float m = monte(x), m2 = m - .02f + .05f * fbm(x * 2.3f, 9, 6, 15); v3 c = cielo(x, y); if (y < m) c = mix(v3{.035f, .075f, .13f}, v3{.075f, .15f, .2f}, paso(m, hz, y)); if (y < m2) c = mix(v3{.012f, .028f, .06f}, v3{.03f, .07f, .1f}, paso(m2, hz, y)); return c; };
    pintar(L, 4, [&](float x, float y, Dado &d) { if (y > hz) return todo(x, y); float p = 1 / (hz - y + .01f), a = fbm(x * p * 1.2f, p * 5, 4, 20); float yy = 2 * hz - y; v3 c = todo(x + a * .012f, yy + a * .03f + d.entre(-.006f, .006f)); return c * (.62f + .15f * a) * v3{.8f, .95f, 1.05f} + v3{.06f, .12f, .16f} * std::exp((y - hz) * 22); });
    auto per = [](float x) { return -1.05f + .36f * std::exp(-std::pow((x - 1.25f) / .62f, 2.f)) + .03f * std::sin(x * 4); }; v3 neg{.004f, .010f, .022f};
    Dado d(12); arbol(L, {1.22f, per(1.22f) - .02f}, 1.62f, .15f, .017f, d, neg, 7, .035f);
    cada(L, [&](float x, float y, v3 &c) { float b = per(x); c = mix(c, neg, paso(b + .003f, b - .003f, y)); }); hierba(L, 9000, 0, .06f, {.004f, .012f, .025f}, {.012f, .03f, .05f}, 19, per);
    brillo(L, .55f, .3f, {.004f, .03f, .1f}); revelar(L, {1.12f, 1.08f, 1.05f});
}
static Alta a1("anime-1", anime1), a2("anime-2", anime2), a3("anime-3", anime3);
