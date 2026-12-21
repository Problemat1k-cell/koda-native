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

# Patch AppDelegate.swift with KodaFxPlugin (true AVPlayer .varispeed analog Slowed & Sped Up!)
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

// MARK: - KODA Native Analog Varispeed Audio FX (True Pitch + Tempo Slowed / Sped Up)
private final class KodaFxPlugin {
  static var useVarispeed: Bool = false
  private static var swizzled: Bool = false
  private static var channel: FlutterMethodChannel?
  static let activePlayers = NSHashTable<AVPlayer>.weakObjects()

  static func register(with registry: FlutterPluginRegistry) {
    installSwizzleIfNeeded()
    guard let registrar = registry.registrar(forPlugin: "KodaFxPlugin") else { return }
    let ch = FlutterMethodChannel(name: "com.koda.player/fx", binaryMessenger: registrar.messenger())
    ch.setMethodCallHandler { call, result in
      if call.method == "setVarispeed" {
        let args = call.arguments as? [String: Any]
        let enabled = (args?["enabled"] as? Bool) ?? false
        KodaFxPlugin.useVarispeed = enabled
        let algo: AVAudioTimePitchAlgorithm = enabled ? .varispeed : .timeDomain
        DispatchQueue.main.async {
          for player in KodaFxPlugin.activePlayers.allObjects {
            player.currentItem?.audioTimePitchAlgorithm = algo
          }
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch
  }

  private static func installSwizzleIfNeeded() {
    guard !swizzled else { return }
    swizzled = true
    let origSel = #selector(AVPlayer.replaceCurrentItem(with:))
    let newSel = #selector(AVPlayer.koda_replaceCurrentItem(with:))
    if let origMethod = class_getInstanceMethod(AVPlayer.self, origSel),
       let newMethod = class_getInstanceMethod(AVPlayer.self, newSel) {
      method_exchangeImplementations(origMethod, newMethod)
    }
  }
}

private extension AVPlayer {
  @objc func koda_replaceCurrentItem(with item: AVPlayerItem?) {
    if let it = item {
      it.audioTimePitchAlgorithm = KodaFxPlugin.useVarispeed ? .varispeed : .timeDomain
    }
    KodaFxPlugin.activePlayers.add(self)
    koda_replaceCurrentItem(with: item)
  }
}
"""
        src = src.rstrip() + "\n" + fx_swift
        open(appdel_path, "w", encoding="utf-8").write(src)
        print("Patched ios/Runner/AppDelegate.swift with KodaFxPlugin (.varispeed)")
