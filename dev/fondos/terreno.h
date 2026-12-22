// Mountains: height map with droplet erosion and a ray marcher with sun, shadows, fog, forest and still water.
#pragma once
#include "motor.h"
struct Mapa { int n; float lado; vector<float> h; float alto = 0;
    float rapido(float x, float z) const { x = lim(x / lado * n, 0, n - 1.01f); z = lim(z / lado * n, 0, n - 1.01f); int i = (int)x, j = (int)z; float u = x - i, v = z - j; const float *q = &h[(size_t)j * n + i];
        return mix(mix(q[0], q[1], u), mix(q[n], q[n + 1], u), v); } };
template <class F> Mapa crear_mapa(int n, float lado, F f) { Mapa m{n, lado, vector<float>((size_t)n * n)};
#pragma omp parallel for num_threads(HILOS)
    for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) m.h[(size_t)j * n + i] = f(i * lado / n, j * lado / n);
    for (float v : m.h) m.alto = max(m.alto, v);
    return m; }
void erosionar(Mapa &m, int gotas, int semilla, float fuerza = 1);   // droplets carry sediment downhill
float estrellas(v3 r, float dens, float tam);
struct Paisaje {
    const Mapa *m; v3 ojo, mira; float foco = 1.6f; v3 sol; v3 colSol{3, 2.6f, 2.1f}, colCielo{.35f, .5f, .8f};
    float nieve = 1e9f; v3 cNieve{.9f, .93f, 1}, cRoca{.16f, .14f, .13f}, cHierba{.05f, .09f, .04f}, cBosque{.02f, .045f, .03f};
    float bosque = 0, bosqueAlto = 1e9f, tamArbol = .05f;            // trees: amount 0..1, highest altitude and size
    float agua = -1e9f, olas = .02f; v3 cAgua{.01f, .02f, .03f};
    float niebla = .02f, nieblaAlto = .3f, nieblaBase = 0, bruma = .01f; v3 cNiebla{.6f, .7f, .85f}, cNieblaSol{1, .8f, .6f};
    float lejos = 120, detalle = 1, mate = 1, estratos = 0, funde = 1e9f; int semilla = 0;
    std::function<v3(v3)> cielo;
    v3 trazar(float x, float y, Dado &d) const;
    v3 rayo(v3 o, v3 r, Dado &d, int nivel) const;
    float altura(float x, float z, float dist, int *que = nullptr) const;
};
