#include "flutter_window.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <winrt/Windows.Data.Pdf.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Storage.Streams.h>

#include <algorithm>
#include <d3d11.h>
#include <windows.data.pdf.interop.h>
#include <windows.graphics.directx.direct3d11.interop.h>
#include <winrt/Windows.Graphics.DirectX.Direct3D11.h>
#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {
using flutter::EncodableMap;
using flutter::EncodableValue;
using PageResult = std::unique_ptr<flutter::MethodResult<EncodableValue>>;

// Use Windows' software renderer so previewing a PDF does not depend on
// hardware acceleration or the installed graphics driver.
void DrawPage(const winrt::Windows::Data::Pdf::PdfPage& page,
              const winrt::Windows::Storage::Streams::InMemoryRandomAccessStream& output) {
  using namespace winrt::Windows::Graphics::Imaging;
  using winrt::Windows::Graphics::DirectX::Direct3D11::IDirect3DSurface;
  using winrt::check_hresult;
  winrt::com_ptr<ID3D11Device> device;
  check_hresult(D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_WARP, nullptr,
      D3D11_CREATE_DEVICE_BGRA_SUPPORT, nullptr, 0, D3D11_SDK_VERSION,
      device.put(), nullptr, nullptr));
  winrt::com_ptr<IPdfRendererNative> renderer;
  check_hresult(PdfCreateRenderer(device.as<IDXGIDevice>().get(), renderer.put()));

  const auto size = page.Size();
  const float scale = 2048.f / std::max({size.Width, size.Height, 1.f});
  D3D11_TEXTURE2D_DESC desc{};
  desc.Width = std::max(1u, static_cast<UINT>(size.Width * scale));
  desc.Height = std::max(1u, static_cast<UINT>(size.Height * scale));
  desc.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
  desc.BindFlags = D3D11_BIND_RENDER_TARGET | D3D11_BIND_SHADER_RESOURCE;
  desc.MipLevels = desc.ArraySize = desc.SampleDesc.Count = 1;
  winrt::com_ptr<ID3D11Texture2D> texture;
  check_hresult(device->CreateTexture2D(&desc, nullptr, texture.put()));
  auto surface = texture.as<IDXGISurface>();
  auto params = PdfRenderParams({}, desc.Width, desc.Height);
  check_hresult(renderer->RenderPageToSurface(page.as<::IUnknown>().get(),
      surface.get(), {}, &params));

  winrt::com_ptr<::IInspectable> inspectable;
  check_hresult(CreateDirect3D11SurfaceFromDXGISurface(surface.get(), inspectable.put()));
  auto bitmap = SoftwareBitmap::CreateCopyFromSurfaceAsync(inspectable.as<IDirect3DSurface>()).get();
  auto encoder = BitmapEncoder::CreateAsync(BitmapEncoder::PngEncoderId(), output).get();
  encoder.SetSoftwareBitmap(bitmap);
  encoder.FlushAsync().get();
}

// Windows.Data.Pdf renders one page in memory, off the Flutter UI thread.
winrt::fire_and_forget RenderCvPage(std::vector<uint8_t> bytes, int index,
                                   PageResult result) {
  using namespace winrt::Windows::Data::Pdf;
  using namespace winrt::Windows::Storage::Streams;
  winrt::apartment_context ui;
  co_await winrt::resume_background();
  EncodableMap response;
  try {
    InMemoryRandomAccessStream input;
    DataWriter writer(input);
    writer.WriteBytes(bytes);
    writer.StoreAsync().get();
    writer.DetachStream();
    input.Seek(0);
    auto pdf = PdfDocument::LoadFromStreamAsync(input).get();
    auto page = pdf.GetPage(static_cast<uint32_t>(index));
    InMemoryRandomAccessStream output;
    DrawPage(page, output);
    page.Close();
    DataReader reader(output.GetInputStreamAt(0));
    std::vector<uint8_t> png(reader.LoadAsync(static_cast<uint32_t>(output.Size())).get());
    reader.ReadBytes(png);
    response.emplace(EncodableValue("count"), EncodableValue(static_cast<int>(pdf.PageCount())));
    response.emplace(EncodableValue("image"), EncodableValue(std::move(png)));
  } catch (const winrt::hresult_error&) {
    // Return a single, user-facing error through the channel below.
  }
  co_await ui;
  if (response.empty()) {
    result->Error("pdf", "Cannot render this page.");
  } else {
    result->Success(EncodableValue(std::move(response)));
  }
}

void HandleDocument(const flutter::MethodCall<EncodableValue>& call,
                    PageResult result) {
  if (call.method_name() != "renderCvPage") {
    result->NotImplemented();
    return;
  }
  auto args = std::get_if<EncodableMap>(call.arguments());
  if (args) {
    auto data = args->find(EncodableValue("bytes"));
    auto page = args->find(EncodableValue("index"));
    if (data != args->end() && page != args->end()) {
      auto bytes = std::get_if<std::vector<uint8_t>>(&data->second);
      auto index = std::get_if<int>(&page->second);
      if (bytes && index && *index >= 0) {
        RenderCvPage(*bytes, *index, std::move(result));
        return;
      }
    }
  }
  result->Error("pdf", "Missing PDF page.");
}
}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  flutter::MethodChannel<EncodableValue> documents(
      flutter_controller_->engine()->messenger(), "devondeck/documents",
      &flutter::StandardMethodCodec::GetInstance());
  documents.SetMethodCallHandler(HandleDocument);
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
