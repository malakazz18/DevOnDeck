import Flutter
import UIKit
import PhotosUI
import PDFKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate,
    UIDocumentPickerDelegate, PHPickerViewControllerDelegate {
  private var pending: FlutterResult?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(name: "devondeck/documents",
                                       binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [weak self] call, reply in
      guard let self = self, self.pending == nil,
            let root = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
              .flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController else {
        reply(FlutterError(code: "busy", message: "Unable to open the picker.", details: nil))
        return
      }
      switch call.method {
      case "renderCvPage":
        guard let args = call.arguments as? [String: Any],
              let data = args["bytes"] as? FlutterStandardTypedData,
              let index = args["index"] as? Int else {
          reply(FlutterError(code: "pdf", message: "Missing PDF page.", details: nil))
          return
        }
        let maxSide = 2048 / UIScreen.main.scale
        DispatchQueue.global(qos: .userInitiated).async {
          guard let document = PDFDocument(data: data.data), !document.isLocked,
                let page = document.page(at: index),
                let png = page.thumbnail(of: CGSize(width: maxSide, height: maxSide),
                                         for: .cropBox).pngData() else {
            DispatchQueue.main.async {
              reply(FlutterError(code: "pdf", message: "Cannot render this page.", details: nil))
            }
            return
          }
          let count = document.pageCount
          DispatchQueue.main.async {
            reply(["image": FlutterStandardTypedData(bytes: png), "count": count])
          }
        }
      case "pdf":
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf], asCopy: true)
        picker.delegate = self
        self.pending = reply
        root.present(picker, animated: true)
      case "photo":
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        self.pending = reply
        root.present(picker, animated: true)
      default: reply(FlutterMethodNotImplemented)
      }
    }
  }

  private func finish(_ value: Any?) {
    let reply = pending
    pending = nil
    reply?(value)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(nil)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let url = urls.first else { finish(nil); return }
    guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
          size <= 5 * 1024 * 1024, let bytes = try? Data(contentsOf: url) else {
      finish(FlutterError(code: "pdf", message: "Choose a readable PDF up to 5 MB.", details: nil))
      return
    }
    finish(["name": url.lastPathComponent, "bytes": FlutterStandardTypedData(bytes: bytes)])
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let item = results.first else { finish(nil); return }
    item.itemProvider.loadObject(ofClass: UIImage.self) { image, _ in
      let bytes = (image as? UIImage)?.jpegData(compressionQuality: 0.85)
      DispatchQueue.main.async {
        guard let bytes = bytes, bytes.count <= 10 * 1024 * 1024 else {
          self.finish(FlutterError(code: "photo", message: "Choose a smaller image.", details: nil))
          return
        }
        self.finish(["name": "photo.jpg", "bytes": FlutterStandardTypedData(bytes: bytes)])
      }
    }
  }
}
