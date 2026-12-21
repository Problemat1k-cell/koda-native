import os
import plistlib
import re

plist_path = "ios/Runner/Info.plist"
if os.path.exists(plist_path):
    with open(plist_path, "rb") as f:
        pl = plistlib.load(f)
    pl["CFBundleDisplayName"] = "KODA Native"
    pl["CFBundleName"] = "KODA Native"
    pl["UIBackgroundModes"] = ["audio"]
    pl["UIUserInterfaceStyle"] = "Dark"
    pl["UIStatusBarStyle"] = "UIStatusBarStyleLightContent"
    pl["UISupportedInterfaceOrientations"] = ["UIInterfaceOrientationPortrait"]
    pl["NSAppTransportSecurity"] = {"NSAllowsArbitraryLoads": True}
    with open(plist_path, "wb") as f:
        plistlib.dump(pl, f)
    print("Patched ios/Runner/Info.plist")

podfile_path = "ios/Podfile"
if os.path.exists(podfile_path):
    txt = open(podfile_path, "r", encoding="utf-8").read()
    txt = re.sub(r"^#\s*platform :ios,.*$", "platform :ios, '14.0'", txt, flags=re.M)
    if "platform :ios," not in txt:
        txt = "platform :ios, '14.0'\n" + txt
    open(podfile_path, "w", encoding="utf-8").write(txt)
    print("Patched ios/Podfile -> iOS 14.0")

pbx_path = "ios/Runner.xcodeproj/project.pbxproj"
if os.path.exists(pbx_path):
    pbx = open(pbx_path, "r", encoding="utf-8").read()
    pbx = re.sub(r"IPHONEOS_DEPLOYMENT_TARGET = 1[123]\.\d;", "IPHONEOS_DEPLOYMENT_TARGET = 14.0;", pbx)
    pbx = pbx.replace("com.koda.kodaNative", "com.koda.player")
    open(pbx_path, "w", encoding="utf-8").write(pbx)
    print("Patched ios/Runner.xcodeproj/project.pbxproj -> bundle com.koda.player, iOS 14.0")

