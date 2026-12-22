#include "ciudad.h"
static bool caja(v3 o, v3 r, v3 a, v3 b, float &t, v3 &n) { const float *O = &o.x, *R = &r.x, *A = &a.x, *B = &b.x; float t0 = 1e-4f, t1 = 1e9f; int e = -1; for (int k = 0; k < 3; k++) { float inv = 1 / (std::fabs(R[k]) < 1e-7f ? 1e-7f : R[k]), u = (A[k] - O[k]) * inv, v = (B[k] - O[k]) * inv; if (u > v) std::swap(u, v); if (u > t0) { t0 = u; e = k; } t1 = min(t1, v); } if (t0 >= t1 || e < 0) return false; t = t0; n = {}; (&n.x)[e] = R[e] > 0 ? -1 : 1; return true; }
v3 Ciudad::rayo(v3 o, v3 r, Dado &d, int nivel, float *dist, int *id) const {
    int i = (int)std::floor(o.x), j = (int)std::floor(o.z), si = r.x > 0 ? 1 : -1, sj = r.z > 0 ? 1 : -1; float dx = 1 / max(1e-7f, std::fabs(r.x)), dz = 1 / max(1e-7f, std::fabs(r.z)), tx = ((si > 0 ? i + 1 : i) - o.x) / (std::fabs(r.x) < 1e-7f ? 1e-7f : r.x), tz = ((sj > 0 ? j + 1 : j) - o.z) / (std::fabs(r.z) < 1e-7f ? 1e-7f : r.z);
    float t = 1e9f; v3 n; uint32_t k = 0; int parte = -1, ci = 0, cj = 0; v3 ba, bb;
    for (int q = 0; q < lejos * 2; q++) {
        float H = agua > 0 && j > -agua ? 0 : (altura ? altura(i, j) : alto * (.35f + 1.3f * std::pow(azar(i, j, semilla), 2.f)));
        if (H > 0) { uint32_t h = clave(i, j, semilla + 5); float in = calle * (.5f + .5f * ((h & 63) / 63.f)), x0 = i + in, x1 = i + 1 - in * .9f, z0 = j + in, z1 = j + 1 - in; auto prueba = [&](v3 a, v3 b, int p) { float u; v3 m; if (caja(o, r, a, b, u, m) && u < t) { t = u; n = m; k = h; parte = p; ci = i; cj = j; ba = a; bb = b; } };
            prueba({x0, 0, z0}, {x1, H, z1}, 0); float f = ((h >> 6) & 63) / 63.f;
            if (f > .45f) prueba({x0 + .14f, H, z0 + .14f}, {x1 - .14f, H * (1.12f + .15f * f), z1 - .14f}, 0); float cx = mix(x0, x1, .3f + .4f * f), cz = mix(z0, z1, .35f); prueba({cx - .07f, H, cz - .06f}, {cx + .07f, H + .06f, cz + .06f}, 1); prueba({cx + .12f, H, cz + .1f}, {cx + .2f, H + .04f, cz + .2f}, 1);
            if (f < .3f && H > alto * .7f) prueba({cx - .006f, H, cz - .006f}, {cx + .006f, H + .45f, cz + .006f}, 2); }
        if (t < min(tx, tz)) break; if (tx < tz) { i += si; tx += dx; } else { j += sj; tz += dz; } if (r.y > 0 && o.y + r.y * min(tx, tz) > alto * 6) break; }
    float ts = r.y < 0 ? (suelo - o.y) / r.y : 1e9f; bool piso_ = ts < t; if (piso_) t = ts; if (dist) *dist = min(t, 1e6f); if (id) *id = piso_ ? 1 : t > 1e8f ? 0 : (int)(k | 2) ^ (int)(n.x * 7 + n.y * 13 + n.z * 29) ^ parte * 91;
    if (t > lejos) { if (dist) *dist = 1e6f; if (id) *id = 0; return mix(cielo(r), cNiebla, .0f + (r.y < 0 ? 1 : std::exp(-r.y * 30) * .5f)); }
    v3 p = o + r * t, c;
    if (piso_) {
        bool rio = agua > 0 && p.z > -agua; v3 al = v3{.02f, .021f, .028f} * (1 + .3f * fbm(p.x * 3, p.z * 3, 4, 2)); c = al * (colCielo * 1.5f);
        if ((mojado > 0 || rio) && nivel < 1) { float e = rio ? .035f : .012f / mojado; v3 m = norma({fbm(p.x * (rio ? 2 : 6), p.z * (rio ? 7 : 6), 4, 3) * e, 1, fbm(p.x * (rio ? 2 : 6) + 9, p.z * (rio ? 7 : 6), 4, 4) * e * 1.6f + (d() - .5f) * (rio ? .015f : .05f)}); v3 q = reflejo(r, m); q.y = std::fabs(q.y); float f = .05f + .95f * std::pow(1 - lim(-dot(r, m)), rio ? 3.f : 4.f); c += rayo(p + v3{0, .001f, 0}, norma(q), d, 1) * (f * (rio ? .9f : mojado)); }
        if (!rio) { float u = fract(p.x), w = fract(p.z), linea = 0; if (min(u, 1 - u) < .006f && fract(p.z * 7) < .5f) linea = 1; if (min(w, 1 - w) < .006f && fract(p.x * 7) < .5f) linea = 1; c += v3{.12f, .11f, .10f} * linea * luz(colCielo) * 2; }
    } else {
        float tono = .55f + .9f * ((k >> 12) & 255) / 255.f; v3 al = cMuro * tono; float s = max(0.f, dot(n, sol)); v3 lz = colCielo * (.55f + .45f * n.y + .15f * n.x) + colSol * s; if (luz(colSol) > 0 && s > 0 && nivel == 0) { Dado d2(3); float u; rayo(p + n * .002f, sol, d2, 2, &u); if (u < 1e5f) lz = lz - colSol * s; }
        lz = lz * (.45f + .55f * lim(p.y * 1.3f)); c = al * lz;
        if (parte == 0 && n.y == 0) {
            float u = n.x != 0 ? p.z - ba.z : p.x - ba.x, an = n.x != 0 ? bb.z - ba.z : bb.x - ba.x, W = ventana * (.7f + .9f * ((k >> 20) & 15) / 15.f), P = piso; int nc = max(1, (int)(an / W)); W = an / nc; int cu = (int)(u / W), cv = (int)(p.y / P); float fu = fract(u / W), fv = fract(p.y / P); int est = (k >> 24) & 3; float mu = est == 1 ? .04f : est == 2 ? .3f : .2f, mv = est == 1 ? .30f : .24f;
            if (fu > mu && fu < 1 - mu && fv > mv && fv < .86f && p.y < bb.y - P * .4f) { float q = azar(cu + ci * 131, cv, cj * 17 + semilla + (n.x != 0 ? 7 : 3)), oc = encendidas * (.5f + 1.1f * ((k >> 8) & 15) / 15.f); if (est == 1) q = mix(q, azar(ci, cv, cj + 40), .6f);
                v3 cr = cielo(norma(reflejo(r, n) + v3{0, .15f, 0})) * (.10f + .35f * std::pow(1 - std::fabs(dot(r, n)), 3.f)) + al * lz * .25f; c = cr;
                if (q < oc) { float b = .35f + 1.1f * azar(cu, cv, ci * 7 + cj); v3 L = azar(cu, cv + 9, ci + cj * 5) < .72f ? luzA : azar(cu, cv, ci - cj) < .8f ? luzB : luzC; float cort = .75f + .4f * fv - .5f * paso(.55f, .5f, std::fabs(fu - .5f) * 2) * (azar(cu, cv, 77) < .3f); c += L * (b * max(.15f, cort)); } }
            else if (est == 3) c = c * 1.12f;
            // neon panel on a few facades
            if (((k >> 16) & 31) < 3 && p.y > bb.y * .35f && p.y < bb.y * .8f && std::fabs(u - an * .84f) < .035f) c += (((k >> 21) & 1) ? luzC : luzB) * (1.1f * (fract(p.y / .11f) > .16f ? 1 : .1f)); }
        if (parte == 2) { c = cMuro * .3f; if (p.y > bb.y - .02f) c = v3{3, .2f, .15f}; } }
    float nb = 1 - std::exp(-niebla * t * (.45f + .9f * std::exp(-max(0.f, p.y) * .8f))); return mix(c, cNiebla, nb); }
