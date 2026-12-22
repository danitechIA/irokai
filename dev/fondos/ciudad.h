// Procedural city: a grid of buildings traced cell by cell, with lit windows, rooftops and haze.
#pragma once
#include "motor.h"
struct Ciudad {
    int semilla = 1, lejos = 90; float calle = .16f, alto = 1.6f, encendidas = .35f, ventana = .075f, piso = .095f, niebla = .03f, suelo = 0, mojado = 0, agua = 0;   // agua > 0: river between z = -agua and the viewer
    v3 cMuro{.05f, .055f, .08f}, cNiebla{.2f, .2f, .3f}, sol{.5f, .4f, -.6f}, colSol, colCielo{.1f, .12f, .2f}, luzA{1.6f, 1.0f, .5f}, luzB{.7f, .9f, 1.3f}, luzC{1.5f, .5f, .7f}; bool plano = false;
    std::function<v3(v3)> cielo; std::function<float(int, int)> altura;   // height of the block in each cell
    v3 rayo(v3 o, v3 r, Dado &d, int nivel = 0, float *dist = nullptr, int *id = nullptr) const;
};
struct Camara { v3 ojo, mira; float foco = 1.6f, diafragma = 0, enfoque = 5; void rayo(float x, float y, Dado &d, v3 &o, v3 &r) const { v3 f = norma(mira - ojo), a = norma(cruz(f, v3{0, 1, 0})), b = cruz(a, f); r = norma(f * foco + a * x + b * y); o = ojo;
    if (diafragma > 0) { v3 q = ojo + r * (enfoque / dot(r, f)); float an = d() * 6.2831853f, u = std::sqrt(d()) * diafragma; o = ojo + a * (std::cos(an) * u) + b * (std::sin(an) * u); r = norma(q - o); } } };
