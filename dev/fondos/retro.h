#pragma once
#include "motor.h"
v3 cielo_retro(float x, float y, float hz, float t); v3 sol_retro(float x, float y, float cx, float cy, float r, v3 c, float q); float sierra_retro(float x, float hz);
v3 suelo_retro(float x, float y, float hz, float av, float q, const std::function<v3(float, float)> &arriba);
