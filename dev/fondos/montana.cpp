// 山 montana 1-3: alpine lake at blue hour, copper mesas at dusk, forest ridges in the mist.
#include "terreno.h"
static float sierra(float x, float z, int sem, float esc) {   // warped ridges, 0..~1
    float wx = x + 1.6f * fbm(x * .16f, z * .16f, 3, sem + 60), wz = z + 1.6f * fbm(x * .16f + 7, z * .16f, 3, sem + 61); return std::pow(cresta(wx * esc, wz * esc, 7, sem), 1.3f); }
static void montana1(Lienzo &L) {
    Mapa m = crear_mapa(2560, 48, [](float x, float z) {
        float lejos = paso(33, 15, z + 1.5f * std::sin(x * .5f)), pico = .62f + .62f * std::exp(-std::pow((x - 29.5f) / 4.2f, 2.f)) + .22f * std::exp(-std::pow((x - 14) / 4.f, 2.f));
        float orilla = paso(2.2f, 7, std::fabs(x - 23.5f - .8f * std::sin(z * .5f))) * .42f * (1 - lejos);       // low wooded shores around the lake
        return .06f + 7.4f * sierra(x, z, 3, .15f) * lejos * pico + orilla * (.6f + fbm(x * .5f, z * .5f, 4, 5)) + .5f * lejos; });
    erosionar(m, 1900000, 4);
    Paisaje p{&m, {24, .92f, 45}, {24, 2.75f, 30}, 1.85f};
    p.sol = norma({-.8f, .26f, -.1f}); p.colSol = {1.75f, 1.2f, 1.05f}; p.colCielo = {.2f, .32f, .6f}; p.funde = 34; p.nieve = 1.7f; p.bosque = .85f; p.bosqueAlto = 1.5f; p.tamArbol = .055f; p.agua = .2f; p.olas = .012f; p.cAgua = {.004f, .01f, .02f};
    p.cNiebla = {.15f, .24f, .43f}; p.cNieblaSol = {.55f, .42f, .5f}; p.niebla = .11f; p.nieblaAlto = .34f; p.bruma = .012f;
    p.cielo = [&](v3 r) { float h = lim(r.y * 1.7f); v3 c = mix(v3{.46f, .40f, .52f}, v3{.10f, .19f, .40f}, paso(0, .4f, h)); c = mix(c, v3{.014f, .034f, .11f}, paso(.28f, 1, h));
        c += v3{.5f, .24f, .2f} * (std::exp(-h * 8) * (.3f + .7f * lim(.5f - r.x))); return c + v3{.9f, .95f, 1.1f} * (estrellas(r, .16f, .13f) * paso(.25f, .7f, h) * 1.6f); };
    pintar(L, 4, [&](float x, float y, Dado &d) { return p.trazar(x, y, d); }); brillo(L, .5f, .25f, {.01f, .05f}); revelar(L, {.88f, 1.05f, 1.02f});
}
static void montana2(Lienzo &L) {
    Mapa m = crear_mapa(2560, 48, [](float x, float z) {
        float n = .5f + .75f * fbm(x * .13f + 4, z * .13f, 5, 71), h = 0; n += .10f * fbm(x * .9f, z * .9f, 4, 75);
        for (int k = 0; k < 4; k++) h += .62f * paso(.50f + k * .075f, .52f + k * .075f, n);                         // stepped mesas
        float hueco = paso(3.5f, 8.5f, std::fabs(x - 23)); float cerca = paso(44, 34, z);
        return h * mix(.05f, 1, max(hueco, paso(19, 12, z) * .55f)) * cerca * 1.15f + .10f + .22f * fbm(x * .35f, z * .35f, 5, 77); });
    erosionar(m, 1300000, 9, .7f);
    Paisaje p{&m, {23, 1.15f, 46.5f}, {23.4f, 2.45f, 30}, 1.7f};
    p.sol = norma({.42f, .13f, -.8f}); p.colSol = {3.6f, 1.75f, .85f}; p.colCielo = {.42f, .27f, .36f}; p.cRoca = {.42f, .17f, .09f}; p.cHierba = {.2f, .10f, .055f}; p.funde = 32; p.estratos = .32f; p.bosque = .16f; p.bosqueAlto = .5f; p.tamArbol = .045f; p.cBosque = {.05f, .035f, .022f};
    p.cNiebla = {.56f, .27f, .22f}; p.cNieblaSol = {1.5f, .78f, .4f}; p.niebla = .055f; p.nieblaAlto = .6f; p.bruma = .028f;
    p.cielo = [&](v3 r) { float h = lim(r.y * 1.7f); v3 c = mix(v3{1.15f, .52f, .26f}, v3{.52f, .2f, .22f}, paso(0, .38f, h)); c = mix(c, v3{.10f, .058f, .13f}, paso(.22f, .95f, h));
        float s = lim(dot(r, p.sol)); c += v3{1.6f, .8f, .35f} * (std::pow(s, 14.f) * .45f + std::pow(s, 90.f) * .8f); float n = fbm(r.x * 5 + 2, r.y * 34 + r.x * 3, 5, 80);
        return c + v3{1.1f, .42f, .26f} * (paso(.02f, .5f, n) * .55f * paso(.02f, .2f, h) * paso(.95f, .4f, h)); };
    pintar(L, 4, [&](float x, float y, Dado &d) { return p.trazar(x, y, d); }); brillo(L, .8f, .3f, {.012f, .06f, .16f}); revelar(L, {.66f, 1.06f, 1.08f});
}
static void montana3(Lienzo &L) {
    Mapa m = crear_mapa(2048, 48, [](float x, float z) { float lejos = paso(43, 20, z); return .1f + (4.2f * sierra(x, z, 23, .11f) + .5f * fbm(x * .3f, z * .3f, 4, 25)) * mix(.32f, 1.2f, lejos) * (.75f + .35f * std::fabs(x - 24) / 24 * 2); });
    erosionar(m, 700000, 24, .6f); for (float &v : m.h) v = max(0.f, v);
    Paisaje p{&m, {24, 1.75f, 46.5f}, {24, 2.2f, 30}, 1.75f};
    p.sol = norma({-.55f, .5f, -.55f}); p.colSol = {1.25f, 1.2f, .85f}; p.colCielo = {.42f, .55f, .5f}; p.bosque = 1; p.bosqueAlto = 9; p.tamArbol = .062f; p.cBosque = {.028f, .062f, .036f}; p.cHierba = {.05f, .09f, .04f};
    p.cNiebla = {.40f, .56f, .49f}; p.cNieblaSol = {.95f, .95f, .72f}; p.niebla = .2f; p.nieblaAlto = .30f; p.nieblaBase = .42f; p.bruma = .035f; p.funde = 30;
    p.cielo = [&](v3 r) { float h = lim(r.y * 1.7f); v3 c = mix(v3{.62f, .74f, .62f}, v3{.27f, .42f, .37f}, paso(0, .55f, h)); c = mix(c, v3{.10f, .2f, .18f}, paso(.35f, 1.1f, h)); float s = lim(dot(r, p.sol)); return c + v3{.8f, .75f, .45f} * (std::pow(s, 7.f) * .35f); };
    pintar(L, 4, [&](float x, float y, Dado &d) { return p.trazar(x, y, d); }); brillo(L, .6f, .2f, {.02f, .09f}); revelar(L, {.62f, 1.12f, 1.25f});
}
static Alta a1("montana-1", montana1), a2("montana-2", montana2), a3("montana-3", montana3);
