// Irokai wallpapers: renderer core and command line.  motor <scene> <output.ppm> [scale] [threads]   (no arguments: list)
#include "motor.h"
float ESC = .25f; int HILOS = 4;
std::map<string, Escena> &escenas() { static std::map<string, Escena> m; return m; }

static void caja(Lienzo &L, int r, bool horizontal) {
    if (r < 1) return;
    int n = horizontal ? L.w : L.h, m = horizontal ? L.h : L.w; float inv = 1.f / (2 * r + 1);
#pragma omp parallel for schedule(static) num_threads(HILOS)
    for (int k = 0; k < m; k++) {
        vector<v3> fila(n); for (int i = 0; i < n; i++) fila[i] = horizontal ? L.en(i, k) : L.en(k, i);
        v3 s; for (int i = -r; i <= r; i++) s += fila[min(max(i, 0), n - 1)];
        for (int i = 0; i < n; i++) { (horizontal ? L.en(i, k) : L.en(k, i)) = s * inv; s += fila[min(i + r + 1, n - 1)] - fila[max(i - r, 0)]; }
    }
}
void desenfocar(Lienzo &L, float r) { int c = (int)std::lround(r * L.h * .98f); for (int i = 0; i < 3; i++) { caja(L, c, true); caja(L, c, false); } }
Lienzo ampliar(const Lienzo &a, int w, int h) {
    Lienzo b(w, h);
    auto peso = [](float t, float *k) { float t2 = t * t, t3 = t2 * t; k[0] = (1 - 3 * t + 3 * t2 - t3) / 6; k[1] = (4 - 6 * t2 + 3 * t3) / 6; k[2] = (1 + 3 * t + 3 * t2 - 3 * t3) / 6; k[3] = t3 / 6; };
#pragma omp parallel for schedule(static) num_threads(HILOS)
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
        float x = (i + .5f) * a.w / w - .5f, y = (j + .5f) * a.h / h - .5f; int xi = (int)std::floor(x), yi = (int)std::floor(y); float kx[4], ky[4]; peso(x - xi, kx); peso(y - yi, ky); v3 s;
        for (int q = 0; q < 4; q++) for (int p = 0; p < 4; p++) s += a.en(min(max(xi + p - 1, 0), a.w - 1), min(max(yi + q - 1, 0), a.h - 1)) * (kx[p] * ky[q]);
        b.en(i, j) = s;
    }
    return b;
}
void brillo(Lienzo &L, float umbral, float fuerza, std::initializer_list<float> radios) {
    int w = max(8, L.w / 4), h = max(8, L.h / 4); Lienzo b(w, h);
#pragma omp parallel for num_threads(HILOS)
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
        v3 s; for (int q = 0; q < 4; q++) for (int p = 0; p < 4; p++) s += L.en(min(i * 4 + p, L.w - 1), min(j * 4 + q, L.h - 1));
        s = s * (1 / 16.f); float l = max(s.x, max(s.y, s.z)); b.en(i, j) = s * (max(0.f, l - umbral) / max(l, 1e-4f)); }
    Lienzo suma(w, h); for (float r : radios) { Lienzo c = b; desenfocar(c, r); for (size_t i = 0; i < c.p.size(); i++) suma.p[i] += c.p[i] * (fuerza / radios.size()); }
    Lienzo g = ampliar(suma, L.w, L.h); for (size_t i = 0; i < g.p.size(); i++) L.p[i] += g.p[i];
}

