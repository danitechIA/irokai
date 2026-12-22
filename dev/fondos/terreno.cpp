#include "terreno.h"
void erosionar(Mapa &m, int gotas, int semilla, float fuerza) {
    int n = m.n; float esc = n / m.lado; vector<float> &h = m.h; for (float &v : h) v *= esc;   // (heights in cells)
    const int R = 3; vector<int> bx, by; vector<float> bp; float sp = 0;
    for (int y = -R; y <= R; y++) for (int x = -R; x <= R; x++) { float d = std::sqrt((float)x * x + y * y); if (d < R) { bx.push_back(x); by.push_back(y); bp.push_back(1 - d / R); sp += 1 - d / R; } }
    for (float &v : bp) v /= sp;
    Dado d(semilla);
    for (int g = 0; g < gotas; g++) {
        float x = d.entre(R + 1, n - R - 3), y = d.entre(R + 1, n - R - 3), dx = 0, dy = 0, vel = 1, agua = 1, sed = 0;
        for (int k = 0; k < 64; k++) {
            int i = (int)x, j = (int)y; float u = x - i, v = y - j; float *q = &h[(size_t)j * n + i]; float a = q[0], b = q[1], c = q[n], e = q[n + 1];
            float gx = (b - a) * (1 - v) + (e - c) * v, gy = (c - a) * (1 - u) + (e - b) * u, h0 = mix(mix(a, b, u), mix(c, e, u), v);
            dx = dx * .1f - gx * .9f; dy = dy * .1f - gy * .9f; float l = std::sqrt(dx * dx + dy * dy); if (l < 1e-6f) break;
            dx /= l; dy /= l; float nx = x + dx, ny = y + dy; if (nx < R + 1 || ny < R + 1 || nx > n - R - 3 || ny > n - R - 3) break;
            int i2 = (int)nx, j2 = (int)ny; float u2 = nx - i2, w2 = ny - j2; float *q2 = &h[(size_t)j2 * n + i2]; float h1 = mix(mix(q2[0], q2[1], u2), mix(q2[n], q2[n + 1], u2), w2), dh = h1 - h0;
            float cap = max(-dh, .01f) * vel * agua * 4 * fuerza;
            if (sed > cap || dh > 0) { float s = dh > 0 ? min(dh, sed) : (sed - cap) * .3f; sed -= s; q[0] += s * (1 - u) * (1 - v); q[1] += s * u * (1 - v); q[n] += s * (1 - u) * v; q[n + 1] += s * u * v; }
            else { float s = min((cap - sed) * .3f, -dh); for (size_t w = 0; w < bx.size(); w++) h[(size_t)(j + by[w]) * n + i + bx[w]] -= s * bp[w]; sed += s; }
            vel = std::sqrt(max(0.f, vel * vel - dh * 4)); agua *= .985f; x = nx; y = ny;
        }
    }
    m.alto = 0; for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) { float &v = h[(size_t)j * n + i], b = min(min(i, n - 1 - i), min(j, n - 1 - j)) / (float)n; v *= paso(0, .07f, b + .012f * ruido(i * .02f, j * .02f, 3)) / esc; m.alto = max(m.alto, v); }   // (the borders sink: no flat slabs on the horizon)
}
float estrellas(v3 r, float dens, float tam) {
    float u = std::atan2(r.x, -r.z) * 260, v = std::asin(lim(r.y, -1, 1)) * 260; int i = (int)std::floor(u), j = (int)std::floor(v); uint32_t k = clave(i, j, 11);
    if ((k & 1023) / 1023.f >= dens) return 0;
    float x = i + .3f + .4f * ((k >> 10) & 255) / 255.f, y = j + .3f + .4f * ((k >> 18) & 255) / 255.f, q = std::pow(azar(i, j, 12), 9.f), d = ((u - x) * (u - x) + (v - y) * (v - y)) / (tam * tam * (.35f + q));
    return std::exp(-d) * (.05f + q); }
