import os
import plistlib
import re
import subprocess

def detect_ios_sdk_major():
    env_override = os.environ.get("KODA_IOS_SDK_MAJOR")
    if env_override and env_override.isdigit():
        return int(env_override)
    try:
        out = subprocess.check_output(
            ["xcrun", "--sdk", "iphoneos", "--show-sdk-version"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        if out:
            return int(out.split(".")[0])
    except Exception:
        pass
    return None

IOS_SDK_MAJOR = detect_ios_sdk_major()
print(f"Detected iOS SDK major version: {IOS_SDK_MAJOR}")

plist_path = "ios/Runner/Info.plist"
if os.path.exists(plist_path):
    with open(plist_path, "rb") as f:
        pl = plistlib.load(f)
    pl["CFBundleDisplayName"] = "KODA Music"
    pl["CFBundleName"] = "KODA Music"
    pl["UIBackgroundModes"] = ["audio"]
    pl["UIUserInterfaceStyle"] = "Dark"
    pl["CADisableMinimumFrameDurationOnPhone"] = True
    pl.pop("NSSupportsLiveActivities", None)
    pl.pop("NSSupportsLiveActivitiesFrequentUpdates", None)
    # Opt IN to native iOS 26 Liquid Glass UI & rounded frosted-glass keyboard!
    pl.pop("UIDesignRequiresCompatibility", None)
    pl["UIStatusBarStyle"] = "UIStatusBarStyleLightContent"
    pl["UISupportedInterfaceOrientations"] = ["UIInterfaceOrientationPortrait"]
    pl["NSAppTransportSecurity"] = {
        "NSAllowsArbitraryLoads": False,
        "NSAllowsArbitraryLoadsForMedia": True,
        "NSAllowsLocalNetworking": True,
    }
    pl["NSPhotoLibraryUsageDescription"] = "Выбор фото для аватара, баннера профиля и обложек релизов KODA"
    pl["NSCameraUsageDescription"] = "Съёмка фото для профиля KODA"
    pl["NSMicrophoneUsageDescription"] = "Доступ к микрофону нужен для голосовых сообщений и распознавания музыки в KODA Music"
    pl["NSSpeechRecognitionUsageDescription"] = "Распознавание речи используется для расшифровки голосовых сообщений в чатах KODA Music"
    pl["CFBundleURLTypes"] = [
        {
            "CFBundleTypeRole": "Editor",
            "CFBundleURLName": "com.koda.player",
            "CFBundleURLSchemes": ["koda"],
        }
    ]
    pl["UIApplicationShortcutItems"] = [
        {
            "UIApplicationShortcutItemType": "com.koda.player.wave",
            "UIApplicationShortcutItemTitle": "Слушать Мою волну",
            "UIApplicationShortcutItemIconSymbolName": "play.fill",
        },
        {
            "UIApplicationShortcutItemType": "com.koda.player.downloads",
            "UIApplicationShortcutItemTitle": "Открыть скачанное",
            "UIApplicationShortcutItemIconSymbolName": "arrow.down.circle",
        },
        {
            "UIApplicationShortcutItemType": "com.koda.player.search",
            "UIApplicationShortcutItemTitle": "Поиск",
            "UIApplicationShortcutItemIconSymbolName": "magnifyingglass",
        },
        {
            "UIApplicationShortcutItemType": "com.koda.player.likes",
            "UIApplicationShortcutItemTitle": "Мне нравится",
            "UIApplicationShortcutItemIconSymbolName": "heart.fill",
        },
    ]
    with open(plist_path, "wb") as f:
        plistlib.dump(pl, f)
    print("Patched ios/Runner/Info.plist")

podfile_path = "ios/Podfile"
if os.path.exists(podfile_path):
    txt = open(podfile_path, "r", encoding="utf-8").read()
    txt = re.sub(r"^#\s*platform :ios,.*$", "platform :ios, '15.0'", txt, flags=re.M)
    txt = re.sub(r"^platform :ios,.*$", "platform :ios, '15.0'", txt, flags=re.M)
    if "platform :ios," not in txt:
        txt = "platform :ios, '15.0'\n" + txt
    open(podfile_path, "w", encoding="utf-8").write(txt)
    print("Patched ios/Podfile -> iOS 15.0")

pbx_path = "ios/Runner.xcodeproj/project.pbxproj"
if os.path.exists(pbx_path):
    pbx = open(pbx_path, "r", encoding="utf-8").read()
    pbx = re.sub(r"IPHONEOS_DEPLOYMENT_TARGET = 1[1234]\.\d;", "IPHONEOS_DEPLOYMENT_TARGET = 15.0;", pbx)
    pbx = pbx.replace("com.koda.kodaNative", "com.koda.player")
    pbx = re.sub(r"INFOPLIST_KEY_UIDesignRequiresCompatibility\s*=\s*YES;", "INFOPLIST_KEY_UIDesignRequiresCompatibility = NO;", pbx)
    open(pbx_path, "w", encoding="utf-8").write(pbx)
    print("Patched ios/Runner.xcodeproj/project.pbxproj -> com.koda.player, iOS 15.0")

appdel_path = "ios/Runner/AppDelegate.swift"
if os.path.exists(appdel_path):
    src = open(appdel_path, "r", encoding="utf-8").read()
    if "KodaFxPlugin" not in src:
        if "import AVFoundation" not in src:
            src = (
                "import Foundation\n"
                "import AVFoundation\n"
                "import MediaPlayer\n"
                "import MediaToolbox\n"
                "import Network\n"
                "import Speech\n"
                "import ObjectiveC.runtime\n"
                "import os.lock\n"
                "import Security\n"
                "import WidgetKit\n"
            ) + src

        m_reg = re.search(r"GeneratedPluginRegistrant\.register\(with:\s*([^\)]+)\)", src)
        if m_reg:
            reg_arg = m_reg.group(1).strip()
            src = src.replace(
                m_reg.group(0),
                f"{m_reg.group(0)}\n    KodaFxPlugin.register(with: {reg_arg})\n    KodaSystemPlugin.register(with: {reg_arg})",
                1,
            )

        fx_swift = r"""

// MARK: - KODA Real-Time Native Audio DSP Engine v5.1
// Real 6-Band Biquad EQ + Lush Stereo Schroeder Reverb (0..100%) + 8D/16D Spatial Pan + Varispeed + Lock Screen Like

private struct KodaDspSnapshot {
  var b0: Float = 0
  var b1: Float = 0
  var b2: Float = 0
  var b3: Float = 0
  var b4: Float = 0
  var b5: Float = 0
  var reverbMix: Float = 0 // 0.0 .. 1.0
  var spaceMode: Int32 = 0 // 0 = normal, 1 = 8D, 2 = 16D
  var version: UInt64 = 1

  var isActive: Bool {
    if reverbMix > 0.005 || spaceMode != 0 { return true }
    return abs(b0) > 0.1 || abs(b1) > 0.1 || abs(b2) > 0.1 || abs(b3) > 0.1 || abs(b4) > 0.1 || abs(b5) > 0.1
  }

  func gainAt(_ idx: Int) -> Float {
    switch idx {
    case 0: return b0
    case 1: return b1
    case 2: return b2
    case 3: return b3
    case 4: return b4
    default: return b5
    }
  }
}

private final class KodaDspSharedState {
  static let shared = KodaDspSharedState()
  private let lock: UnsafeMutablePointer<os_unfair_lock>
  private var state = KodaDspSnapshot()

  private init() {
    lock = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)
    lock.initialize(to: os_unfair_lock())
  }

  deinit {
    lock.deinitialize(count: 1)
    lock.deallocate()
  }

  func update(eqBands: [Double], reverbMixPct: Double, spaceModeStr: String) {
    os_unfair_lock_lock(lock)
    if eqBands.count >= 6 {
      state.b0 = Float(max(-12.0, min(12.0, eqBands[0])))
      state.b1 = Float(max(-12.0, min(12.0, eqBands[1])))
      state.b2 = Float(max(-12.0, min(12.0, eqBands[2])))
      state.b3 = Float(max(-12.0, min(12.0, eqBands[3])))
      state.b4 = Float(max(-12.0, min(12.0, eqBands[4])))
      state.b5 = Float(max(-12.0, min(12.0, eqBands[5])))
    }
    state.reverbMix = Float(max(0.0, min(100.0, reverbMixPct)) / 100.0)
    if spaceModeStr == "8d" {
      state.spaceMode = 1
    } else if spaceModeStr == "16d" {
      state.spaceMode = 2
    } else {
      state.spaceMode = 0
    }
    state.version &+= 1
    os_unfair_lock_unlock(lock)
  }

  func snapshot() -> KodaDspSnapshot {
    os_unfair_lock_lock(lock)
    let copy = state
    os_unfair_lock_unlock(lock)
    return copy
  }
}

private struct KodaBiquad {
  var b0: Float = 1
  var b1: Float = 0
  var b2: Float = 0
  var a1: Float = 0
  var a2: Float = 0
  var z1: Float = 0
  var z2: Float = 0
  var active: Bool = false

  mutating func configure(bandIndex: Int, freq: Double, gainDb: Double, sampleRate: Double) {
    if abs(gainDb) < 0.1 {
      b0 = 1; b1 = 0; b2 = 0; a1 = 0; a2 = 0
      active = false
      return
    }
    let A = pow(10.0, gainDb / 40.0)
    let safeFreq = min(freq, sampleRate * 0.45)
    let w0 = 2.0 * Double.pi * safeFreq / sampleRate
    let cosW = cos(w0)
    let sinW = sin(w0)
    let cb0: Double; let cb1: Double; let cb2: Double
    let ca0: Double; let ca1: Double; let ca2: Double

    if bandIndex == 0 {
      // 60 Hz Low-Shelf
      let alpha = sinW * 0.5 * sqrt(2.0)
      let sq = 2.0 * sqrt(A) * alpha
      cb0 = A * ((A + 1.0) - (A - 1.0) * cosW + sq)
      cb1 = 2.0 * A * ((A - 1.0) - (A + 1.0) * cosW)
      cb2 = A * ((A + 1.0) - (A - 1.0) * cosW - sq)
      ca0 = (A + 1.0) + (A - 1.0) * cosW + sq
      ca1 = -2.0 * ((A - 1.0) + (A + 1.0) * cosW)
      ca2 = (A + 1.0) + (A - 1.0) * cosW - sq
    } else if bandIndex == 5 {
      // 15 kHz High-Shelf
      let alpha = sinW * 0.5 * sqrt(2.0)
      let sq = 2.0 * sqrt(A) * alpha
      cb0 = A * ((A + 1.0) + (A - 1.0) * cosW + sq)
      cb1 = -2.0 * A * ((A - 1.0) + (A + 1.0) * cosW)
      cb2 = A * ((A + 1.0) + (A - 1.0) * cosW - sq)
      ca0 = (A + 1.0) - (A - 1.0) * cosW + sq
      ca1 = 2.0 * ((A - 1.0) - (A + 1.0) * cosW)
      ca2 = (A + 1.0) - (A - 1.0) * cosW - sq
    } else {
      // Peaking EQ (Q = 1.2)
      let alpha = sinW / (2.0 * 1.2)
      cb0 = 1.0 + alpha * A
      cb1 = -2.0 * cosW
      cb2 = 1.0 - alpha * A
      ca0 = 1.0 + alpha / A
      ca1 = -2.0 * cosW
      ca2 = 1.0 - alpha / A
    }

    b0 = Float(cb0 / ca0)
    b1 = Float(cb1 / ca0)
    b2 = Float(cb2 / ca0)
    a1 = Float(ca1 / ca0)
    a2 = Float(ca2 / ca0)
    active = true
  }

  @inline(__always)
  mutating func process(_ x: Float) -> Float {
    if !active { return x }
    let y = b0 * x + z1
    let nz1 = b1 * x - a1 * y + z2
    let nz2 = b2 * x - a2 * y
    // Flush subnormals
    z1 = abs(nz1) < 1e-18 ? 0 : nz1
    z2 = abs(nz2) < 1e-18 ? 0 : nz2
    return y
  }

  mutating func reset() {
    z1 = 0
    z2 = 0
  }
}

private final class KodaDelayLine {
  private let buffer: UnsafeMutablePointer<Float>
  let length: Int
  private var index: Int = 0
  private var filterStore: Float = 0

  init(length: Int) {
    let safeLen = max(16, length)
    self.length = safeLen
    self.buffer = UnsafeMutablePointer<Float>.allocate(capacity: safeLen)
    self.buffer.initialize(repeating: 0, count: safeLen)
  }

  deinit {
    buffer.deinitialize(count: length)
    buffer.deallocate()
  }

  func clear() {
    buffer.update(repeating: 0, count: length)
    index = 0
    filterStore = 0
  }

  @inline(__always)
  func processComb(input: Float, feedback: Float, damp: Float) -> Float {
    let output = buffer[index]
    let lp = output * (1.0 - damp) + filterStore * damp
    filterStore = abs(lp) < 1e-18 ? 0 : lp
    let nextVal = input + filterStore * feedback
    buffer[index] = abs(nextVal) < 1e-18 ? 0 : nextVal
    index += 1
    if index >= length { index = 0 }
    return output
  }

  @inline(__always)
  func processAllpass(input: Float) -> Float {
    let bufOut = buffer[index]
    let g: Float = 0.5
    let output = -g * input + bufOut
    let nextVal = input + g * output
    buffer[index] = abs(nextVal) < 1e-18 ? 0 : nextVal
    index += 1
    if index >= length { index = 0 }
    return output
  }
}

private final class KodaTapContext {
  private static let bandFreqs: [Double] = [60.0, 150.0, 400.0, 1000.0, 2400.0, 15000.0]

  private var sampleRate: Double = 44100.0
  private var isFloat: Bool = true
  private var isNonInterleaved: Bool = true
  private var channelCount: Int = 2
  private var appliedVersion: UInt64 = 0

  // 6 bands x 2 channels (fixed-size buffers — zero allocation on audio render thread)
  private var eqL = Array(repeating: KodaBiquad(), count: 6)
  private var eqR = Array(repeating: KodaBiquad(), count: 6)

  // Studio Hall Schroeder/Freeverb tank (6 stereo combs + 3 unity-gain allpasses + HPF/LPF silk send)
  private var combsL: [KodaDelayLine] = []
  private var combsR: [KodaDelayLine] = []
  private var apsL: [KodaDelayLine] = []
  private var apsR: [KodaDelayLine] = []
  private var sendHpPrevX: Float = 0.0
  private var sendHpPrevY: Float = 0.0
  private var sendLpState: Float = 0.0

  // Smooth 8D / 16D spatial LFO phase
  private var panPhase: Double = 0.0
  private var smoothWet: Float = 0.0

  func prepare(asbd: AudioStreamBasicDescription) {
    sampleRate = asbd.mSampleRate > 8000 ? asbd.mSampleRate : 44100.0
    isFloat = (asbd.mFormatFlags & kAudioFormatFlagIsFloat) != 0
    isNonInterleaved = (asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0
    channelCount = max(1, Int(asbd.mChannelsPerFrame))

    let scale = sampleRate / 44100.0
    let baseCombs = [1116, 1188, 1277, 1356, 1422, 1491]
    let baseAps = [556, 441, 341]
    let spread = max(12, Int(23.0 * scale))

    combsL = baseCombs.map { KodaDelayLine(length: Int(Double($0) * scale)) }
    combsR = baseCombs.map { KodaDelayLine(length: Int(Double($0) * scale) + spread) }
    apsL = baseAps.map { KodaDelayLine(length: Int(Double($0) * scale)) }
    apsR = baseAps.map { KodaDelayLine(length: Int(Double($0) * scale) + spread) }

    appliedVersion = 0
    panPhase = 0
    smoothWet = 0
    sendHpPrevX = 0
    sendHpPrevY = 0
    sendLpState = 0
  }

  func resetState() {
    for i in 0..<6 {
      eqL[i].reset()
      eqR[i].reset()
    }
    for c in combsL { c.clear() }
    for c in combsR { c.clear() }
    for a in apsL { a.clear() }
    for a in apsR { a.clear() }
    panPhase = 0
    smoothWet = 0
    sendHpPrevX = 0
    sendHpPrevY = 0
    sendLpState = 0
  }

  private func syncCoeffsIfNeeded(_ snap: KodaDspSnapshot) {
    if snap.version == appliedVersion { return }
    appliedVersion = snap.version
    for i in 0..<6 {
      let g = Double(snap.gainAt(i))
      eqL[i].configure(bandIndex: i, freq: KodaTapContext.bandFreqs[i], gainDb: g, sampleRate: sampleRate)
      eqR[i].configure(bandIndex: i, freq: KodaTapContext.bandFreqs[i], gainDb: g, sampleRate: sampleRate)
    }
  }

  @inline(__always)
  private func softClip(_ x: Float) -> Float {
    if x > 0.92 || x < -0.92 {
      return tanhf(x)
    }
    return x
  }

  @inline(__always)
  private func processStereoSample(_ inL: Float, _ inR: Float, snap: KodaDspSnapshot, panRate: Double) -> (Float, Float) {
    // 1. 6-Band Biquad Equalizer
    var l = inL
    var r = inR
    for b in 0..<6 {
      l = eqL[b].process(l)
      r = eqR[b].process(r)
    }
    l = softClip(l)
    r = softClip(r)

    // 2. Effective Reverb mix (8D/16D automatically adds subtle spatial hall depth even if slider is 0)
    let spaceFloor: Float = snap.spaceMode == 2 ? 0.24 : (snap.spaceMode == 1 ? 0.14 : 0.0)
    let targetWet = max(snap.reverbMix, spaceFloor)
    smoothWet += (targetWet - smoothWet) * 0.0025

    var outL = l
    var outR = r

    if smoothWet > 0.004 && combsL.count == 6 && apsL.count == 3 {
      // Remove sub-bass mud (<140Hz) & harsh sibilance (>6.5kHz) from reverb send for lush, warm studio hall
      let rawMono = (l + r) * 0.5
      let hp = 0.980 * (sendHpPrevY + rawMono - sendHpPrevX)
      sendHpPrevX = rawMono
      sendHpPrevY = abs(hp) < 1e-18 ? 0 : hp
      sendLpState += (sendHpPrevY - sendLpState) * 0.52
      let sendIn = sendLpState * 0.085

      let fb: Float = 0.68 + smoothWet * 0.16
      let damp: Float = 0.42 - smoothWet * 0.14

      var wetL: Float = 0
      var wetR: Float = 0
      for ci in 0..<6 {
        wetL += combsL[ci].processComb(input: sendIn, feedback: fb, damp: damp)
        wetR += combsR[ci].processComb(input: sendIn, feedback: fb, damp: damp)
      }
      for ai in 0..<3 {
        wetL = apsL[ai].processAllpass(input: wetL)
        wetR = apsR[ai].processAllpass(input: wetR)
      }
      let wideL = wetL * 0.82 + wetR * 0.18
      let wideR = wetR * 0.82 + wetL * 0.18

      let dryGain: Float = 1.0 - smoothWet * 0.34
      let wetGain: Float = smoothWet * 0.82
      outL = l * dryGain + wideL * wetGain
      outR = r * dryGain + wideR * wetGain
    }

    // 3. Real 8D / 16D Constant-Power Spatial Azimuth Rotation
    if snap.spaceMode != 0 {
      panPhase += panRate
      if panPhase > 2.0 * Double.pi { panPhase -= 2.0 * Double.pi }
      let osc = snap.spaceMode == 2
          ? (0.68 * sin(panPhase) + 0.32 * sin(panPhase * 2.15 + 0.7))
          : sin(panPhase)
      // Angle mapped to [0.18..0.82] * pi/2 so neither ear ever drops completely silent
      let norm = 0.5 + 0.36 * osc
      let angle = Float(norm * (Double.pi * 0.5))
      let gL = cosf(angle)
      let gR = sinf(angle)
      let preL = outL
      let preR = outR
      let mono = (preL + preR) * 0.5
      let side = (preL - preR) * (snap.spaceMode == 2 ? 0.62 : 0.42)
      outL = (mono + side) * gL * 1.28 + preR * 0.14
      outR = (mono - side) * gR * 1.28 + preL * 0.14
    }

    return (softClip(outL), softClip(outR))
  }

  func process(bufferListInOut: UnsafeMutablePointer<AudioBufferList>, frameCount: Int) {
    guard isFloat else { return }
    let snap = KodaDspSharedState.shared.snapshot()
    syncCoeffsIfNeeded(snap)
    if !snap.isActive && smoothWet < 0.004 { return }

    let abl = UnsafeMutableAudioBufferListPointer(bufferListInOut)
    let panFreqHz: Double = snap.spaceMode == 2 ? 0.24 : 0.14
    let panRate = (2.0 * Double.pi * panFreqHz) / sampleRate

    if isNonInterleaved && abl.count >= 2 {
      guard let dataL = abl[0].mData, let dataR = abl[1].mData else { return }
      let ptrL = dataL.assumingMemoryBound(to: Float.self)
      let ptrR = dataR.assumingMemoryBound(to: Float.self)
      let cap = min(frameCount, Int(abl[0].mDataByteSize) / 4, Int(abl[1].mDataByteSize) / 4)
      for i in 0..<cap {
        let (oL, oR) = processStereoSample(ptrL[i], ptrR[i], snap: snap, panRate: panRate)
        ptrL[i] = oL
        ptrR[i] = oR
      }
    } else if !isNonInterleaved && abl.count >= 1 && channelCount >= 2 {
      guard let data = abl[0].mData else { return }
      let ptr = data.assumingMemoryBound(to: Float.self)
      let stride = channelCount
      let cap = min(frameCount, (Int(abl[0].mDataByteSize) / 4) / stride)
      for i in 0..<cap {
        let base = i * stride
        let (oL, oR) = processStereoSample(ptr[base], ptr[base + 1], snap: snap, panRate: panRate)
        ptr[base] = oL
        ptr[base + 1] = oR
      }
    } else if abl.count >= 1 {
      guard let data = abl[0].mData else { return }
      let ptr = data.assumingMemoryBound(to: Float.self)
      let cap = min(frameCount, Int(abl[0].mDataByteSize) / 4)
      for i in 0..<cap {
        let (oL, _) = processStereoSample(ptr[i], ptr[i], snap: snap, panRate: panRate)
        ptr[i] = oL
      }
    }
  }
}

private final class KodaFxPlugin {
  static var useVarispeed: Bool = false
  static var targetRate: Float = 1.0
  static var currentLiked: Bool = false
  private static var swizzled: Bool = false
  private static var likeConfigured: Bool = false
  private static var channel: FlutterMethodChannel?
  static let activePlayers = NSHashTable<AVPlayer>.weakObjects()
  static let activeItems = NSHashTable<AVPlayerItem>.weakObjects()
  static var kObsAssocKey: UInt8 = 0
  static var kAttachedAssocKey: UInt8 = 0

  static func register(with registry: FlutterPluginRegistry) {
    installSwizzlesIfNeeded()
    configureLockScreenLikeIfNeeded()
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
      } else if call.method == "setAudioDsp" {
        let args = call.arguments as? [String: Any]
        let eqBands = (args?["eqBands"] as? [Double]) ?? [0, 0, 0, 0, 0, 0]
        let reverbMix = (args?["reverbMix"] as? Double) ?? 0.0
        let spaceMode = (args?["spaceMode"] as? String) ?? "normal"
        KodaDspSharedState.shared.update(eqBands: eqBands, reverbMixPct: reverbMix, spaceModeStr: spaceMode)
        DispatchQueue.main.async {
          for item in KodaFxPlugin.activeItems.allObjects {
            item.koda_ensureDspTapAttached()
          }
        }
        result(nil)
      } else if call.method == "setLockScreenLike" {
        let args = call.arguments as? [String: Any]
        let liked = (args?["liked"] as? Bool) ?? false
        KodaFxPlugin.currentLiked = liked
        DispatchQueue.main.async {
          KodaFxPlugin.configureLockScreenLikeIfNeeded()
          let rc = MPRemoteCommandCenter.shared()
          rc.likeCommand.isEnabled = true
          rc.likeCommand.localizedTitle = "Нравится"
          rc.likeCommand.localizedShortTitle = "Нравится"
          rc.likeCommand.isActive = liked
        }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch
  }

  static func buildAudioMix(for track: AVAssetTrack) -> AVMutableAudioMix? {
    let tapCtx = KodaTapContext()
    let retainedPtr = Unmanaged.passRetained(tapCtx).toOpaque()
    var callbacks = MTAudioProcessingTapCallbacks(
      version: kMTAudioProcessingTapCallbacksVersion_0,
      clientInfo: retainedPtr,
      init: { _, clientInfo, tapStorageOut in
        tapStorageOut.pointee = clientInfo
      },
      finalize: { tap in
        let storage = MTAudioProcessingTapGetStorage(tap)
        Unmanaged<KodaTapContext>.fromOpaque(storage).release()
      },
      prepare: { tap, _, processingFormat in
        let storage = MTAudioProcessingTapGetStorage(tap)
        let ctx = Unmanaged<KodaTapContext>.fromOpaque(storage).takeUnretainedValue()
        ctx.prepare(asbd: processingFormat.pointee)
      },
      unprepare: { tap in
        let storage = MTAudioProcessingTapGetStorage(tap)
        let ctx = Unmanaged<KodaTapContext>.fromOpaque(storage).takeUnretainedValue()
        ctx.resetState()
      },
      process: { tap, numberFrames, _, bufferListInOut, numberFramesOut, flagsOut in
        let status = MTAudioProcessingTapGetSourceAudio(
          tap,
          numberFrames,
          bufferListInOut,
          flagsOut,
          nil,
          numberFramesOut
        )
        guard status == noErr else { return }
        let storage = MTAudioProcessingTapGetStorage(tap)
        let ctx = Unmanaged<KodaTapContext>.fromOpaque(storage).takeUnretainedValue()
        let frames = Int(numberFramesOut.pointee)
        if frames > 0 {
          ctx.process(bufferListInOut: bufferListInOut, frameCount: frames)
        }
      }
    )

    __KODA_TAP_CREATE_BLOCK__
    let inputParams = AVMutableAudioMixInputParameters(track: track)
    inputParams.audioTapProcessor = tap
    let mix = AVMutableAudioMix()
    mix.inputParameters = [inputParams]
    return mix
  }

  private static func configureLockScreenLikeIfNeeded() {
    guard !likeConfigured else { return }
    likeConfigured = true
    DispatchQueue.main.async {
      let rc = MPRemoteCommandCenter.shared()
      rc.likeCommand.removeTarget(nil)
      rc.likeCommand.isEnabled = true
      rc.likeCommand.localizedTitle = "Нравится"
      rc.likeCommand.localizedShortTitle = "Нравится"
      rc.likeCommand.isActive = KodaFxPlugin.currentLiked
      rc.likeCommand.addTarget { _ in
        KodaFxPlugin.currentLiked.toggle()
        rc.likeCommand.isActive = KodaFxPlugin.currentLiked
        DispatchQueue.main.async {
          KodaFxPlugin.channel?.invokeMethod("onLockScreenLikeToggle", arguments: nil)
        }
        return .success
      }
    }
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
    koda_ensureDspTapAttached()
  }

  func koda_forceAlgorithm(_ algo: AVAudioTimePitchAlgorithm) {
    KodaFxPlugin.activeItems.add(self)
    koda_setAudioTimePitchAlgorithm(algo)
    koda_ensureDspTapAttached()
  }

  func koda_ensureDspTapAttached() {
    if (objc_getAssociatedObject(self, &KodaFxPlugin.kAttachedAssocKey) as? Bool) == true {
      return
    }
    if koda_tryAttachMixNow() {
      return
    }
    if objc_getAssociatedObject(self, &KodaFxPlugin.kObsAssocKey) == nil {
      let obs = self.observe(\.status, options: [.initial, .new]) { item, _ in
        if item.status == .readyToPlay {
          DispatchQueue.main.async {
            _ = item.koda_tryAttachMixNow()
          }
        }
      }
      objc_setAssociatedObject(self, &KodaFxPlugin.kObsAssocKey, obs, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
  }

  @discardableResult
  func koda_tryAttachMixNow() -> Bool {
    if (objc_getAssociatedObject(self, &KodaFxPlugin.kAttachedAssocKey) as? Bool) == true {
      return true
    }
    if let track = self.tracks.compactMap({ $0.assetTrack }).first(where: { $0.mediaType == .audio }),
       let mix = KodaFxPlugin.buildAudioMix(for: track) {
      self.audioMix = mix
      objc_setAssociatedObject(self, &KodaFxPlugin.kAttachedAssocKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
      return true
    }
    self.asset.loadTracks(withMediaType: .audio) { [weak self] tracks, _ in
      guard let self = self, let track = tracks?.first else { return }
      DispatchQueue.main.async {
        if (objc_getAssociatedObject(self, &KodaFxPlugin.kAttachedAssocKey) as? Bool) == true {
          return
        }
        if let mix = KodaFxPlugin.buildAudioMix(for: track) {
          self.audioMix = mix
          objc_setAssociatedObject(self, &KodaFxPlugin.kAttachedAssocKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
      }
    }
    return false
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


// MARK: - KODA System Plugin v5.6 (iOS Home Quick Actions & Deep Links)

final class KodaSystemPlugin {
  private static var channel: FlutterMethodChannel?
  static var pendingAction: String?
  private static var lifecycleWired: Bool = false
  private static var pathMonitor: NWPathMonitor?
  private static var wifiConnected: Bool = false
  private static var activeRecorder: AVAudioRecorder?
  private static var activeRecordResult: FlutterResult?
  private static var activeRecordWorkItem: DispatchWorkItem?
  private static var voiceRecorder: AVAudioRecorder?
  private static var voiceStartTime: Date?
  private static var wasInBackground: Bool = false
  private static var resignedAt: Date?

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "KodaSystemPlugin") else { return }
    let ch = FlutterMethodChannel(name: "com.koda.player/system", binaryMessenger: registrar.messenger())
    ch.setMethodCallHandler { call, result in
      switch call.method {
      case "getInitialAction":
        let act = KodaSystemPlugin.pendingAction
        KodaSystemPlugin.pendingAction = nil
        result(act)
      case "secureRead":
        if let args = call.arguments as? [String: Any],
           let key = args["key"] as? String, !key.isEmpty {
          result(KodaSystemPlugin.keychainRead(key: key))
        } else {
          result(nil)
        }
      case "secureWrite":
        if let args = call.arguments as? [String: Any],
           let key = args["key"] as? String, !key.isEmpty,
           let value = args["value"] as? String {
          result(KodaSystemPlugin.keychainWrite(key: key, value: value))
        } else {
          result(false)
        }
      case "secureDelete":
        if let args = call.arguments as? [String: Any],
           let key = args["key"] as? String, !key.isEmpty {
          KodaSystemPlugin.keychainDelete(key: key)
        }
        result(nil)
      case "isOnWifi":
        result(KodaSystemPlugin.wifiConnected)
      case "shareImage":
        if let args = call.arguments as? [String: Any],
           let path = args["path"] as? String, !path.isEmpty {
          let text = args["text"] as? String ?? ""
          KodaSystemPlugin.shareImage(path: path, text: text, result: result)
        } else {
          result(false)
        }
      case "shareText":
        if let args = call.arguments as? [String: Any],
           let text = args["text"] as? String, !text.isEmpty {
          KodaSystemPlugin.shareText(text: text, result: result)
        } else {
          result(false)
        }
      case "recordAudioSnippet":
        let args = call.arguments as? [String: Any]
        let durationMs = (args?["durationMs"] as? Int) ?? 6500
        KodaSystemPlugin.recordAudioSnippet(durationMs: durationMs, result: result)
      case "cancelAudioRecording":
        KodaSystemPlugin.cancelAudioRecording()
        result(true)
      case "startVoiceRecord":
        KodaSystemPlugin.startVoiceRecord(result: result)
      case "stopVoiceRecord":
        let args = call.arguments as? [String: Any]
        let discard = (args?["discard"] as? Bool) ?? false
        KodaSystemPlugin.stopVoiceRecord(discard: discard, result: result)
      case "transcribeVoice":
        let args = call.arguments as? [String: Any]
        let urlStr = (args?["url"] as? String) ?? ""
        KodaSystemPlugin.transcribeVoice(urlStr: urlStr, result: result)
      case "updateWidget":
        if let args = call.arguments as? [String: Any] {
          let title = args["title"] as? String ?? "Моя волна"
          let artist = args["artist"] as? String ?? "KODA Music"
          let cover = args["cover"] as? String ?? ""
          let isPlaying = args["isPlaying"] as? Bool ?? false
          let progress = args["progress"] as? Double ?? 0.0
          let recent = args["recent"] as? [[String: Any]] ?? []
          KodaSystemPlugin.saveWidgetState(
            title: title,
            artist: artist,
            cover: cover,
            isPlaying: isPlaying,
            progress: progress,
            recent: recent
          )
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch
    wireDynamicIslandLifecycleObservers()
    startWifiMonitorIfNeeded()
  }

  /// Native UIKit observers so returning from Dynamic Island (Home Screen, Lock Screen,
  /// another app, OR expanded Dynamic Island overlay) ALWAYS fires reliably on iOS 15–26!
  private static var lastResumeDispatchedAt: Date = Date.distantPast

  static func markBackgrounded() {
    wasInBackground = true
    resignedAt = Date()
  }

  static func markInactive() {
    if resignedAt == nil { resignedAt = Date() }
  }

  static func handleBecameActive() {
    let fromBg = wasInBackground
    let elapsed = resignedAt.map { Date().timeIntervalSince($0) } ?? 0.0
    wasInBackground = false
    resignedAt = nil
    guard fromBg || elapsed >= 0.04 else { return }
    let now = Date()
    guard now.timeIntervalSince(lastResumeDispatchedAt) >= 0.6 else { return }
    lastResumeDispatchedAt = now
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
      channel?.invokeMethod("onSystemAction", arguments: "resume_from_island")
    }
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let keyWin = scenes.flatMap { $0.windows }.first(where: { $0.isKeyWindow }) ?? scenes.first?.windows.first
    var vc = keyWin?.rootViewController
    while let presented = vc?.presentedViewController {
      vc = presented
    }
    return vc
  }

  private static func shareText(text: String, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let vc = topViewController() else {
        result(false)
        return
      }
      let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
      if let pop = activity.popoverPresentationController {
        pop.sourceView = vc.view
        pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 1, height: 1)
      }
      vc.present(activity, animated: true) {
        result(true)
      }
    }
  }

  private static func shareImage(path: String, text: String, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      guard let img = UIImage(contentsOfFile: path), let vc = topViewController() else {
        result(false)
        return
      }
      var items: [Any] = [img]
      if !text.isEmpty { items.append(text) }
      let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
      if let pop = activity.popoverPresentationController {
        pop.sourceView = vc.view
        pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 1, height: 1)
      }
      vc.present(activity, animated: true) {
        result(true)
      }
    }
  }

  private static func requestMicPermission(_ completion: @escaping (Bool) -> Void) {
    if #available(iOS 17.0, *) {
      AVAudioApplication.requestRecordPermission { granted in
        completion(granted)
      }
    } else {
      AVAudioSession.sharedInstance().requestRecordPermission { granted in
        completion(granted)
      }
    }
  }

  private static func cancelAudioRecordingOnMain() {
    activeRecordWorkItem?.cancel()
    activeRecordWorkItem = nil
    activeRecorder?.stop()
    activeRecorder = nil
    let outUrl = FileManager.default.temporaryDirectory.appendingPathComponent("koda_rec.m4a")
    try? FileManager.default.removeItem(at: outUrl)
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.playback, mode: .default, options: [])
    try? session.setActive(true)
    if let pending = activeRecordResult {
      activeRecordResult = nil
      pending(["cancelled": true])
    }
  }

  private static func startVoiceRecord(result: @escaping FlutterResult) {
    let session = AVAudioSession.sharedInstance()
    requestMicPermission { granted in
      guard granted else {
        DispatchQueue.main.async {
          result(["ok": false, "error": "Разрешите доступ к микрофону в Настройках iPhone"])
        }
        return
      }
      DispatchQueue.main.async {
        KodaSystemPlugin.cancelAudioRecordingOnMain()
        KodaSystemPlugin.voiceRecorder?.stop()
        KodaSystemPlugin.voiceRecorder = nil
        let outUrl = FileManager.default.temporaryDirectory.appendingPathComponent("koda_voice.m4a")
        try? FileManager.default.removeItem(at: outUrl)
        do {
          try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
          try session.setActive(true)
          let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 64000,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
          ]
          let rec = try AVAudioRecorder(url: outUrl, settings: settings)
          KodaSystemPlugin.voiceRecorder = rec
          KodaSystemPlugin.voiceStartTime = Date()
          rec.record()
          result(["ok": true])
        } catch {
          try? session.setCategory(.playback, mode: .default, options: [])
          try? session.setActive(true)
          result(["ok": false, "error": "Не удалось запустить запись голоса"])
        }
      }
    }
  }

  private static func stopVoiceRecord(discard: Bool, result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      let elapsed = KodaSystemPlugin.voiceStartTime.map { max(1, Int(Date().timeIntervalSince($0).rounded())) } ?? 1
      KodaSystemPlugin.voiceStartTime = nil
      KodaSystemPlugin.voiceRecorder?.stop()
      KodaSystemPlugin.voiceRecorder = nil
      let outUrl = FileManager.default.temporaryDirectory.appendingPathComponent("koda_voice.m4a")
      let session = AVAudioSession.sharedInstance()
      try? session.setCategory(.playback, mode: .default, options: [])
      try? session.setActive(true)
      if discard {
        try? FileManager.default.removeItem(at: outUrl)
        result(["cancelled": true])
        return
      }
      let data = try? Data(contentsOf: outUrl)
      try? FileManager.default.removeItem(at: outUrl)
      if let d = data, !d.isEmpty {
        result(["base64": d.base64EncodedString(), "durationSec": elapsed])
      } else {
        result(["error": "Пустая голосовая запись"])
      }
    }
  }

  private static func transcribeVoice(urlStr: String, result: @escaping FlutterResult) {
    guard let remoteUrl = URL(string: urlStr), !urlStr.isEmpty else {
      result(["ok": false, "error": "Некорректная ссылка на голосовое"])
      return
    }
    SFSpeechRecognizer.requestAuthorization { authStatus in
      guard authStatus == .authorized else {
        DispatchQueue.main.async {
          result(["ok": false, "error": "Разрешите распознавание речи в Настройках iPhone"])
        }
        return
      }
      let task = URLSession.shared.downloadTask(with: remoteUrl) { tempUrl, _, dlErr in
        guard let srcUrl = tempUrl, dlErr == nil else {
          DispatchQueue.main.async {
            result(["ok": false, "error": "Не удалось загрузить голосовое для расшифровки"])
          }
          return
        }
        let localUrl = FileManager.default.temporaryDirectory.appendingPathComponent("koda_stt_\(Int(Date().timeIntervalSince1970)).m4a")
        try? FileManager.default.removeItem(at: localUrl)
        do {
          try FileManager.default.copyItem(at: srcUrl, to: localUrl)
        } catch {
          DispatchQueue.main.async {
            result(["ok": false, "error": "Ошибка подготовки аудио"])
          }
          return
        }
        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ru-RU")) ?? SFSpeechRecognizer()
        guard let rec = recognizer, rec.isAvailable else {
          try? FileManager.default.removeItem(at: localUrl)
          DispatchQueue.main.async {
            result(["ok": false, "error": "Распознавание речи сейчас недоступно"])
          }
          return
        }
        DispatchQueue.main.async {
          let req = SFSpeechURLRecognitionRequest(url: localUrl)
          req.shouldReportPartialResults = false
          var didReply = false
          var bestText = ""
          let finishOnMain: (String?, String?) -> Void = { text, errMsg in
            if didReply { return }
            didReply = true
            try? FileManager.default.removeItem(at: localUrl)
            if let t = text, !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
              result(["ok": true, "text": t.trimmingCharacters(in: .whitespacesAndNewlines)])
            } else {
              result(["ok": false, "error": errMsg ?? "Речь не распознана"])
            }
          }
          let recTask = rec.recognitionTask(with: req) { recRes, recErr in
            let candidate = recRes?.bestTranscription.formattedString ?? ""
            let isFinal = recRes?.isFinal ?? false
            let hasErr = recErr != nil
            DispatchQueue.main.async {
              if !candidate.isEmpty { bestText = candidate }
              if isFinal {
                finishOnMain(bestText, nil)
              } else if hasErr {
                if !bestText.isEmpty {
                  finishOnMain(bestText, nil)
                } else {
                  finishOnMain(nil, "Не удалось разобрать речь")
                }
              }
            }
          }
          DispatchQueue.main.asyncAfter(deadline: .now() + 18.0) {
            if !didReply {
              recTask.cancel()
              finishOnMain(bestText.isEmpty ? nil : bestText, "Время ожидания расшифровки истекло")
            }
          }
        }
      }
      task.resume()
    }
  }

  private static func cancelAudioRecording() {
    if Thread.isMainThread {
      cancelAudioRecordingOnMain()
    } else {
      DispatchQueue.main.async {
        cancelAudioRecordingOnMain()
      }
    }
  }

  private static func recordAudioSnippet(durationMs: Int, result: @escaping FlutterResult) {
    let clampedMs = max(2500, min(9000, durationMs))
    let session = AVAudioSession.sharedInstance()
    requestMicPermission { granted in
      guard granted else {
        DispatchQueue.main.async {
          result(["error": "Разрешите доступ к микрофону в Настройках iPhone"])
        }
        return
      }
      DispatchQueue.main.async {
        cancelAudioRecordingOnMain()
        let outUrl = FileManager.default.temporaryDirectory.appendingPathComponent("koda_rec.m4a")
        try? FileManager.default.removeItem(at: outUrl)
        do {
          try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
          try session.setActive(true)
          let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 96000,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
          ]
          let rec = try AVAudioRecorder(url: outUrl, settings: settings)
          activeRecorder = rec
          activeRecordResult = result
          rec.record()
          let item = DispatchWorkItem {
            guard activeRecorder === rec else { return }
            rec.stop()
            activeRecorder = nil
            activeRecordWorkItem = nil
            let cb = activeRecordResult
            activeRecordResult = nil
            let data = try? Data(contentsOf: outUrl)
            try? FileManager.default.removeItem(at: outUrl)
            try? session.setCategory(.playback, mode: .default, options: [])
            try? session.setActive(true)
            if let d = data, !d.isEmpty {
              cb?(["base64": d.base64EncodedString()])
            } else {
              cb?(["error": "Не удалось записать аудиофрагмент"])
            }
          }
          activeRecordWorkItem = item
          DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(clampedMs), execute: item)
        } catch {
          try? session.setCategory(.playback, mode: .default, options: [])
          try? session.setActive(true)
          result(["error": "Не удалось запустить микрофон"])
        }
      }
    }
  }

  private static func startWifiMonitorIfNeeded() {
    guard pathMonitor == nil else { return }
    let mon = NWPathMonitor()
    mon.pathUpdateHandler = { path in
      wifiConnected = path.status == .satisfied && path.usesInterfaceType(.wifi)
    }
    mon.start(queue: DispatchQueue.global(qos: .utility))
    pathMonitor = mon
  }

  private static func wireDynamicIslandLifecycleObservers() {
    guard !lifecycleWired else { return }
    lifecycleWired = true
    let nc = NotificationCenter.default
    nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
      markBackgrounded()
    }
    nc.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { _ in
      markInactive()
    }
    nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
      handleBecameActive()
    }
    if #available(iOS 13.0, *) {
      nc.addObserver(forName: UIScene.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
        markBackgrounded()
      }
      nc.addObserver(forName: UIScene.willDeactivateNotification, object: nil, queue: .main) { _ in
        markInactive()
      }
      nc.addObserver(forName: UIScene.didActivateNotification, object: nil, queue: .main) { _ in
        handleBecameActive()
      }
    }
  }

  static func dispatch(action: String) {
    if channel != nil {
      DispatchQueue.main.async {
        channel?.invokeMethod("onSystemAction", arguments: action)
      }
    } else {
      pendingAction = action
    }
  }

  @discardableResult
  static func handleIncomingUrl(_ url: URL) -> Bool {
    guard url.scheme?.lowercased() == "koda" else { return false }
    let host = (url.host ?? "").lowercased()
    if host == "auth",
       let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
       let token = comps.queryItems?.first(where: { $0.name == "token" })?.value,
       !token.isEmpty {
      let linked = comps.queryItems?.first(where: { $0.name == "linked" })?.value
      let prefix = (linked != nil && !linked!.isEmpty) ? "auth_linked:" : "auth_token:"
      dispatch(action: "\(prefix)\(token)")
      return true
    }
    if host == "profile" || host == "track" || host == "playlist" || host == "likes" {
      dispatch(action: "deep_link:\(url.absoluteString)")
      return true
    }
    if !host.isEmpty {
      dispatch(action: host)
      return true
    }
    return false
  }

  /// Dynamically discovers the active App Group container so widgets work BOTH in App Store/Xcode
  /// AND when sideloaded via ESign / AltStore (which may rewrite the bundle ID & group prefix)!
  private static func resolveActiveAppGroup() -> String {
    let fm = FileManager.default
    let bundleId = Bundle.main.bundleIdentifier ?? "com.koda.player"
    var candidates: [String] = [
      "group.com.koda.player",
      "group.\(bundleId)"
    ]
    // Also inspect embedded.mobileprovision for any signed application-groups entry
    if let provUrl = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
       let rawData = try? Data(contentsOf: provUrl),
       let text = String(data: rawData, encoding: .isoLatin1),
       let startRange = text.range(of: "com.apple.security.application-groups"),
       let arrStart = text.range(of: "<array>", range: startRange.upperBound..<text.endIndex),
       let arrEnd = text.range(of: "</array>", range: arrStart.upperBound..<text.endIndex) {
      let block = String(text[arrStart.upperBound..<arrEnd.lowerBound])
      let parts = block.components(separatedBy: "<string>")
      for p in parts.dropFirst() {
        if let endTag = p.range(of: "</string>") {
          let gid = String(p[..<endTag.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
          if gid.hasPrefix("group."), !gid.contains("*"), !candidates.contains(gid) {
            candidates.insert(gid, at: 0)
          }
        }
      }
    }
    for gid in candidates {
      if fm.containerURL(forSecurityApplicationGroupIdentifier: gid) != nil {
        return gid
      }
    }
    return "group.com.koda.player"
  }

  private static var lastCoverUrl: String = ""
  private static var lastRecentUrls: [String] = ["", "", "", ""]

  private static func downloadAndCacheCover(
    urlStr: String,
    fileName: String,
    udKey: String,
    onSuccess: @escaping () -> Void
  ) {
    guard urlStr.hasPrefix("http"), let url = URL(string: urlStr) else { return }
    var req = URLRequest(url: url, timeoutInterval: 9.0)
    req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)", forHTTPHeaderField: "User-Agent")
    req.setValue("image/*", forHTTPHeaderField: "Accept")
    req.setValue("koda-native-v5", forHTTPHeaderField: "X-Koda-Client")
    URLSession.shared.dataTask(with: req) { data, _, _ in
      guard let data = data, let img = UIImage(data: data) else { return }
      let side: CGFloat = 200
      let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
      let resized = renderer.image { _ in
        img.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
      }
      guard let jpg = resized.jpegData(compressionQuality: 0.78) else { return }
      let gid = resolveActiveAppGroup()
      if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: gid) {
        let dst = container.appendingPathComponent(fileName)
        try? jpg.write(to: dst, options: .atomic)
      }
      let ud = UserDefaults(suiteName: gid) ?? UserDefaults.standard
      ud.set(jpg, forKey: udKey)
      ud.synchronize()
      DispatchQueue.main.async {
        onSuccess()
        WidgetCenter.shared.reloadAllTimelines()
      }
    }.resume()
  }

  static func saveWidgetState(
    title: String,
    artist: String,
    cover: String,
    isPlaying: Bool,
    progress: Double,
    recent: [[String: Any]]
  ) {
    let gid = resolveActiveAppGroup()
    let ud = UserDefaults(suiteName: gid) ?? UserDefaults.standard
    ud.set(title, forKey: "koda_np_title")
    ud.set(artist, forKey: "koda_np_artist")
    ud.set(cover, forKey: "koda_np_cover")
    ud.set(isPlaying, forKey: "koda_np_playing")
    ud.set(progress, forKey: "koda_np_progress")

    var recentTitles: [String] = []
    for i in 0..<min(4, recent.count) {
      let item = recent[i]
      let rt = (item["title"] as? String) ?? ""
      let rc = (item["cover"] as? String) ?? ""
      recentTitles.append(rt)
      if rc.hasPrefix("http"), rc != lastRecentUrls[i] {
        downloadAndCacheCover(urlStr: rc, fileName: "koda_recent_\(i).jpg", udKey: "koda_recent_data_\(i)") {
          lastRecentUrls[i] = rc
        }
      }
    }
    ud.set(recentTitles, forKey: "koda_recent_titles")
    ud.synchronize()

    WidgetCenter.shared.reloadAllTimelines()

    if cover.hasPrefix("http"), cover != lastCoverUrl {
      downloadAndCacheCover(urlStr: cover, fileName: "koda_widget_cover.jpg", udKey: "koda_cover_data") {
        lastCoverUrl = cover
      }
    }
  }

  // MARK: - Hardware-backed iOS Keychain (works on App Store, Xcode & ESign without custom access groups)
  private static let keychainService = "com.koda.player.secure"

  private static func keychainRead(key: String) -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: key,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    guard status == errSecSuccess, let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }

  private static func keychainWrite(key: String, value: String) -> Bool {
    guard let data = value.data(using: .utf8) else { return false }
    keychainDelete(key: key)
    let addQuery: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: key,
      kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
      kSecValueData as String: data
    ]
    return SecItemAdd(addQuery as CFDictionary, nil) == errSecSuccess
  }

  private static func keychainDelete(key: String) {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: key
    ]
    SecItemDelete(query as CFDictionary)
  }

  static func mapShortcut(_ type: String) -> String? {
    if type.hasSuffix(".wave") { return "wave" }
    if type.hasSuffix(".downloads") { return "downloads" }
    if type.hasSuffix(".search") { return "search" }
    if type.hasSuffix(".likes") { return "likes" }
    return nil
  }
}

extension AppDelegate {
  override func application(
    _ application: UIApplication,
    performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) {
    if let act = KodaSystemPlugin.mapShortcut(shortcutItem.type) {
      KodaSystemPlugin.dispatch(action: act)
      completionHandler(true)
      return
    }
    completionHandler(false)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if KodaSystemPlugin.handleIncomingUrl(url) {
      return true
    }
    return super.application(app, open: url, options: options)
  }
}

"""
        if IOS_SDK_MAJOR is not None and IOS_SDK_MAJOR >= 26:
            tap_block = """    var tapOut: MTAudioProcessingTap?
    let err = MTAudioProcessingTapCreate(
      kCFAllocatorDefault,
      &callbacks,
      kMTAudioProcessingTapCreationFlag_PostEffects,
      &tapOut
    )
    guard err == noErr, let tap = tapOut else {
      Unmanaged<KodaTapContext>.fromOpaque(retainedPtr).release()
      return nil
    }"""
        elif IOS_SDK_MAJOR is not None and IOS_SDK_MAJOR < 26:
            tap_block = """    var tapUnmanaged: Unmanaged<MTAudioProcessingTap>?
    let err = MTAudioProcessingTapCreate(
      kCFAllocatorDefault,
      &callbacks,
      kMTAudioProcessingTapCreationFlag_PostEffects,
      &tapUnmanaged
    )
    guard err == noErr, let tap = tapUnmanaged?.takeRetainedValue() else {
      Unmanaged<KodaTapContext>.fromOpaque(retainedPtr).release()
      return nil
    }"""
        else:
            tap_block = """    #if compiler(>=6.2)
    var tapOut: MTAudioProcessingTap?
    let err = MTAudioProcessingTapCreate(
      kCFAllocatorDefault,
      &callbacks,
      kMTAudioProcessingTapCreationFlag_PostEffects,
      &tapOut
    )
    guard err == noErr, let tap = tapOut else {
      Unmanaged<KodaTapContext>.fromOpaque(retainedPtr).release()
      return nil
    }
    #else
    var tapUnmanaged: Unmanaged<MTAudioProcessingTap>?
    let err = MTAudioProcessingTapCreate(
      kCFAllocatorDefault,
      &callbacks,
      kMTAudioProcessingTapCreationFlag_PostEffects,
      &tapUnmanaged
    )
    guard err == noErr, let tap = tapUnmanaged?.takeRetainedValue() else {
      Unmanaged<KodaTapContext>.fromOpaque(retainedPtr).release()
      return nil
    }
    #endif"""
        fx_swift = fx_swift.replace("    __KODA_TAP_CREATE_BLOCK__", tap_block, 1)
        src = src.rstrip() + "\n" + fx_swift
        open(appdel_path, "w", encoding="utf-8").write(src)
        print("Patched ios/Runner/AppDelegate.swift with KodaFxPlugin v5.1 (Real MTAudioProcessingTap DSP!)")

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


# ==================== KODA NATIVE iOS WIDGETKIT EXTENSION (v5.6.1) ====================
# Generates:
#   - ios/Runner/Runner.entitlements (App Group: group.com.koda.player)
#   - ios/KodaWidget/KodaWidget.entitlements
#   - ios/KodaWidget/Info.plist
#   - ios/KodaWidget/KodaWidget.swift (Small 2x2 Spotify-style, Medium 4x2 with Prev/Play/Next, Lock Screen)
#   - Injects KodaWidgetExtension.appex target into ios/Runner.xcodeproj via scripts/add_ios_widget.rb

ENTITLEMENTS_XML = """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.com.koda.player</string>
    </array>
</dict>
</plist>
"""

WIDGET_INFO_PLIST = """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>$(DEVELOPMENT_LANGUAGE)</string>
    <key>CFBundleDisplayName</key>
    <string>KODA Music</string>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$(PRODUCT_NAME)</string>
    <key>CFBundlePackageType</key>
    <string>XPC!</string>
    <key>CFBundleShortVersionString</key>
    <string>6.6.0</string>
    <key>CFBundleVersion</key>
    <string>660</string>
    <key>NSExtension</key>
    <dict>
        <key>NSExtensionPointIdentifier</key>
        <string>com.apple.widgetkit-extension</string>
    </dict>
</dict>
</plist>
"""

WIDGET_SWIFT = r"""import WidgetKit
import SwiftUI
import UIKit

private func kodaResolveWidgetAppGroup() -> String {
    let fm = FileManager.default
    let extBundle = Bundle.main.bundleIdentifier ?? "com.koda.player.KodaWidget"
    var baseBundle = extBundle
    if let dot = extBundle.lastIndex(of: ".") {
        baseBundle = String(extBundle[..<dot])
    }
    var candidates: [String] = [
        "group.com.koda.player",
        "group.\(baseBundle)"
    ]
    if let provUrl = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
       let rawData = try? Data(contentsOf: provUrl),
       let text = String(data: rawData, encoding: .isoLatin1),
       let startRange = text.range(of: "com.apple.security.application-groups"),
       let arrStart = text.range(of: "<array>", range: startRange.upperBound..<text.endIndex),
       let arrEnd = text.range(of: "</array>", range: arrStart.upperBound..<text.endIndex) {
        let block = String(text[arrStart.upperBound..<arrEnd.lowerBound])
        for p in block.components(separatedBy: "<string>").dropFirst() {
            if let endTag = p.range(of: "</string>") {
                let gid = String(p[..<endTag.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                if gid.hasPrefix("group."), !gid.contains("*"), !candidates.contains(gid) {
                    candidates.insert(gid, at: 0)
                }
            }
        }
    }
    for gid in candidates {
        if fm.containerURL(forSecurityApplicationGroupIdentifier: gid) != nil {
            return gid
        }
    }
    return "group.com.koda.player"
}

struct KodaTrackEntry: TimelineEntry {
    let date: Date
    let title: String
    let artist: String
    let isPlaying: Bool
    let progress: Double
    let coverImage: UIImage?
    let recentCovers: [UIImage?]
}

struct KodaWidgetProvider: TimelineProvider {
    private static func loadImage(_ fileName: String, udKey: String, groupId: String, ud: UserDefaults) -> UIImage? {
        if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupId) {
            let fileUrl = container.appendingPathComponent(fileName)
            if let data = try? Data(contentsOf: fileUrl), let img = UIImage(data: data) {
                return img
            }
        }
        if let data = ud.data(forKey: udKey), let img = UIImage(data: data) {
            return img
        }
        return nil
    }

    static func loadCoverOnly() -> UIImage? {
        let gid = kodaResolveWidgetAppGroup()
        let ud = UserDefaults(suiteName: gid) ?? UserDefaults.standard
        return loadImage("koda_widget_cover.jpg", udKey: "koda_cover_data", groupId: gid, ud: ud)
    }

    private func loadEntry() -> KodaTrackEntry {
        let gid = kodaResolveWidgetAppGroup()
        let ud = UserDefaults(suiteName: gid) ?? UserDefaults.standard
        let title = ud.string(forKey: "koda_np_title")
        let artist = ud.string(forKey: "koda_np_artist")
        let isPlaying = ud.bool(forKey: "koda_np_playing")
        let progress = ud.double(forKey: "koda_np_progress")

        let mainImg = Self.loadImage("koda_widget_cover.jpg", udKey: "koda_cover_data", groupId: gid, ud: ud)
        let recents: [UIImage?] = (0..<4).map {
            Self.loadImage("koda_recent_\($0).jpg", udKey: "koda_recent_data_\($0)", groupId: gid, ud: ud)
        }

        let safeTitle = (title != nil && !title!.isEmpty) ? title! : "Моя волна"
        let safeArtist = (artist != nil && !artist!.isEmpty) ? artist! : "KODA Music"
        return KodaTrackEntry(
            date: Date(),
            title: safeTitle,
            artist: safeArtist,
            isPlaying: isPlaying,
            progress: min(max(progress, 0.0), 1.0),
            coverImage: mainImg,
            recentCovers: recents
        )
    }

    func placeholder(in context: Context) -> KodaTrackEntry {
        KodaTrackEntry(
            date: Date(),
            title: "Моя волна",
            artist: "KODA Music",
            isPlaying: true,
            progress: 0.45,
            coverImage: nil,
            recentCovers: [nil, nil, nil, nil]
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (KodaTrackEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KodaTrackEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

private extension View {
    @ViewBuilder
    func kodaWidgetBg<B: View>(@ViewBuilder _ bg: () -> B) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) { bg() }
        } else {
            self.background(bg())
        }
    }
}

private extension Image {
    /// CRITICAL iOS 18 / iOS 26 FIX: preserves full-color album artwork in Dark/Tinted/Clear Home Screen mode!
    /// Without this, iOS 26 turns album covers into solid flat white squares!
    @ViewBuilder
    func kodaFullColorCover() -> some View {
        if #available(iOSApplicationExtension 18.0, *) {
            self.widgetAccentedRenderingMode(.fullColor)
        } else {
            self
        }
    }
}

/// Sleek dark glass surface matching Yandex Music iOS 26 widgets (adapts cleanly to Clear/Tinted mode!)
private struct KodaDarkGlassSurface: View {
    @Environment(\.widgetRenderingMode) var renderingMode
    var body: some View {
        if renderingMode == .fullColor {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.125, green: 0.130, blue: 0.145),
                        Color(red: 0.075, green: 0.078, blue: 0.090)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [Color.white.opacity(0.06), Color.clear],
                    center: .topLeading,
                    startRadius: 4,
                    endRadius: 140
                )
            }
        } else {
            Color.clear
        }
    }
}

private struct KodaBrandMark: View {
    var size: CGFloat = 15
    var body: some View {
        Text("K")
            .font(.system(size: size, weight: .black, design: .rounded))
            .foregroundColor(.white.opacity(0.92))
    }
}

private struct KodaCoverTile: View {
    @Environment(\.widgetRenderingMode) var renderingMode
    let image: UIImage?
    let size: CGFloat
    let radius: CGFloat

    var body: some View {
        Group {
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .kodaFullColorCover()
                    .scaledToFill()
            } else if renderingMode == .fullColor {
                ZStack {
                    LinearGradient(
                        colors: [Color(white: 0.22), Color(white: 0.12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.32, weight: .semibold))
                        .foregroundColor(.white.opacity(0.45))
                }
            } else {
                // In iOS 18/26 Tinted/Clear mode, never draw an opaque fill (which turns solid white!)
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                    Image(systemName: "music.note")
                        .font(.system(size: size * 0.32, weight: .semibold))
                        .foregroundColor(.white.opacity(0.55))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 0.7)
        )
    }
}

// ==================== WIDGET 1: «МОЯ ВОЛНА» (2x2 Small — Exact Yandex Style) ====================
struct KodaWaveWidgetView: View {
    var entry: KodaTrackEntry
    var body: some View {
        ZStack {
            VStack {
                HStack {
                    Spacer()
                    KodaBrandMark(size: 16)
                }
                Spacer()
            }
            HStack(spacing: 7) {
                Image(systemName: "play.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                Text("Моя волна")
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
        }
        .padding(15)
        .kodaWidgetBg { KodaDarkGlassSurface() }
        .widgetURL(URL(string: "koda://wave")!)
    }
}

struct KodaWaveWidget: Widget {
    let kind = "KodaWaveWidget"
    var body: some WidgetConfiguration {
        let cfg = StaticConfiguration(kind: kind, provider: KodaWidgetProvider()) { entry in
            KodaWaveWidgetView(entry: entry)
        }
        .configurationDisplayName("Моя волна")
        .description("Включайте персональные рекомендации одним касанием.")
        .supportedFamilies([.systemSmall])
        if #available(iOSApplicationExtension 17.0, *) {
            return cfg.contentMarginsDisabled()
        } else {
            return cfg
        }
    }
}

// ==================== WIDGET 2: «ПРОДОЛЖИТЬ СЛУШАТЬ» (2x2 Small — Exact Yandex Photo!) ====================
struct KodaContinueWidgetView: View {
    var entry: KodaTrackEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                KodaCoverTile(image: entry.coverImage, size: 88, radius: 15)
                Spacer(minLength: 4)
                KodaBrandMark(size: 16)
            }
            Spacer(minLength: 8)
            Text(entry.title)
                .font(.system(size: 15.5, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
            Text(entry.artist)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.62))
                .lineLimit(1)
        }
        .padding(14)
        .kodaWidgetBg { KodaDarkGlassSurface() }
        .widgetURL(URL(string: "koda://open_player")!)
    }
}

struct KodaContinueWidget: Widget {
    let kind = "KodaContinueWidget"
    var body: some WidgetConfiguration {
        let cfg = StaticConfiguration(kind: kind, provider: KodaWidgetProvider()) { entry in
            KodaContinueWidgetView(entry: entry)
        }
        .configurationDisplayName("Продолжить слушать")
        .description("Включайте трек, на котором остановились.")
        .supportedFamilies([.systemSmall])
        if #available(iOSApplicationExtension 17.0, *) {
            return cfg.contentMarginsDisabled()
        } else {
            return cfg
        }
    }
}

// ==================== WIDGET 3: «НЕДАВНО ИГРАЛО» (4x2 Medium — Exact Yandex 4-Cover Shelf!) ====================
struct KodaRecentWidgetView: View {
    var entry: KodaTrackEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Вы недавно слушали")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                Spacer()
                KodaBrandMark(size: 16)
            }
            HStack(spacing: 10) {
                ForEach(0..<4, id: \.self) { idx in
                    Link(destination: URL(string: "koda://recent_\(idx)")!) {
                        let img = idx < entry.recentCovers.count ? entry.recentCovers[idx] : nil
                        KodaCoverTile(image: img ?? (idx == 0 ? entry.coverImage : nil), size: 68, radius: 14)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .kodaWidgetBg { KodaDarkGlassSurface() }
        .widgetURL(URL(string: "koda://open_player")!)
    }
}

struct KodaRecentWidget: Widget {
    let kind = "KodaRecentWidget"
    var body: some WidgetConfiguration {
        let cfg = StaticConfiguration(kind: kind, provider: KodaWidgetProvider()) { entry in
            KodaRecentWidgetView(entry: entry)
        }
        .configurationDisplayName("Недавно играло")
        .description("Выбирайте и включайте треки, которые недавно слушали.")
        .supportedFamilies([.systemMedium])
        if #available(iOSApplicationExtension 17.0, *) {
            return cfg.contentMarginsDisabled()
        } else {
            return cfg
        }
    }
}

// ==================== WIDGET 4: «ПЛЕЕР KODA» (4x2 Full Player Controls + Lock Screen) ====================
struct KodaPlayerWidgetView: View {
    @Environment(\.widgetFamily) var family
    @Environment(\.widgetRenderingMode) var renderingMode
    var entry: KodaTrackEntry
    var body: some View {
        if family == .systemMedium {
            HStack(spacing: 14) {
                Link(destination: URL(string: "koda://open_player")!) {
                    KodaCoverTile(image: entry.coverImage, size: 112, radius: 16)
                }
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("KODA")
                            .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(.white.opacity(0.55))
                        Spacer()
                        KodaBrandMark(size: 14)
                    }
                    Spacer(minLength: 4)
                    Link(destination: URL(string: "koda://open_player")!) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.title)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text(entry.artist)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white.opacity(0.66))
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                    HStack(spacing: 18) {
                        Link(destination: URL(string: "koda://widget_prev")!) {
                            Image(systemName: "backward.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white.opacity(0.88))
                        }
                        Link(destination: URL(string: "koda://widget_toggle")!) {
                            Image(systemName: entry.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(renderingMode == .fullColor ? .black : .white)
                                .frame(width: 40, height: 40)
                                .background(renderingMode == .fullColor ? Color.white : Color.white.opacity(0.16))
                                .clipShape(Circle())
                                .overlay(
                                    Circle().stroke(Color.white.opacity(renderingMode == .fullColor ? 0.0 : 0.32), lineWidth: 1.0)
                                )
                        }
                        Link(destination: URL(string: "koda://widget_next")!) {
                            Image(systemName: "forward.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white.opacity(0.88))
                        }
                        Spacer()
                    }
                }
            }
            .padding(15)
            .kodaWidgetBg { KodaDarkGlassSurface() }
            .widgetURL(URL(string: "koda://open_player")!)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: entry.isPlaying ? "waveform" : "music.note")
                        .font(.system(size: 10, weight: .bold))
                    Text("KODA")
                        .font(.system(size: 10, weight: .heavy))
                }
                .opacity(0.75)
                Text(entry.title).font(.system(size: 14, weight: .bold)).lineLimit(1)
                Text(entry.artist).font(.system(size: 12, weight: .medium)).opacity(0.8).lineLimit(1)
            }
            .kodaWidgetBg { Color.clear }
            .widgetURL(URL(string: "koda://open_player")!)
        }
    }
}

struct KodaPlayerWidget: Widget {
    let kind = "KodaPlayerWidget"
    private var families: [WidgetFamily] {
        if #available(iOSApplicationExtension 16.0, *) {
            return [.systemMedium, .accessoryRectangular]
        }
        return [.systemMedium]
    }
    var body: some WidgetConfiguration {
        let cfg = StaticConfiguration(kind: kind, provider: KodaWidgetProvider()) { entry in
            KodaPlayerWidgetView(entry: entry)
        }
        .configurationDisplayName("Плеер KODA")
        .description("Управление текущим треком и экран блокировки.")
        .supportedFamilies(families)
        if #available(iOSApplicationExtension 17.0, *) {
            return cfg.contentMarginsDisabled()
        } else {
            return cfg
        }
    }
}

@main
struct KodaWidgetBundle: WidgetBundle {
    var body: some Widget {
        KodaWaveWidget()
        KodaContinueWidget()
        KodaRecentWidget()
        KodaPlayerWidget()
    }
}
"""

def setup_ios_widget_extension():
    if not os.path.exists("ios/Runner"):
        return
    # 1. Write Runner.entitlements
    with open("ios/Runner/Runner.entitlements", "w", encoding="utf-8") as f:
        f.write(ENTITLEMENTS_XML)

    # 2. Write ios/KodaWidget/*
    os.makedirs("ios/KodaWidget", exist_ok=True)
    with open("ios/KodaWidget/KodaWidget.entitlements", "w", encoding="utf-8") as f:
        f.write(ENTITLEMENTS_XML)
    with open("ios/KodaWidget/Info.plist", "w", encoding="utf-8") as f:
        f.write(WIDGET_INFO_PLIST)
    if os.path.exists("ios/KodaWidget/KodaLiveActivityAttributes.swift"):
        os.remove("ios/KodaWidget/KodaLiveActivityAttributes.swift")
    with open("ios/KodaWidget/KodaWidget.swift", "w", encoding="utf-8") as f:
        f.write(WIDGET_SWIFT)
    print("Created ios/KodaWidget/* (SwiftUI WidgetKit Small/Medium/LockScreen + pure Apple native Dynamic Island)")

    # 3. Also patch SceneDelegate.swift if Flutter 3.47 generated UISceneDelegate!
    scene_path = "ios/Runner/SceneDelegate.swift"
    if os.path.exists(scene_path):
        sc = open(scene_path, "r", encoding="utf-8").read()
        if "KodaSystemPlugin" not in sc:
            sc_ext = """

extension SceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    for ctx in connectionOptions.urlContexts {
      _ = KodaSystemPlugin.handleIncomingUrl(ctx.url)
    }
    if let shortcut = connectionOptions.shortcutItem,
       let act = KodaSystemPlugin.mapShortcut(shortcut.type) {
      KodaSystemPlugin.dispatch(action: act)
    }
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    for ctx in URLContexts {
      _ = KodaSystemPlugin.handleIncomingUrl(ctx.url)
    }
    super.scene(scene, openURLContexts: URLContexts)
  }

  override func windowScene(
    _ windowScene: UIWindowScene,
    performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) {
    if let act = KodaSystemPlugin.mapShortcut(shortcutItem.type) {
      KodaSystemPlugin.dispatch(action: act)
      completionHandler(true)
      return
    }
    super.windowScene(windowScene, performActionFor: shortcutItem, completionHandler: completionHandler)
  }
}
"""
            # Change KodaSystemPlugin access from private -> internal in AppDelegate.swift so SceneDelegate can call it!
            if os.path.exists("ios/Runner/AppDelegate.swift"):
                ad = open("ios/Runner/AppDelegate.swift", "r", encoding="utf-8").read()
                ad = ad.replace("private final class KodaSystemPlugin", "final class KodaSystemPlugin", 1)
                open("ios/Runner/AppDelegate.swift", "w", encoding="utf-8").write(ad)
            open(scene_path, "w", encoding="utf-8").write(sc.rstrip() + "\n" + sc_ext)
            print("Patched ios/Runner/SceneDelegate.swift for iOS 26 UIScene Quick Actions & koda:// URLs")

    # 4. Find Ruby interpreter that has `xcodeproj` gem (bundled with CocoaPods on macOS!)
    add_rb = os.path.join(os.path.dirname(os.path.abspath(__file__)), "add_ios_widget.rb")
    if not os.path.exists(add_rb):
        add_rb = "scripts/add_ios_widget.rb"
    if not os.path.exists(add_rb) or not os.path.exists("ios/Runner.xcodeproj/project.pbxproj"):
        return

    ruby_attempts = []
    # 1. Parse Homebrew `pod` wrapper for GEM_HOME / GEM_PATH / real ruby executable!
    try:
        pod_bin = subprocess.check_output(["which", "pod"], stderr=subprocess.DEVNULL, text=True).strip()
        if pod_bin and os.path.exists(pod_bin):
            pod_txt = open(pod_bin, "r", encoding="utf-8", errors="ignore").read()
            env_pod = dict(os.environ)
            m_gh = re.search(r'GEM_HOME="([^"]+)"', pod_txt)
            m_gp = re.search(r'GEM_PATH="([^"]+)"', pod_txt)
            if m_gh:
                env_pod["GEM_HOME"] = m_gh.group(1)
            if m_gp:
                env_pod["GEM_PATH"] = m_gp.group(1)
            m_exec = re.search(r'exec\s+"([^"]*ruby[^"]*)"', pod_txt)
            if m_exec:
                ruby_attempts.append((m_exec.group(1), env_pod))
            ruby_attempts.append(("/opt/homebrew/opt/ruby/bin/ruby", env_pod))
            ruby_attempts.append(("ruby", env_pod))
            # Also scan Homebrew Cellar cocoapods libexec gems directly
            for cellar in ["/opt/homebrew/Cellar/cocoapods", "/usr/local/Cellar/cocoapods"]:
                if os.path.isdir(cellar):
                    for ver in sorted(os.listdir(cellar), reverse=True):
                        libexec = os.path.join(cellar, ver, "libexec")
                        if os.path.isdir(libexec):
                            e2 = dict(os.environ)
                            e2["GEM_HOME"] = libexec
                            e2["GEM_PATH"] = libexec
                            ruby_attempts.append(("/opt/homebrew/opt/ruby/bin/ruby", e2))
                            ruby_attempts.append(("/usr/bin/ruby", e2))
                            ruby_attempts.append(("ruby", e2))
    except Exception:
        pass

    for rb in ["/opt/homebrew/opt/ruby/bin/ruby", "/usr/local/opt/ruby/bin/ruby", "/usr/bin/ruby", "ruby"]:
        ruby_attempts.append((rb, dict(os.environ)))

    injected = False
    for rb, env_try in ruby_attempts:
        try:
            chk = subprocess.run([rb, "-e", "require 'xcodeproj'"], env=env_try, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if chk.returncode == 0:
                subprocess.run([rb, add_rb], env=env_try, check=True)
                injected = True
                break
        except Exception:
            continue

    if not injected:
        if os.environ.get("CI") or os.uname().sysname == "Darwin":
            raise RuntimeError("[patch_ios] FAILED to inject KodaWidgetExtension.appex: ruby/xcodeproj gem not found!")
        print("[patch_ios] Note: non-macOS test environment — ruby/xcodeproj runs on macOS CI runner")

setup_ios_widget_extension()
