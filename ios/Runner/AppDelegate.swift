import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // 등록만 한다. 실제 설정 탭에서 자격 확인을 통과해야 SDK에 접근한다.
    let channel = FlutterMethodChannel(
      name: "excusecall/settings_ads",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "configuration":
        result([
          "region": Locale.current.regionCode ?? "",
          "timeZone": TimeZone.current.identifier,
          "unit": Bundle.main.object(forInfoDictionaryKey: "SettingsBannerIdentifier") as? String ?? ""
        ])
      case "prepare":
        guard FCPrepareSettingsAds() else {
          result(FlutterError(
            code: "ads_configuration_unavailable",
            message: "광고 오디오 및 위치 설정을 적용할 수 없습니다.",
            details: nil
          ))
          return
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
