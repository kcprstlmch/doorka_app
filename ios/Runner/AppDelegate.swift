import Flutter
import UIKit
import MessageUI

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, MFMessageComposeViewControllerDelegate {
  private var messageResult: FlutterResult?
  private var messagingChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    DispatchQueue.main.async { [weak self] in
      self?.installMessagingChannelIfNeeded()
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  private func installMessagingChannelIfNeeded() {
    guard messagingChannel == nil else { return }
    guard let controller = topViewController() as? FlutterViewController else {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
        self?.installMessagingChannelIfNeeded()
      }
      return
    }
    let channel = FlutterMethodChannel(
      name: "doorka/messaging",
      binaryMessenger: controller.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "sendBusinessCard" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.sendBusinessCard(call: call, result: result)
    }
    messagingChannel = channel
  }

  private func sendBusinessCard(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard MFMessageComposeViewController.canSendAttachments() else {
      result(FlutterError(code: "unavailable", message: "MMS is not available.", details: nil))
      return
    }
    guard
      let arguments = call.arguments as? [String: Any],
      let path = arguments["path"] as? String
    else {
      result(FlutterError(code: "invalid_arguments", message: "Missing business card path.", details: nil))
      return
    }

    let phone = (arguments["phone"] as? String) ?? ""
    let fileUrl = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: fileUrl.path) else {
      result(FlutterError(code: "missing_file", message: "Business card file does not exist.", details: nil))
      return
    }

    let composer = MFMessageComposeViewController()
    composer.messageComposeDelegate = self
    if !phone.isEmpty {
      composer.recipients = [phone]
    }
    guard composer.addAttachmentURL(fileUrl, withAlternateFilename: "wizytowka.png") else {
      result(FlutterError(code: "attachment_failed", message: "Could not attach business card.", details: nil))
      return
    }
    guard let presenter = topViewController() else {
      result(FlutterError(code: "missing_presenter", message: "Could not open message composer.", details: nil))
      return
    }
    messageResult = result
    presenter.present(composer, animated: true)
  }

  private func topViewController() -> UIViewController? {
    let activeWindow = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var topController = activeWindow?.rootViewController ?? window?.rootViewController
    while let presented = topController?.presentedViewController {
      topController = presented
    }
    return topController
  }

  func messageComposeViewController(
    _ controller: MFMessageComposeViewController,
    didFinishWith result: MessageComposeResult
  ) {
    controller.dismiss(animated: true) { [weak self] in
      self?.messageResult?(true)
      self?.messageResult = nil
    }
  }
}