float Paisaje::altura(float x, float z, float dist, int *que) const {
    float b = m->rapido(x, z), h = b; if (que) *que = 0;
    if (bosque > 0 && b < bosqueAlto && b > agua + .01f && dist < 60) {   // each cell holds a tree: a pointed cone with ragged branches
        float t = tamArbol, gx = x / t, gz = z / t; int ci = (int)std::floor(gx), cj = (int)std::floor(gz); float mejor = 0;
        for (int q = -1; q <= 1; q++) for (int p = -1; p <= 1; p++) {
            uint32_t k = clave(ci + p, cj + q, 7 + semilla); float px = ci + p + .5f + ((k & 255) / 255.f - .5f) * .8f, pz = cj + q + .5f + (((k >> 8) & 255) / 255.f - .5f) * .8f, r1 = ((k >> 16) & 255) / 255.f;
            float dx = gx - px, dz = gz - pz, r2 = dx * dx + dz * dz, al = .9f + 1.7f * r1, an = .42f + .2f * r1; if (r2 > an * an) continue;
            if (ruido(px * t * 1.7f, pz * t * 1.7f, 55) * .7f + .5f + (r1 - .5f) * .5f > bosque * 1.35f * paso(bosqueAlto, bosqueAlto * .8f, b)) continue;
            float c = (1 - std::sqrt(r2) / an) * al; if (dist < 14) c -= .16f * fract(c * 4.5f) * (.6f + .4f * std::sin(std::atan2(dz, dx) * 7 + r1 * 20));
            mejor = max(mejor, c); }
        if (mejor > 0) { h += mejor * t; if (que) *que = 1; }
    }
    return h;
}
v3 Paisaje::rayo(v3 o, v3 r, Dado &d, int nivel) const {
    float t = .02f + d() * .02f, tAnt = t; bool choca = false, enAgua = false; float techo = m->alto + tamArbol * 3;
    if (o.y > techo) { if (r.y >= 0) t = lejos; else t = max(t, (techo - o.y) / r.y); }
    float tAgua = r.y < 0 && agua > -1e8f ? (agua - o.y) / r.y : 1e9f;
    for (int i = 0; i < 640 && t < lejos; i++) {
        v3 p = o + r * t; if (p.y > techo && r.y > 0) { t = lejos; break; }
        if (t > tAgua) { t = tAgua; enAgua = choca = true; break; }
        float dh = p.y - altura(p.x, p.z, t);
        if (dh < .0006f * t) { choca = true; float a = tAnt, b = t; for (int k = 0; k < 7; k++) { float c = (a + b) / 2; v3 q = o + r * c; if (q.y < altura(q.x, q.z, c)) b = c; else a = c; } t = b; if (t > tAgua) { t = tAgua; enAgua = true; } break; }
        tAnt = t; t += max(.0012f * t + .0006f, dh * .24f);
    }
    v3 col;
    if (!choca || t >= lejos) { t = lejos; choca = false; col = cielo(r); }
    else {
        v3 p = o + r * t;
        if (enAgua) {
            float e = olas / (1 + t * .25f); v3 n = norma({fbm(p.x * 5, p.z * 14, 3, 3) * e, 1, fbm(p.x * 5 + 9, p.z * 14, 3, 4) * e}), q = reflejo(r, n); q.y = std::fabs(q.y) + 1e-4f; q = norma(q);
            float f = .03f + .97f * std::pow(1 - lim(-dot(r, n)), 4.f); v3 re = nivel < 1 ? rayo(p + v3{0, .001f, 0}, q, d, nivel + 1) : cielo(q); col = cAgua + re * f;
        } else {
            int que; altura(p.x, p.z, t, &que); float e = max(.0015f * t, m->lado / m->n * .8f); if (que) e = max(.0006f * t, .004f);
            v3 n = norma({altura(p.x - e, p.z, t) - altura(p.x + e, p.z, t), 2 * e, altura(p.x, p.z - e, t) - altura(p.x, p.z + e, t)});
            float eb = m->lado / m->n * 6, a1 = m->rapido(p.x - eb, p.z), a2 = m->rapido(p.x + eb, p.z), a3 = m->rapido(p.x, p.z - eb), a4 = m->rapido(p.x, p.z + eb), nb = norma({a1 - a2, 2 * eb, a3 - a4}).y;
            float ao = lim(.62f + (m->rapido(p.x, p.z) - .25f * (a1 + a2 + a3 + a4)) / eb * 1.3f, .25f, 1); v3 alb;
            if (que) { alb = cBosque * (.7f + .7f * azar((int)std::floor(p.x / tamArbol), (int)std::floor(p.z / tamArbol), 5)); n = norma(n + v3{0, .35f, 0}); ao = lim(.35f + (p.y - m->rapido(p.x, p.z)) / tamArbol * .5f, .3f, 1); }
            else {
                float g = fbm(p.x * 9, p.z * 9, 5, 21), f = fbm(p.x * 40, p.y * 60 + p.z * 40, 3, 25);
                alb = mix(cRoca * (1 + mate * (-.25f + .7f * g + .5f * f)), cHierba * (1 + mate * (-.2f + .8f * g)), paso(.72f, .88f, n.y + g * .12f) * paso(bosqueAlto * 1.35f, bosqueAlto * .9f, p.y));
                if (estratos > 0) { float s = std::sin(p.y * 38 + fbm(p.x * 1.5f, p.z * 1.5f, 3, 31) * 5) * .5f + .5f * std::sin(p.y * 97 + g * 4); alb = alb * (1 + estratos * s * paso(.9f, .6f, n.y)); }
                float ni = paso(nieve - .12f, nieve + .12f, p.y + g * .35f) * paso(.42f, .68f, n.y * .6f + nb * .4f + g * .12f); alb = mix(alb, cNieve, ni);
                n = norma(n + v3{f * .35f, 0, g * .3f} * (.6f * detalle * (1 - ni * .8f)));
            }
            float s = lim(dot(n, sol)); if (s > 0) { float st = .02f + .004f * t, k = 1; for (int i = 0; i < 70; i++) { v3 q = p + sol * st; if (q.y > techo) break; float dh = q.y - altura(q.x, q.z, que ? t : t + 20); k = min(k, 9 * dh / st); if (k < .01f) { k = 0; break; } st += max(.012f + st * .02f, dh * .5f); } s *= lim(k); }
            col = alb * (colSol * s + colCielo * (ao * (.55f + .45f * n.y)) + colSol * (.08f * ao * lim(.5f - .5f * dot(n, v3{sol.x, 0, sol.z}))));
        }
    }
    // height fog (analytic) plus thin haze, tinted towards the sun
    float k = 1 / nieblaAlto, a0 = niebla * std::exp(-(o.y - nieblaBase) * k), ry = std::fabs(r.y) < 1e-4f ? 1e-4f : r.y;
    float od = lim(a0 * (1 - std::exp(lim(-t * ry * k, -60, 30))) / (ry * k), 0, 50); v3 pn = o + r * min(t, 25.f);
    od *= lim(1 + .9f * fbm(pn.x * .35f + 3, pn.z * .35f + pn.y * 1.5f, 4, 40), .25f, 2);
    float s = std::pow(lim(dot(r, sol)), 6.f);
    if (choca && t > funde && !enAgua) col = mix(col, cielo(norma({r.x, max(r.y, .0f), r.z})), paso(funde, funde * 1.6f, t));   // the edge of the map melts into the sky
    return mix(mix(cNiebla, cNieblaSol, s * .85f), col, std::exp(-(od + (choca ? bruma * t : 0))));
}
v3 Paisaje::trazar(float x, float y, Dado &d) const { v3 f = norma(mira - ojo), a = norma(cruz(f, v3{0, 1, 0})), b = cruz(a, f); return rayo(ojo, norma(f * foco + a * x + b * y), d, 0); }