static vector<unsigned char> leer_orden(const string &o) { vector<unsigned char> r; FILE *f = popen(o.c_str(), "r"); if (!f) return r; unsigned char b[65536]; size_t n; while ((n = fread(b, 1, sizeof b, f)) > 0) r.insert(r.end(), b, b + n); pclose(f); return r; }
Capa svg(const string &cuerpo, int w, int h, const string &defs, int vw, int vh) {
    FILE *f = tmpfile();   // (deleted by the system when closed)
    fprintf(f, "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\"><defs>%s</defs>%s</svg>", w, h, vw, vh, defs.c_str(), cuerpo.c_str()); fflush(f);
    string ruta = "/proc/" + std::to_string(getpid()) + "/fd/" + std::to_string(fileno(f));
    auto b = leer_orden("rsvg-convert --unlimited -w " + std::to_string(w) + " -h " + std::to_string(h) + " < " + ruta + " | magick png:- -depth 8 rgba:-"); fclose(f);
    Capa c{w, h, vector<float>((size_t)w * h * 4, 0.f)}; if (b.size() < (size_t)w * h * 4) { fprintf(stderr, "svg: layer failed\n"); return c; }
    float t[256]; for (int i = 0; i < 256; i++) t[i] = a_lineal(i / 255.f);
    for (size_t i = 0; i < (size_t)w * h; i++) { float a = b[i * 4 + 3] / 255.f; for (int k = 0; k < 3; k++) c.p[i * 4 + k] = t[b[i * 4 + k]] * a; c.p[i * 4 + 3] = a; }
    return c;
}
void poner(Lienzo &L, const Capa &c, int x, int y, float op) {
#pragma omp parallel for num_threads(HILOS)
    for (int j = max(0, -y); j < c.h; j++) { if (j + y >= L.h) continue; for (int i = max(0, -x); i < c.w; i++) { if (i + x >= L.w) break; const float *q = &c.p[((size_t)j * c.w + i) * 4]; v3 &d = L.en(i + x, j + y); d = d * (1 - q[3] * op) + v3{q[0], q[1], q[2]} * op; } }
}
Mascara letras(const string &texto, int w, int h, float tam, const string &fuente, int peso, float espacio) {
    Capa c = svg("<text x=\"" + std::to_string(w / 2.f + espacio / 2) + "\" y=\"" + std::to_string(h / 2.f + tam * .36f) + "\" font-family=\"" + fuente + "\" font-weight=\"" + std::to_string(peso) + "\" font-size=\"" + std::to_string(tam) +
                 "\" letter-spacing=\"" + std::to_string(espacio) + "\" text-anchor=\"middle\" fill=\"#fff\">" + texto + "</text>", w, h, "", w, h);
    Mascara m(w, h); for (size_t i = 0; i < m.p.size(); i++) m.p[i] = c.p[i * 4 + 3]; return m;
}
static void edt(vector<float> &f, int w, int h) {   // squared euclidean distance transform (lower envelope of parabolas)
    auto una = [](const vector<float> &a, vector<float> &d, int n) { vector<int> v(n); vector<double> z(n + 1); int k = 0; v[0] = 0; z[0] = -1e20; z[1] = 1e20;
        for (int q = 1; q < n; q++) { double s; for (;;) { int r = v[k]; s = ((a[q] + (double)q * q) - (a[r] + (double)r * r)) / (2. * q - 2. * r); if (s <= z[k] && k > 0) k--; else break; } if (s > z[k]) k++; v[k] = q; z[k] = s; z[k + 1] = 1e20; }
        k = 0; for (int q = 0; q < n; q++) { while (z[k + 1] < q) k++; d[q] = (float)(q - v[k]) * (q - v[k]) + a[v[k]]; } };
#pragma omp parallel num_threads(HILOS)
    { vector<float> a(max(w, h)), d(max(w, h));
#pragma omp for
      for (int x = 0; x < w; x++) { for (int y = 0; y < h; y++) a[y] = f[(size_t)y * w + x]; una(a, d, h); for (int y = 0; y < h; y++) f[(size_t)y * w + x] = d[y]; }
#pragma omp for
      for (int y = 0; y < h; y++) { for (int x = 0; x < w; x++) a[x] = f[(size_t)y * w + x]; una(a, d, w); for (int x = 0; x < w; x++) f[(size_t)y * w + x] = d[x]; } }
}
Mascara distancia(const Mascara &m) {
    vector<float> a(m.p.size()), b(m.p.size());
    for (size_t i = 0; i < a.size(); i++) { float v = m.p[i]; a[i] = v >= 1 ? 0 : v <= 0 ? 1e9f : std::pow(max(0.f, .5f - v), 2.f); b[i] = v <= 0 ? 0 : v >= 1 ? 1e9f : std::pow(max(0.f, v - .5f), 2.f); }
    edt(a, m.w, m.h); edt(b, m.w, m.h); Mascara r(m.w, m.h); for (size_t i = 0; i < a.size(); i++) r.p[i] = std::sqrt(a[i]) - std::sqrt(b[i]); return r;
}

