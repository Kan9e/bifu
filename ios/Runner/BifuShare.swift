import Flutter
import UIKit

/// `bifu/share`：拉起 iOS 系统分享面板（`UIActivityViewController`），兼容 iPad 弹窗锚点。
/// 支持纯文字、单张图片、多张图片以及「文字 + 图片」组合分享（例如分享到 Obsidian）。
final class BifuShare: NSObject {
  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "bifu/share",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { call, result in
      self.handle(call, result: result)
    }
  }

  private func handle(
    _ call: FlutterMethodCall,
    result: @escaping FlutterResult
  ) {
    let args = call.arguments as? [String: Any] ?? [:]
    let subject = (args["subject"] as? String)?.trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    switch call.method {
    case "shareText":
      let text = (args["text"] as? String)?.trimmingCharacters(
        in: .whitespacesAndNewlines
      ) ?? ""
      guard !text.isEmpty else {
        result(false)
        return
      }
      present(items: [text], subject: subject, result: result)
    case "shareImage":
      guard let typed = args["bytes"] as? FlutterStandardTypedData,
        !typed.data.isEmpty
      else {
        result(false)
        return
      }
      let name = args["name"] as? String ?? "bifu_share.jpg"
      shareImagesData([(typed.data, name)], subject: subject, result: result)
    case "shareImages":
      let raw = args["images"] as? [[String: Any]] ?? []
      let images: [(Data, String)] = raw.enumerated().compactMap { index, item in
        guard let typed = item["bytes"] as? FlutterStandardTypedData,
          !typed.data.isEmpty
        else { return nil }
        let name = item["name"] as? String ?? "bifu_share_\(index).jpg"
        return (typed.data, name)
      }
      shareImagesData(images, subject: subject, result: result)
    case "shareContent":
      let text = (args["text"] as? String) ?? ""
      let raw = args["images"] as? [[String: Any]] ?? []
      var items: [Any] = []
      if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        items.append(text)
      }
      for (index, item) in raw.enumerated() {
        guard let typed = item["bytes"] as? FlutterStandardTypedData,
          !typed.data.isEmpty,
          let url = writeTempImage(
            typed.data,
            name: item["name"] as? String ?? "bifu_share_\(index).jpg"
          )
        else { continue }
        items.append(url)
      }
      guard !items.isEmpty else {
        result(false)
        return
      }
      present(items: items, subject: subject, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func shareImagesData(
    _ images: [(Data, String)],
    subject: String?,
    result: @escaping FlutterResult
  ) {
    var items: [Any] = []
    for (data, name) in images {
      if let url = writeTempImage(data, name: name) {
        items.append(url)
      }
    }
    guard !items.isEmpty else {
      result(false)
      return
    }
    present(items: items, subject: subject, result: result)
  }

  /// 把图片写到临时目录再以文件 URL 分享：接收方（如 Obsidian）会把它当附件导入，
  /// 不依赖图片能否被 `UIImage` 解码，也保留原扩展名与格式。
  private func writeTempImage(_ data: Data, name: String) -> URL? {
    let safe = name.replacingOccurrences(
      of: "[^a-zA-Z0-9._-]",
      with: "_",
      options: .regularExpression
    )
    let dir = FileManager.default.temporaryDirectory
      .appendingPathComponent("bifu_share", isDirectory: true)
    do {
      try FileManager.default.createDirectory(
        at: dir,
        withIntermediateDirectories: true
      )
      let url = dir.appendingPathComponent(
        "\(UUID().uuidString.prefix(8))_\(safe.isEmpty ? "bifu_share.jpg" : safe)"
      )
      try data.write(to: url, options: .atomic)
      return url
    } catch {
      return nil
    }
  }

  private func present(
    items: [Any],
    subject: String?,
    result: @escaping FlutterResult
  ) {
    DispatchQueue.main.async {
      guard let host = Self.topViewController() else {
        result(false)
        return
      }
      let controller = UIActivityViewController(
        activityItems: items,
        applicationActivities: nil
      )
      if let subject = subject, !subject.isEmpty {
        controller.setValue(subject, forKey: "subject")
      }
      // iPad 必须显式配置 popover 锚点，否则 present 会直接抛异常闪退。
      if let popover = controller.popoverPresentationController {
        popover.sourceView = host.view
        popover.sourceRect = CGRect(
          x: host.view.bounds.midX,
          y: host.view.bounds.midY,
          width: 1,
          height: 1
        )
        popover.permittedArrowDirections = []
      }
      host.present(controller, animated: true) {
        result(true)
      }
    }
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap {
      $0 as? UIWindowScene
    }
    let activeScene = scenes.first { $0.activationState == .foregroundActive }
      ?? scenes.first
    let window = activeScene?.windows.first { $0.isKeyWindow }
      ?? activeScene?.windows.first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
