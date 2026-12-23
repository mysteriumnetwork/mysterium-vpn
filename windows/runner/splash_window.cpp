#include "splash_window.h"

#include <flutter_windows.h>
#include <wincodec.h>
#include <wrl/client.h>

#include <utility>

#include "resource.h"

using Microsoft::WRL::ComPtr;

namespace {

constexpr wchar_t kClassName[] = L"MYSTERIUM_SPLASH_WINDOW";
// The brand colour, in the BGR order of the logo's pixels.
constexpr BYTE kBackgroundBgr[3] = {0x49, 0x2A, 0x2D};
constexpr COLORREF kBackground =
    RGB(kBackgroundBgr[2], kBackgroundBgr[1], kBackgroundBgr[0]);

}  // namespace

SplashWindow::SplashWindow(HWND over) {
  RECT frame;
  GetClientRect(over, &frame);
  MapWindowPoints(over, nullptr, reinterpret_cast<POINT*>(&frame), 2);
  LoadLogo(FlutterDesktopGetDpiForHWND(over));

  HINSTANCE instance = GetModuleHandle(nullptr);
  WNDCLASS window_class{};
  window_class.lpfnWndProc = WndProc;
  window_class.hInstance = instance;
  window_class.hCursor = LoadCursor(nullptr, IDC_APPSTARTING);
  window_class.lpszClassName = kClassName;
  RegisterClass(&window_class);

  // Never activated: the app resolves its main window via GetActiveWindow().
  window_ = CreateWindowEx(WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE, kClassName, L"",
                           WS_POPUP, frame.left, frame.top,
                           frame.right - frame.left, frame.bottom - frame.top,
                           nullptr, nullptr, instance, this);
  if (window_) {
    ShowWindow(window_, SW_SHOWNOACTIVATE);
    UpdateWindow(window_);
  }
}

SplashWindow::~SplashWindow() {
  if (window_) {
    DestroyWindow(window_);
  }
  UnregisterClass(kClassName, GetModuleHandle(nullptr));
}

LRESULT CALLBACK SplashWindow::WndProc(HWND window, UINT message,
                                       WPARAM wparam, LPARAM lparam) {
  switch (message) {
    case WM_NCCREATE:
      SetWindowLongPtr(
          window, GWLP_USERDATA,
          reinterpret_cast<LONG_PTR>(
              reinterpret_cast<CREATESTRUCT*>(lparam)->lpCreateParams));
      break;
    case WM_ERASEBKGND:
      return 1;
    case WM_PAINT: {
      PAINTSTRUCT paint;
      HDC dc = BeginPaint(window, &paint);
      reinterpret_cast<const SplashWindow*>(
          GetWindowLongPtr(window, GWLP_USERDATA))
          ->Paint(window, dc);
      EndPaint(window, &paint);
      return 0;
    }
  }
  return DefWindowProc(window, message, wparam, lparam);
}

void SplashWindow::LoadLogo(UINT dpi) {
  HINSTANCE instance = GetModuleHandle(nullptr);
  HRSRC resource =
      FindResource(instance, MAKEINTRESOURCE(IDR_SPLASH_LOGO), RT_RCDATA);
  HGLOBAL data = resource ? LoadResource(instance, resource) : nullptr;
  ComPtr<IWICImagingFactory> factory;
  ComPtr<IWICStream> stream;
  ComPtr<IWICBitmapDecoder> decoder;
  ComPtr<IWICBitmapFrameDecode> frame;
  UINT width = 0;
  UINT height = 0;
  if (!data ||
      FAILED(CoCreateInstance(CLSID_WICImagingFactory, nullptr,
                              CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&factory))) ||
      FAILED(factory->CreateStream(&stream)) ||
      FAILED(stream->InitializeFromMemory(
          static_cast<BYTE*>(LockResource(data)),
          SizeofResource(instance, resource))) ||
      FAILED(factory->CreateDecoderFromStream(
          stream.Get(), nullptr, WICDecodeMetadataCacheOnDemand, &decoder)) ||
      FAILED(decoder->GetFrame(0, &frame)) ||
      FAILED(frame->GetSize(&width, &height))) {
    return;
  }
  // The image is 4x, as flutter_native_splash expects.
  const int logo_width = MulDiv(static_cast<int>(width), static_cast<int>(dpi),
                                USER_DEFAULT_SCREEN_DPI * 4);
  const int logo_height = MulDiv(static_cast<int>(height),
                                 static_cast<int>(dpi),
                                 USER_DEFAULT_SCREEN_DPI * 4);
  if (logo_width <= 0 || logo_height <= 0) {
    return;
  }
  std::vector<BYTE> pixels(static_cast<size_t>(logo_width) *
                           static_cast<size_t>(logo_height) * 4);
  ComPtr<IWICFormatConverter> converter;
  ComPtr<IWICBitmapScaler> scaler;
  if (FAILED(factory->CreateFormatConverter(&converter)) ||
      FAILED(converter->Initialize(frame.Get(), GUID_WICPixelFormat32bppPBGRA,
                                   WICBitmapDitherTypeNone, nullptr, 0.0,
                                   WICBitmapPaletteTypeCustom)) ||
      FAILED(factory->CreateBitmapScaler(&scaler)) ||
      FAILED(scaler->Initialize(converter.Get(), static_cast<UINT>(logo_width),
                                static_cast<UINT>(logo_height),
                                WICBitmapInterpolationModeFant)) ||
      FAILED(scaler->CopyPixels(nullptr, static_cast<UINT>(logo_width) * 4,
                                static_cast<UINT>(pixels.size()),
                                pixels.data()))) {
    return;
  }
  // Premultiplied: over the background, each channel gains bg * (1 - alpha).
  for (size_t i = 0; i < pixels.size(); i += 4) {
    const UINT inverse = 255u - pixels[i + 3];
    for (size_t c = 0; c < 3; ++c) {
      pixels[i + c] = static_cast<BYTE>(
          pixels[i + c] + (kBackgroundBgr[c] * inverse + 127u) / 255u);
    }
    pixels[i + 3] = 255;
  }
  logo_width_ = logo_width;
  logo_height_ = logo_height;
  logo_ = std::move(pixels);
}

void SplashWindow::Paint(HWND window, HDC dc) const {
  RECT client;
  GetClientRect(window, &client);
  HBRUSH brush = CreateSolidBrush(kBackground);
  FillRect(dc, &client, brush);
  DeleteObject(brush);
  if (logo_.empty()) {
    return;
  }
  BITMAPINFO info{};
  info.bmiHeader.biSize = sizeof(info.bmiHeader);
  info.bmiHeader.biWidth = logo_width_;
  info.bmiHeader.biHeight = -logo_height_;  // Top-down rows.
  info.bmiHeader.biPlanes = 1;
  info.bmiHeader.biBitCount = 32;
  info.bmiHeader.biCompression = BI_RGB;
  StretchDIBits(dc, (client.right - logo_width_) / 2,
                (client.bottom - logo_height_) / 2, logo_width_, logo_height_,
                0, 0, logo_width_, logo_height_, logo_.data(), &info,
                DIB_RGB_COLORS, SRCCOPY);
}
