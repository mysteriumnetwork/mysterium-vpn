#ifndef RUNNER_SPLASH_WINDOW_H_
#define RUNNER_SPLASH_WINDOW_H_

#include <windows.h>

#include <vector>

// The launch logo on the brand colour, shown over |over|'s client area while it lives.
class SplashWindow {
 public:
  explicit SplashWindow(HWND over);
  ~SplashWindow();

  SplashWindow(const SplashWindow&) = delete;
  SplashWindow& operator=(const SplashWindow&) = delete;

 private:
  static LRESULT CALLBACK WndProc(HWND window, UINT message, WPARAM wparam,
                                  LPARAM lparam);
  void LoadLogo(UINT dpi);
  void Paint(HWND window, HDC dc) const;

  HWND window_ = nullptr;
  int logo_width_ = 0;
  int logo_height_ = 0;
  // Top-down BGRA rows, already blended onto the background.
  std::vector<BYTE> logo_;
};

#endif  // RUNNER_SPLASH_WINDOW_H_
