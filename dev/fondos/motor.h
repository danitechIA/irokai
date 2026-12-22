// 色界 Irokai: small offline renderer for the original wallpapers (own code, no libraries; only used while developing).
// Everything is linear-light float RGB. Coordinates in pintar(): x in [-aspect, aspect], y in [-1, 1] (up).
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <map>
#include <string>
#include <vector>
#include <omp.h>
#include <unistd.h>
using std::max; using std::min; using std::string; using std::vector;

struct v2 { float x = 0, y = 0; };
struct v3 { float x = 0, y = 0, z = 0; };
static inline v2 operator+(v2 a, v2 b) { return {a.x + b.x, a.y + b.y}; }
static inline v2 operator-(v2 a, v2 b) { return {a.x - b.x, a.y - b.y}; }
static inline v2 operator*(v2 a, float s) { return {a.x * s, a.y * s}; }
static inline float dot(v2 a, v2 b) { return a.x * b.x + a.y * b.y; }
static inline float largo(v2 a) { return std::sqrt(dot(a, a)); }
static inline v3 operator+(v3 a, v3 b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static inline v3 operator-(v3 a, v3 b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static inline v3 operator-(v3 a) { return {-a.x, -a.y, -a.z}; }
static inline v3 operator*(v3 a, v3 b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; }
static inline v3 operator*(v3 a, float s) { return {a.x * s, a.y * s, a.z * s}; }
static inline v3 operator*(float s, v3 a) { return a * s; }
static inline v3 operator/(v3 a, float s) { return a * (1 / s); }
static inline v3 &operator+=(v3 &a, v3 b) { a = a + b; return a; }
static inline v3 &operator*=(v3 &a, v3 b) { a = a * b; return a; }
static inline v3 &operator*=(v3 &a, float b) { a = a * b; return a; }
static inline float dot(v3 a, v3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline v3 cruz(v3 a, v3 b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static inline float largo(v3 a) { return std::sqrt(dot(a, a)); }
static inline v3 norma(v3 a) { return a * (1 / max(1e-12f, largo(a))); }
static inline float lim(float v, float a = 0, float b = 1) { return v < a ? a : v > b ? b : v; }
static inline float mix(float a, float b, float t) { return a + (b - a) * t; }
static inline v3 mix(v3 a, v3 b, float t) { return a + (b - a) * t; }
static inline float paso(float a, float b, float v) { float t = lim((v - a) / (b - a)); return t * t * (3 - 2 * t); }   // smoothstep
static inline float fract(float v) { return v - std::floor(v); }
static inline float luz(v3 c) { return c.x * .2126f + c.y * .7152f + c.z * .0722f; }
static inline v3 reflejo(v3 d, v3 n) { return d - n * (2 * dot(d, n)); }

static inline float a_lineal(float s) { return s <= .04045f ? s / 12.92f : std::pow((s + .055f) / 1.055f, 2.4f); }
static inline float a_srgb(float l) { return l <= .0031308f ? 12.92f * max(0.f, l) : 1.055f * std::pow(l, 1 / 2.4f) - .055f; }
static inline v3 hex(unsigned c) { return {a_lineal(((c >> 16) & 255) / 255.f), a_lineal(((c >> 8) & 255) / 255.f), a_lineal((c & 255) / 255.f)}; }

// ───────── random numbers and noise ─────────
static inline uint32_t revolver(uint32_t h) { h ^= h >> 16; h *= 0x7feb352dU; h ^= h >> 15; h *= 0x846ca68bU; h ^= h >> 16; return h; }
static inline uint32_t clave(int x, int y, int z = 0) { return revolver((uint32_t)x * 0x8da6b343U ^ (uint32_t)y * 0xd8163841U ^ (uint32_t)z * 0xcb1ab31fU); }
static inline float azar(int x, int y, int z = 0) { return (clave(x, y, z) & 0xffffff) / 16777216.f; }
struct Dado { uint32_t s; Dado(uint32_t k = 1) : s(revolver(k * 2654435761U + 77)) {} float operator()() { s = s * 1664525U + 1013904223U; return (revolver(s) & 0xffffff) / 16777216.f; }
    float entre(float a, float b) { return a + (b - a) * (*this)(); } int ent(int n) { return min(n - 1, (int)((*this)() * n)); } };

static inline float ruido(float x, float y, int s = 0) {   // gradient noise, about [-1, 1]
    int xi = (int)std::floor(x), yi = (int)std::floor(y); float fx = x - xi, fy = y - yi;
    float u = fx * fx * fx * (fx * (fx * 6 - 15) + 10), v = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
    auto g = [&](int a, int b) { uint32_t h = clave(xi + a, yi + b, s); float gx = (h & 1023) / 511.5f - 1, gy = ((h >> 10) & 1023) / 511.5f - 1; return gx * (fx - a) + gy * (fy - b); };
    return mix(mix(g(0, 0), g(1, 0), u), mix(g(0, 1), g(1, 1), u), v) * 1.35f;
}
static inline float ruido3(float x, float y, float z, int s = 0) {
    int xi = (int)std::floor(x), yi = (int)std::floor(y), zi = (int)std::floor(z); float fx = x - xi, fy = y - yi, fz = z - zi;
    float u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy), w = fz * fz * (3 - 2 * fz);
    auto g = [&](int a, int b, int c) { uint32_t h = clave(xi + a, yi + b, zi + c + s * 131); float gx = (h & 1023) / 511.5f - 1, gy = ((h >> 10) & 1023) / 511.5f - 1, gz = ((h >> 20) & 1023) / 511.5f - 1;
        return gx * (fx - a) + gy * (fy - b) + gz * (fz - c); };
    return mix(mix(mix(g(0, 0, 0), g(1, 0, 0), u), mix(g(0, 1, 0), g(1, 1, 0), u), v), mix(mix(g(0, 0, 1), g(1, 0, 1), u), mix(g(0, 1, 1), g(1, 1, 1), u), v), w) * 1.2f;
}
static inline float fbm(float x, float y, int oct, int s = 0, float gan = .5f) { float a = .5f, r = 0; for (int i = 0; i < oct; i++) { r += a * ruido(x, y, s + i); float nx = x * 1.6f + y * 1.2f, ny = y * 1.6f - x * 1.2f; x = nx + 3.1f; y = ny - 1.7f; a *= gan; } return r; }
static inline float fbm3(v3 p, int oct, int s = 0, float gan = .5f) { float a = .5f, r = 0; for (int i = 0; i < oct; i++) { r += a * ruido3(p.x, p.y, p.z, s + i); p = v3{p.x * 2.03f + 1.3f, p.y * 2.01f - 2.1f, p.z * 2.02f + .7f}; a *= gan; } return r; }
static inline float cresta(float x, float y, int oct, int s = 0) {   // ridged noise
    float a = .5f, r = 0, prev = 1; for (int i = 0; i < oct; i++) { float n = 1 - std::fabs(ruido(x, y, s + i)); n *= n; r += a * n * prev; prev = n; float nx = x * 1.6f + y * 1.2f, ny = y * 1.6f - x * 1.2f; x = nx; y = ny; a *= .5f; } return r; }

// ───────── canvas ─────────
extern float ESC;      // 1 = 3840×2160; drafts use .25
extern int HILOS;
struct Lienzo {
    int w, h; vector<v3> p;
    Lienzo(int w_ = 0, int h_ = 0, v3 c = {}) : w(w_ ? w_ : (int)std::lround(3840 * ESC)), h(h_ ? h_ : (int)std::lround(2160 * ESC)), p((size_t)w * h, c) {}
    v3 &en(int x, int y) { return p[(size_t)y * w + x]; }
    const v3 &en(int x, int y) const { return p[(size_t)y * w + x]; }
    v3 lee(float x, float y) const {   // bilinear, in pixels
        x = lim(x - .5f, 0, w - 1.001f); y = lim(y - .5f, 0, h - 1.001f); int xi = (int)x, yi = (int)y; float fx = x - xi, fy = y - yi;
        int x1 = min(xi + 1, w - 1), y1 = min(yi + 1, h - 1); return mix(mix(en(xi, yi), en(x1, yi), fx), mix(en(xi, y1), en(x1, y1), fx), fy); }
    v3 leeN(float u, float v) const { return lee(u * w, v * h); }                                      // normalised 0..1, y down
    v3 leeP(float x, float y) const { return lee((x * h / w + 1) * .5f * w, (1 - y) * .5f * h); }      // same coordinates as pintar()
};
struct Mascara { int w, h; vector<float> p; Mascara(int w_ = 0, int h_ = 0) : w(w_), h(h_), p((size_t)w * h, 0.f) {}
    float &en(int x, int y) { return p[(size_t)y * w + x]; }
    float lee(float x, float y) const { x = lim(x, 0, w - 1.001f); y = lim(y, 0, h - 1.001f); int xi = (int)x, yi = (int)y; float fx = x - xi, fy = y - yi; int x1 = min(xi + 1, w - 1), y1 = min(yi + 1, h - 1);
        auto e = [&](int a, int b) { return p[(size_t)b * w + a]; }; return mix(mix(e(xi, yi), e(x1, yi), fx), mix(e(xi, y1), e(x1, y1), fx), fy); } };

template <class F> void pintar(Lienzo &L, int spp, F f) {   // f(x, y, dice) → colour
    int n = max(1, (int)std::ceil(std::sqrt((float)spp))); if (ESC > .7f && n > 3) n = max(3, (int)std::lround(n * .7f));
#pragma omp parallel for schedule(dynamic, 4) num_threads(HILOS)
    for (int j = 0; j < L.h; j++) for (int i = 0; i < L.w; i++) {
        Dado d(clave(i, j, 91)); v3 s;
        for (int k = 0; k < n * n; k++) { float px = i + (k % n + d()) / n, py = j + (k / n + d()) / n; s += f((px / L.w * 2 - 1) * L.w / L.h, 1 - py / L.h * 2, d); }
        L.en(i, j) = s * (1.f / (n * n));
    }
}
template <class F> void cada(Lienzo &L, F f) {   // f(x, y, colour&), one sample per pixel
#pragma omp parallel for schedule(dynamic, 8) num_threads(HILOS)
    for (int j = 0; j < L.h; j++) for (int i = 0; i < L.w; i++) f(((i + .5f) / L.w * 2 - 1) * L.w / L.h, 1 - (j + .5f) / L.h * 2, L.en(i, j));
}
void desenfocar(Lienzo &L, float r);             // gaussian, r in units of picture height
void brillo(Lienzo &L, float umbral, float fuerza, std::initializer_list<float> radios);
Lienzo ampliar(const Lienzo &a, int w, int h);   // bicubic
struct Capa { int w, h; vector<float> p; };      // premultiplied linear RGBA
Capa svg(const string &cuerpo, int w, int h, const string &defs = "", int vw = 3840, int vh = 2160);
Mascara letras(const string &texto, int w, int h, float tam, const string &fuente, int peso, float espacio = 0);
Mascara distancia(const Mascara &m);             // signed distance in pixels (negative inside)
void poner(Lienzo &L, const Capa &c, int x = 0, int y = 0, float op = 1);

struct Revelado { float exposicion = 1, contraste = 1, saturacion = 1, vineta = .12f, hombro = 1; };
void revelar(Lienzo &L, const Revelado &r);      // tone curve; leaves display-linear 0..1
void guardar(const Lienzo &L, const string &ruta);   // 16-bit PPM (sRGB)
using Escena = std::function<void(Lienzo &)>;
std::map<string, Escena> &escenas();
struct Alta { Alta(const char *n, Escena e) { escenas()[n] = e; } };
using Fotograma = std::function<void(Lienzo &, float)>;   // t in [0, 1); t = 1 must be identical to t = 0
std::map<string, std::function<Fotograma()>> &animadas();
struct AltaA { AltaA(const char *n, std::function<Fotograma()> f) { animadas()[n] = f; } };
