#include "nube.h"
vector<Bola> cumulo(v3 base, float ancho, float alto, int semilla, float punta) {
    Dado d(semilla); vector<Bola> v; int n = 40 + (int)(alto / ancho * 60);
    for (int i = 0; i < n; i++) { float h = std::pow(d(), 1.25f), an = d() * 6.2832f, w = ancho * (1 - (1 - punta) * h) * (.75f + .35f * std::sin(h * 9 + semilla)), q = std::sqrt(d()) * w, r = ancho * d.entre(.16f, .36f) * (1 - .35f * h);
        v.push_back({base + v3{std::cos(an) * q, h * alto + r * .4f, std::sin(an) * q * .6f}, r}); }
    return v; }
void Nubes::hornear(const vector<Bola> &bolas, float base) {
    a = {1e9f, 1e9f, 1e9f}; b = {-1e9f, -1e9f, -1e9f}; for (auto &q : bolas) { float r = q.r * 1.5f; a = {min(a.x, q.c.x - r), min(a.y, q.c.y - r), min(a.z, q.c.z - r)}; b = {max(b.x, q.c.x + r), max(b.y, q.c.y + r), max(b.z, q.c.z + r)}; }
    a.y = max(a.y, base - .1f); v3 t = b - a; float u = std::cbrt(t.x * t.y * t.z / 5e6f); nx = (int)(t.x / u) + 2; ny = (int)(t.y / u) + 2; nz = (int)(t.z / u) + 2; g.assign((size_t)nx * ny * nz, -1.f);
#pragma omp parallel for schedule(dynamic, 2) num_threads(HILOS)
    for (int k = 0; k < nz; k++) for (auto &q : bolas) { float R = q.r * 1.6f; float z = a.z + t.z * k / (nz - 1); if (std::fabs(z - q.c.z) > R) continue;
        int i0 = max(0, (int)((q.c.x - R - a.x) / t.x * (nx - 1))), i1 = min(nx - 1, (int)((q.c.x + R - a.x) / t.x * (nx - 1)) + 1), j0 = max(0, (int)((q.c.y - R - a.y) / t.y * (ny - 1))), j1 = min(ny - 1, (int)((q.c.y + R - a.y) / t.y * (ny - 1)) + 1);
        for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) { v3 p = a + v3{t.x * i / (nx - 1), t.y * j / (ny - 1), z - a.z}; float &e = g[((size_t)k * ny + j) * nx + i], s = 1 - largo(p - q.c) / q.r; s = min(s, (p.y - base) / .25f); float m = max(e, s), dif = std::fabs(e - s); if (dif < .25f) m += (.25f - dif) * (.25f - dif); e = m; } }
}
float Nubes::forma(v3 p) const {
    float x = (p.x - a.x) / (b.x - a.x) * (nx - 1), y = (p.y - a.y) / (b.y - a.y) * (ny - 1), z = (p.z - a.z) / (b.z - a.z) * (nz - 1); if (x < 0 || y < 0 || z < 0 || x >= nx - 1 || y >= ny - 1 || z >= nz - 1) return -1;
    int i = (int)x, j = (int)y, k = (int)z; float u = x - i, v = y - j, w = z - k; const float *q = &g[((size_t)k * ny + j) * nx + i]; size_t A = nx, B = (size_t)nx * ny;
    return mix(mix(mix(q[0], q[1], u), mix(q[A], q[A + 1], u), v), mix(mix(q[B], q[B + 1], u), mix(q[A + B], q[A + B + 1], u), v), w); }
float Nubes::dens(v3 p, int oct) const {
    float f = forma(p); if (f < -.6f) return 0; float am = .62f * detalle, n = 0, s = frec; v3 q = p + v3{(float)semilla * 3.1f, 0, 0};
    for (int i = 0; i < oct; i++) { n += am * (std::fabs(ruido3(q.x * s, q.y * s, q.z * s, semilla + i)) * 2 - .62f); am *= .52f; s *= 2.17f; }   // billows: rounded cauliflower tops
    return lim((f + n) * 3.2f); }
v3 Nubes::luzEn(v3 p, v3 r, float d0) const {
    float od = 0, st = .05f; for (int i = 0; i < 7; i++) { v3 q = p + sol * st; od += dens(q, i < 3 ? 3 : 1) * st * .55f; st *= 1.65f; }
    od *= densidad; float c = dot(r, sol), hg = .55f + .9f * plata * std::pow(lim(c * .5f + .5f), 10.f), po = 1 - .75f * std::exp(-d0 * 3 - od * .8f), ab = lim((p.y - a.y) / (b.y - a.y));
    return colSol * ((std::exp(-od) * .75f + std::exp(-od * .22f) * .25f) * hg * po) + mix(colBajo, colCielo, ab) * (.45f + .55f * lim(1 - forma(p) * .8f)); }
bool Nubes::trazar(v3 o, v3 r, Dado &d, v3 &col, float &trans, float tMax) const {
    float t0 = 0, t1 = tMax; const float *O = &o.x, *R = &r.x, *A = &a.x, *B = &b.x; col = {}; trans = 1;
    for (int k = 0; k < 3; k++) { float inv = 1 / (std::fabs(R[k]) < 1e-6f ? 1e-6f : R[k]), u = (A[k] - O[k]) * inv, v = (B[k] - O[k]) * inv; if (u > v) std::swap(u, v); t0 = max(t0, u); t1 = min(t1, v); } if (t0 >= t1) return false;
    float t = t0 + d() * .05f;
    while (t < t1 && trans > .01f) { v3 p = o + r * t; float f = forma(p); if (f < -.6f) { t += .09f; continue; } float q = dens(p, 6), st = f < -.2f ? .035f : .022f; if (q > .003f) { float e = std::exp(-q * densidad * st); col += luzEn(p, r, q) * (trans * (1 - e)); trans *= e; } t += st * (.8f + .4f * d()); }
    return trans < .995f; }
