#pragma once

#include <windows.h>

// All drawing and hit-testing live here; the window procedure only forwards.
namespace ui {

bool Create(HWND hwnd);
void Destroy();

void Paint(HWND hwnd);
void Resize();
bool RebuildTarget(HWND hwnd);
void Refresh(HWND hwnd, bool force);

void MouseMove(HWND hwnd, int x, int y);
void MouseLeave(HWND hwnd);
void LeftDown(HWND hwnd, int x, int y);
void Wheel(HWND hwnd, int delta);

}  // namespace ui