void revelar(Lienzo &L, const Revelado &r) {
    auto curva = [](float x) { x = max(0.f, x); return lim((x * (2.51f * x + .03f)) / (x * (2.43f * x + .59f) + .14f)); };   // filmic
    cada(L, [&](float x, float y, v3 &c) {
        float a = (float)L.w / L.h, d = (x * x / (a * a) + y * y) * .5f; c = c * (r.exposicion * (1 - r.vineta * d * 1.4f));
        v3 f = v3{curva(c.x), curva(c.y), curva(c.z)}, s = {lim(c.x), lim(c.y), lim(c.z)}; c = mix(s, f, r.hombro);
        float l = luz(c); c = mix(v3{l, l, l}, c, r.saturacion); c = {max(0.f, c.x), max(0.f, c.y), max(0.f, c.z)};
        if (r.contraste != 1) { auto k = [&](float v) { float g = a_srgb(v); g = lim(.5f + (g - .5f) * r.contraste); return a_lineal(g); }; c = {k(c.x), k(c.y), k(c.z)}; }
    });
}
void guardar(const Lienzo &L, const string &ruta) {
    FILE *f = fopen(ruta.c_str(), "wb"); if (!f) { perror(ruta.c_str()); exit(1); } fprintf(f, "P6\n%d %d\n65535\n", L.w, L.h); vector<unsigned char> b((size_t)L.w * 6);
    for (int j = 0; j < L.h; j++) { for (int i = 0; i < L.w; i++) { v3 c = L.en(i, j); float q[3] = {c.x, c.y, c.z}; for (int k = 0; k < 3; k++) { int v = (int)(lim(a_srgb(q[k])) * 65535 + .5f); b[i * 6 + k * 2] = v >> 8; b[i * 6 + k * 2 + 1] = v & 255; } } fwrite(b.data(), 1, b.size(), f); }
    fclose(f);
}
std::map<string, std::function<Fotograma()>> &animadas() { static std::map<string, std::function<Fotograma()>> m; return m; }
static int animar(int n, char **a) {   // motor --anima name frames scale threads [first last] → raw rgb48le on stdout
    ESC = atof(a[4]); HILOS = atoi(a[5]); int N = atoi(a[3]), i0 = n > 6 ? atoi(a[6]) : 0, i1 = n > 7 ? atoi(a[7]) : N; auto f = animadas().at(a[2])(); vector<uint16_t> b;
    for (int k = i0; k < i1; k++) { Lienzo L; f(L, (float)k / N); b.resize(L.p.size() * 3); for (size_t i = 0; i < L.p.size(); i++) { b[i * 3] = (uint16_t)(lim(a_srgb(L.p[i].x)) * 65535); b[i * 3 + 1] = (uint16_t)(lim(a_srgb(L.p[i].y)) * 65535); b[i * 3 + 2] = (uint16_t)(lim(a_srgb(L.p[i].z)) * 65535); } if (fwrite(b.data(), 2, b.size(), stdout) != b.size()) return 1; }
    return 0; }
int main(int n, char **a) {
    if (n > 5 && !strcmp(a[1], "--anima")) return animar(n, a);
    if (n < 3) { for (auto &e : escenas()) puts(e.first.c_str()); return 0; }
    if (n > 3) ESC = atof(a[3]);
    if (n > 4) HILOS = atoi(a[4]);
    auto e = escenas().find(a[1]); if (e == escenas().end()) { fprintf(stderr, "no such scene: %s\n", a[1]); return 1; }
    Lienzo L; e->second(L); guardar(L, a[2]); return 0;
}
