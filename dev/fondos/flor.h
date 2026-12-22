// Cherry blossom: flowers, loose petals and branches drawn as soft splats with depth of field.
#pragma once
#include "motor.h"
struct Flor { v2 c; float r, giro, incl, dir, borroso; v3 tono; int sem; };
void flor(Lienzo &L, const Flor &f, v3 luz);  void petalo(Lienzo &L, const Flor &f, v3 luz);
struct Rama { v2 a, b; float ga, gb; };
void ramas(vector<Rama> &r, vector<v2> &puntas, v2 p, float an, float la, float gr, int n, Dado &d);
void dibujar_ramas(Lienzo &L, const vector<Rama> &r, v3 c, v3 luz, float borroso);
void capa_borrosa(Lienzo &L, float r, const std::function<void(Lienzo &)> &dibuja);
