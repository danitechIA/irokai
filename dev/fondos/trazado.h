// Small path tracer over signed distances: studio-lit objects (lacquer, glass, gold, porcelain).
#pragma once
#include "motor.h"
struct Material { v3 color{.8f, .8f, .8f}; float metal = 0, rug = .4f, laca = 0, vidrio = 0; v3 emite, absorbe; float ior = 1.45f; };
struct Foco { v3 col, c; float a, b, s; };            // softbox far away: colour, direction, half width, half height, edge
struct Rayos {
    vector<Foco> focos;                                // sampled directly from matte surfaces, so they converge with few rays
    std::function<float(v3, int &)> sdf;               // distance and material index
    vector<Material> mat; std::function<v3(v3)> luz;   // environment light by direction
    std::function<void(v3, int, Material &)> textura; v3 ojo{0, 0, 6}, mira; float foco = 2.4f, lejos = 30, diafragma = 0, enfoque = 6; int saltos = 6; std::function<v3(float, float)> fondo;   // optional backdrop
    v3 trazar(float x, float y, Dado &d) const;
};
void limpiar(Lienzo &L, const Lienzo &varianza, int pasos = 3);   // edge-aware denoiser (guided by the picture itself)
void render(Lienzo &L, const Rayos &R, int spp, float escala = 1);
