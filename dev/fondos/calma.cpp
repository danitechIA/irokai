// 静 calma 1-3: hills over a sea of fog at dawn, sage lake, moonlit dunes. Very quiet: many desktops put their widgets here.
#include "terreno.h"
static float colina(float x, float z, float cx, float cz, float r, float h) { float d = ((x - cx) * (x - cx) + (z - cz) * (z - cz)) / (r * r); return h * std::exp(-d); }
static void calma1(Lienzo &L) {
    Mapa m = crear_mapa(2048, 48, [](float x, float z) { float c = cresta(x * .07f + .4f * fbm(x * .1f, z * .1f, 2, 90), z * .1f, 5, 33); return .1f + 3.1f * std::pow(c, 1.3f) * mix(.5f, 1.25f, paso(42, 14, z)) + .12f * fbm(x * .6f, z * .6f, 4, 34); });
    erosionar(m, 500000, 5, .5f);
    Paisaje p{&m, {24, 1.7f, 46}, {24, 2.15f, 30}, 1.8f};
    p.sol = norma({.36f, .17f, -.9f}); p.colSol = {2.3f, 1.35f, .95f}; p.colCielo = {.55f, .42f, .5f}; p.cRoca = {.10f, .06f, .10f}; p.cHierba = {.08f, .05f, .085f}; p.bosque = .55f; p.bosqueAlto = 1.6f; p.tamArbol = .035f; p.cBosque = {.05f, .035f, .055f};
    p.cNiebla = {.80f, .52f, .47f}; p.cNieblaSol = {1.5f, .98f, .68f}; p.niebla = .42f; p.nieblaAlto = .2f; p.nieblaBase = .5f; p.bruma = .03f; p.funde = 32;
    p.cielo = [&](v3 r) { float h = lim(r.y * 1.8f); v3 c = mix(v3{1.25f, .76f, .55f}, v3{.95f, .60f, .54f}, paso(0, .35f, h)); c = mix(c, v3{.50f, .40f, .50f}, paso(.25f, 1.05f, h)); float s = lim(dot(r, p.sol));
        c += v3{1.1f, .65f, .35f} * (std::pow(s, 9.f) * .4f) + v3{2.5f, 1.8f, 1.2f} * paso(.99955f, .99968f, s); return c; };
    pintar(L, 4, [&](float x, float y, Dado &d) { return p.trazar(x, y, d); }); brillo(L, .9f, .35f, {.02f, .08f, .2f}); revelar(L, {.56f, 1.06f, 1.2f});
}
static void calma2(Lienzo &L) {
    Mapa m = crear_mapa(2048, 48, [](float x, float z) {
        float h = colina(x, z, 5, 22, 7, 2.1f) + colina(x, z, 43, 20, 8, 2.4f) + colina(x, z, 14, 9, 7, 2.6f) + colina(x, z, 33, 7, 9, 3.f) + colina(x, z, 24, 3, 9, 2.f) + colina(x, z, 30.6f, 33, .85f, .34f) + colina(x, z, 29.6f, 33.4f, .6f, .2f);
        return h * (1 + .55f * fbm(x * .35f, z * .35f, 6, 41)) + .05f * fbm(x * 2, z * 2, 4, 42) * paso(.05f, .3f, h); });
    erosionar(m, 500000, 6, .5f);
    Paisaje p{&m, {24, .95f, 46}, {24, 1.72f, 30}, 1.8f};
    p.sol = norma({-.45f, .4f, -.7f}); p.colSol = {1.5f, 1.4f, 1.05f}; p.colCielo = {.6f, .75f, .72f}; p.bosque = .95f; p.bosqueAlto = 2.6f; p.tamArbol = .07f; p.cBosque = {.035f, .075f, .06f}; p.cHierba = {.09f, .14f, .09f}; p.agua = .13f; p.olas = .01f; p.cAgua = {.02f, .045f, .045f};
    p.cNiebla = {.62f, .80f, .75f}; p.cNieblaSol = {1.1f, 1.1f, .88f}; p.niebla = .15f; p.nieblaAlto = .25f; p.bruma = .022f; p.funde = 36;
    p.cielo = [&](v3 r) { float h = lim(r.y * 1.7f); v3 c = mix(v3{.98f, 1.0f, .86f}, v3{.58f, .78f, .73f}, paso(0, .5f, h)); c = mix(c, v3{.30f, .52f, .52f}, paso(.3f, 1.1f, h)); return c + v3{.5f, .4f, .2f} * (std::pow(lim(dot(r, p.sol)), 5.f) * .4f); };
    pintar(L, 4, [&](float x, float y, Dado &d) { return p.trazar(x, y, d); }); brillo(L, .8f, .2f, {.02f, .1f}); revelar(L, {.6f, 1.1f, 1.25f});
}
static void calma3(Lienzo &L) {
    Mapa m = crear_mapa(2560, 48, [](float x, float z) {   // dunes: long gentle windward side, sharp slip face
        float a = 0; for (int k = 0; k < 3; k++) { float f = .055f * std::pow(1.9f, (float)k), u = z * f + .5f * f * x + 1.2f * fbm(x * f * .8f, z * f * .5f, 3, 50 + k); u = fract(u); float s = u < .72f ? std::pow(u / .72f, 1.4f) : std::pow(1 - (u - .72f) / .28f, 1.1f); a += s * 2.1f * std::pow(.3f, (float)k); }
        return .1f + a * mix(.5f, 1.25f, paso(43, 18, z)); });
    { vector<float> t = m.h; for (int q = 0; q < 8; q++) { for (int j = 1; j < m.n - 1; j++) for (int i = 1; i < m.n - 1; i++) { size_t o = (size_t)j * m.n + i; t[o] = (m.h[o] * 2 + m.h[o - 1] + m.h[o + 1] + m.h[o - m.n] + m.h[o + m.n]) / 6; } m.h = t; } }
    Paisaje p{&m, {24, 1.95f, 46}, {24, 2.35f, 30}, 1.7f};
    p.sol = norma({-.62f, .32f, -.42f}); p.colSol = {.75f, .9f, 1.35f}; p.colCielo = {.10f, .14f, .27f}; p.cRoca = p.cHierba = {.34f, .33f, .40f}; p.detalle = .04f; p.mate = .12f; p.funde = 30;
    p.cNiebla = {.085f, .115f, .24f}; p.cNieblaSol = {.2f, .24f, .4f}; p.niebla = .06f; p.nieblaAlto = .5f; p.bruma = .032f; v3 luna = norma({-.28f, .335f, -.9f});
    p.cielo = [&, luna](v3 r) { float h = lim(r.y * 1.7f); v3 c = mix(v3{.17f, .2f, .37f}, v3{.055f, .08f, .19f}, paso(0, .45f, h)); c = mix(c, v3{.013f, .02f, .062f}, paso(.25f, 1, h)); float s = lim(dot(r, luna));
        c += v3{.35f, .42f, .7f} * (std::pow(s, 60.f) * .22f + std::pow(s, 700.f) * .4f); float disco = paso(.99972f, .9998f, s); v3 q = (r - luna) * 60; float mar = .72f + .4f * fbm(q.x * .8f, q.y * .8f, 4, 44);
        return mix(c + v3{.9f, .95f, 1.1f} * (estrellas(r, .14f, .13f) * paso(.15f, .5f, h) * 1.6f), v3{1.1f, 1.12f, 1.15f} * mar, disco); };
    pintar(L, 4, [&](float x, float y, Dado &d) { return p.trazar(x, y, d); }); brillo(L, .6f, .3f, {.02f, .08f}); revelar(L, {1.0f, 1.08f, 1.0f});
}
static Alta a1("calma-1", calma1), a2("calma-2", calma2), a3("calma-3", calma3);
