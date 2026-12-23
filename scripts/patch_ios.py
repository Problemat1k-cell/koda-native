import os
import plistlib
import re

plist_path = "ios/Runner/Info.plist"
if os.path.exists(plist_path):
    with open(plist_path, "rb") as f:
        pl = plistlib.load(f)
    pl["CFBundleDisplayName"] = "KODA Music"
    pl["CFBundleName"] = "KODA Music"
    pl["UIBackgroundModes"] = ["audio"]
    pl["UIUserInterfaceStyle"] = "Dark"
    pl["UIStatusBarStyle"] = "UIStatusBarStyleLightContent"
    pl["UISupportedInterfaceOrientations"] = ["UIInterfaceOrientationPortrait"]
    pl["NSAppTransportSecurity"] = {"NSAllowsArbitraryLoads": True}
    pl["NSPhotoLibraryUsageDescription"] = "Выбор фото для аватара, баннера профиля и обложек релизов KODA"
    pl["NSCameraUsageDescription"] = "Съёмка фото для профиля KODA"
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
                "import ObjectiveC.runtime\n"
                "import os.lock\n"
            ) + src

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
    let output = -input + bufOut
    let nextVal = input + bufOut * 0.5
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

  // Stereo decorrelated Schroeder/Freeverb reverb lines (4 combs + 2 allpasses per channel)
  private var combsL: [KodaDelayLine] = []
  private var combsR: [KodaDelayLine] = []
  private var apsL: [KodaDelayLine] = []
  private var apsR: [KodaDelayLine] = []

  // Smooth 8D / 16D spatial LFO phase
  private var panPhase: Double = 0.0
  private var smoothWet: Float = 0.0

  func prepare(asbd: AudioStreamBasicDescription) {
    sampleRate = asbd.mSampleRate > 8000 ? asbd.mSampleRate : 44100.0
    isFloat = (asbd.mFormatFlags & kAudioFormatFlagIsFloat) != 0
    isNonInterleaved = (asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0
    channelCount = max(1, Int(asbd.mChannelsPerFrame))

    let scale = sampleRate / 44100.0
    let baseCombs = [1116, 1188, 1277, 1356]
    let baseAps = [556, 441]
    let spread = Int(23.0 * scale)

    combsL = baseCombs.map { KodaDelayLine(length: Int(Double($0) * scale)) }
    combsR = baseCombs.map { KodaDelayLine(length: Int(Double($0) * scale) + spread) }
    apsL = baseAps.map { KodaDelayLine(length: Int(Double($0) * scale)) }
    apsR = baseAps.map { KodaDelayLine(length: Int(Double($0) * scale) + spread) }

    appliedVersion = 0
    panPhase = 0
    smoothWet = 0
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

    if smoothWet > 0.004 && combsL.count == 4 && apsL.count == 2 {
      let monoIn = (l + r) * 0.14
      let fb: Float = 0.72 + smoothWet * 0.15
      let damp: Float = 0.30 - smoothWet * 0.08

      var wetL: Float = 0
      var wetR: Float = 0
      for ci in 0..<4 {
        wetL += combsL[ci].processComb(input: monoIn, feedback: fb, damp: damp)
        wetR += combsR[ci].processComb(input: monoIn, feedback: fb, damp: damp)
      }
      for ai in 0..<2 {
        wetL = apsL[ai].processAllpass(input: wetL)
        wetR = apsR[ai].processAllpass(input: wetR)
      }

      let dryGain: Float = 1.0 - smoothWet * 0.32
      let wetGain: Float = smoothWet * 0.68
      outL = l * dryGain + wetL * wetGain
      outR = r * dryGain + wetR * wetGain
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
"""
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