appdel_path = "ios/Runner/AppDelegate.swift"
if os.path.exists(appdel_path):
    src = open(appdel_path, "r", encoding="utf-8").read()
    if "KodaFxPlugin" not in src:
        if "import AVFoundation" not in src:
            src = "import AVFoundation\nimport ObjectiveC.runtime\n" + src

        if "GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)" in src:
            src = src.replace(
                "GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)",
                "GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)\n    KodaFxPlugin.register(with: engineBridge.pluginRegistry)",
                1,
            )
        elif "GeneratedPluginRegistrant.register(with: self)" in src:
            src = src.replace(
                "GeneratedPluginRegistrant.register(with: self)",
                "GeneratedPluginRegistrant.register(with: self)\n    KodaFxPlugin.register(with: self)",
                1,
            )

        fx_swift = """

// MARK: - KODA Native Analog Varispeed Audio FX (True Pitch + Tempo Slowed / Sped Up for AVQueuePlayer)
private final class KodaFxPlugin {
  static var useVarispeed: Bool = false
  static var targetRate: Float = 1.0
  private static var swizzled: Bool = false
  private static var channel: FlutterMethodChannel?
  static let activePlayers = NSHashTable<AVPlayer>.weakObjects()
  static let activeItems = NSHashTable<AVPlayerItem>.weakObjects()

  static func register(with registry: FlutterPluginRegistry) {
    installSwizzlesIfNeeded()
    guard let registrar = registry.registrar(forPlugin: "KodaFxPlugin") else { return }
    let ch = FlutterMethodChannel(name: "com.koda.player/fx", binaryMessenger: registrar.messenger())
    ch.setMethodCallHandler { call, result in
      if call.method == "setVarispeed" {
        let args = call.arguments as? [String: Any]
        let enabled = (args?["enabled"] as? Bool) ?? false
        let rateVal = (args?["rate"] as? Double) ?? 1.0
        KodaFxPlugin.useVarispeed = enabled
        KodaFxPlugin.targetRate = Float(rateVal)
        let algo: AVAudioTimePitchAlgorithm = enabled ? .varispeed : .timeDomain
        DispatchQueue.main.async {
          for item in KodaFxPlugin.activeItems.allObjects {
            item.koda_forceAlgorithm(algo)
          }
          for player in KodaFxPlugin.activePlayers.allObjects {
            if let curItem = player.currentItem {
              curItem.koda_forceAlgorithm(algo)
            }
            if let qp = player as? AVQueuePlayer {
              for it in qp.items() {
                it.koda_forceAlgorithm(algo)
              }
            }
            if player.rate > 0 {
              let now = player.currentTime()
              let r = KodaFxPlugin.targetRate
              if now.isValid && !now.isIndefinite {
                player.seek(to: now, toleranceBefore: .zero, toleranceAfter: .zero) { _ in
                  DispatchQueue.main.async {
                    if player.rate > 0 {
                      player.rate = r
                    }
                  }
                }
              } else {
                player.rate = r
              }
            }
          }
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch
  }

  private static func installSwizzlesIfNeeded() {
    guard !swizzled else { return }
    swizzled = true

    if let m1 = class_getInstanceMethod(AVPlayer.self, #selector(AVPlayer.replaceCurrentItem(with:))),
       let m2 = class_getInstanceMethod(AVPlayer.self, #selector(AVPlayer.koda_replaceCurrentItem(with:))) {
      method_exchangeImplementations(m1, m2)
    }
    if let m3 = class_getInstanceMethod(AVQueuePlayer.self, #selector(AVQueuePlayer.insert(_:after:))),
       let m4 = class_getInstanceMethod(AVQueuePlayer.self, #selector(AVQueuePlayer.koda_insert(_:after:))) {
      method_exchangeImplementations(m3, m4)
    }
    if let m5 = class_getInstanceMethod(AVPlayerItem.self, #selector(setter: AVPlayerItem.audioTimePitchAlgorithm)),
       let m6 = class_getInstanceMethod(AVPlayerItem.self, #selector(AVPlayerItem.koda_setAudioTimePitchAlgorithm(_:))) {
      method_exchangeImplementations(m5, m6)
    }
  }
}

private extension AVPlayerItem {
  @objc func koda_setAudioTimePitchAlgorithm(_ algo: AVAudioTimePitchAlgorithm) {
    KodaFxPlugin.activeItems.add(self)
    let effective: AVAudioTimePitchAlgorithm = KodaFxPlugin.useVarispeed ? .varispeed : algo
    koda_setAudioTimePitchAlgorithm(effective)
  }

  func koda_forceAlgorithm(_ algo: AVAudioTimePitchAlgorithm) {
    KodaFxPlugin.activeItems.add(self)
    koda_setAudioTimePitchAlgorithm(algo)
  }
}

private extension AVPlayer {
  @objc func koda_replaceCurrentItem(with item: AVPlayerItem?) {
    if let it = item {
      it.koda_forceAlgorithm(KodaFxPlugin.useVarispeed ? .varispeed : .timeDomain)
    }
    KodaFxPlugin.activePlayers.add(self)
    koda_replaceCurrentItem(with: item)
  }
}

private extension AVQueuePlayer {
  @objc func koda_insert(_ item: AVPlayerItem, after afterItem: AVPlayerItem?) {
    item.koda_forceAlgorithm(KodaFxPlugin.useVarispeed ? .varispeed : .timeDomain)
    KodaFxPlugin.activePlayers.add(self)
    koda_insert(item, after: afterItem)
  }
}
"""
        src = src.rstrip() + "\n" + fx_swift
        open(appdel_path, "w", encoding="utf-8").write(src)
        print("Patched ios/Runner/AppDelegate.swift with KodaFxPlugin v2")

# Set iOS LaunchScreen.storyboard background to pure OLED black (#000000) for zero white flash!
launch_sb = "ios/Runner/Base.lproj/LaunchScreen.storyboard"
if os.path.exists(launch_sb):
    sb = open(launch_sb, "r", encoding="utf-8").read()
    sb = re.sub(
        r'<color key="backgroundColor"[^>]*/>',
        '<color key="backgroundColor" red="0.0" green="0.0" blue="0.0" alpha="1" colorSpace="custom" customColorSpace="sRGB"/>',
        sb,
    )
    open(launch_sb, "w", encoding="utf-8").write(sb)
    print("Patched LaunchScreen.storyboard -> pure OLED black")
