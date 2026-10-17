import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// Same directory as `IoDatasetFileSystem.appPrivate()`:
  /// Library/Application Support/izakat_dataset (path_provider on iOS uses
  /// NSApplicationSupportDirectory in the user domain).
  private static let datasetDirectoryName = "izakat_dataset"
  private static let coverTag = 0x495A_4B31
  /// Same name as `PlatformBackupExclusion` in dataset_bootstrap.dart.
  private static let backupChannelName = "com.izakat.mobile/backup_exclusion"
  private var backupChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Before the Flutter engine runs Dart, so the directory is excluded
    // before any dataset file is created in it.
    AppDelegate.excludeDatasetDirectoryFromBackup()
    observeSceneActivation()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Lets Dart refuse to create a key or database unless the dataset
    // directory reads back as excluded from backup. Returns only a Bool.
    let channel = FlutterMethodChannel(
      name: AppDelegate.backupChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "datasetDirectoryExcluded" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(AppDelegate.excludeDatasetDirectoryFromBackup())
    }
    backupChannel = channel
  }

  /// Excludes the dataset directory (DB, journal/WAL/SHM, temp files and the
  /// marker) from iCloud and computer backups with
  /// `URLResourceValues.isExcludedFromBackup` (NSURLIsExcludedFromBackupKey).
  /// The attribute is set on the directory, which dataset deletion keeps.
  /// Apple notes file operations can reset resource values, so it is
  /// re-applied at launch, on every activation and on entering background.
  /// Apple also states the value is guidance, not a guarantee.
  /// Returns whether the attribute reads back as set. No path or error text
  /// is logged; Dart treats `false` as an I/O failure before creation.
  @discardableResult
  private static func excludeDatasetDirectoryFromBackup() -> Bool {
    let fileManager = FileManager.default
    guard
      let support = try? fileManager.url(
        for: .applicationSupportDirectory, in: .userDomainMask,
        appropriateFor: nil, create: true)
    else { return false }
    var directory = support.appendingPathComponent(
      AppDelegate.datasetDirectoryName, isDirectory: true)
    do {
      try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try directory.setResourceValues(values)
      // Read back from a fresh URL so a cached value is not trusted.
      let fresh = URL(fileURLWithPath: directory.path, isDirectory: true)
      let readBack = try fresh.resourceValues(forKeys: [.isExcludedFromBackupKey])
      return readBack.isExcludedFromBackup == true
    } catch {
      return false
    }
  }

  /// Covers the window as soon as a scene stops being active, so the
  /// app-switcher snapshot taken after backgrounding shows no content.
  /// Uses notifications instead of overriding FlutterSceneDelegate methods,
  /// which would bypass Flutter's own lifecycle forwarding.
  private func observeSceneActivation() {
    let center = NotificationCenter.default
    center.addObserver(
      forName: UIScene.willDeactivateNotification, object: nil, queue: .main
    ) { notification in
      AppDelegate.setCover(true, scene: notification.object)
    }
    center.addObserver(
      forName: UIScene.didEnterBackgroundNotification, object: nil, queue: .main
    ) { notification in
      AppDelegate.setCover(true, scene: notification.object)
      AppDelegate.excludeDatasetDirectoryFromBackup()
    }
    center.addObserver(
      forName: UIScene.didActivateNotification, object: nil, queue: .main
    ) { notification in
      AppDelegate.setCover(false, scene: notification.object)
      AppDelegate.excludeDatasetDirectoryFromBackup()
    }
  }

  private static func setCover(_ covered: Bool, scene: Any?) {
    guard let windowScene = scene as? UIWindowScene else { return }
    for window in windowScene.windows {
      let existing = window.viewWithTag(coverTag)
      if covered {
        guard existing == nil else { continue }
        let cover = UIView(frame: window.bounds)
        cover.tag = coverTag
        cover.backgroundColor = .systemBackground
        cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        cover.isAccessibilityElement = false
        window.addSubview(cover)
      } else {
        existing?.removeFromSuperview()
      }
    }
  }
}
