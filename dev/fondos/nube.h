// Volumetric cumulus clouds: puffs baked into a coarse grid, billowy noise on top, sun and sky light.
#pragma once
#include "motor.h"
struct Bola { v3 c; float r; };
struct Nubes {
    v3 a, b; int nx, ny, nz; vector<float> g;          // box and baked shape (positive inside)
    v3 sol{.5f, .6f, .4f}, colSol{3, 2.8f, 2.5f}, colCielo{.35f, .5f, .8f}, colBajo{.3f, .35f, .45f}; float densidad = 22, detalle = 1, frec = 2.2f, plata = 1; int semilla = 0;
    void hornear(const vector<Bola> &bolas, float base);   // base: flat bottom height
    float forma(v3 p) const; float dens(v3 p, int oct) const;
    v3 luzEn(v3 p, v3 r, float d0) const;
    bool trazar(v3 o, v3 r, Dado &d, v3 &col, float &trans, float tMax = 1e9f) const;   // premultiplied colour and transmittance
};
vector<Bola> cumulo(v3 base, float ancho, float alto, int semilla, float punta = .55f);   // one towering cloud
