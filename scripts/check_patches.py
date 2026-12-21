"""Local, SDK-free smoke tests of native template patchers. Not a build test."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess, sys, plistlib, shutil
ROOT = Path(__file__).resolve().parents[1]

def put(root, path, text):
    p = root / path
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding='utf-8')
    return p

with TemporaryDirectory() as temp:
    root = Path(temp)
    put(root, 'android/app/src/main/AndroidManifest.xml', '<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application android:label="koda_native"><activity android:name=".MainActivity" /></application></manifest>')
    gradle = put(root, 'android/app/build.gradle.kts', 'android {\n namespace = "com.koda.koda_native"\n defaultConfig { applicationId = "com.koda.koda_native"; minSdk = flutter.minSdkVersion }\n}')
    props = put(root, 'android/gradle.properties', 'android.builtInKotlin=true\nandroid.newDsl=true\n')
    put(root, 'android/app/src/main/java/com/koda/koda_native/MainActivity.java', 'class MainActivity {}')
    for _ in range(2):
        subprocess.run([sys.executable, str(ROOT/'scripts/patch_android.py')], cwd=root, check=True)
    assert 'com.koda.player' in gradle.read_text()
    assert 'minSdk = 24' in gradle.read_text()
    for key in ('android.builtInKotlin', 'android.newDsl'):
        assert props.read_text().count(key+'=false') == 1
    assert (root/'android/app/src/main/java/com/koda/player/MainActivity.java').exists()
    print('ANDROID template patch: PASS (repeat execution)')
    info = root/'ios/Runner/Info.plist'
    info.parent.mkdir(parents=True, exist_ok=True)
    info.write_bytes(plistlib.dumps({'CFBundleName':'koda_native'}))
    put(root,'ios/Podfile',"# platform :ios, '13.0'\n")
    put(root,'ios/Runner.xcodeproj/project.pbxproj','IPHONEOS_DEPLOYMENT_TARGET = 13.0;\nPRODUCT_BUNDLE_IDENTIFIER = com.koda.kodaNative;\n')
    swift = put(root,'ios/Runner/AppDelegate.swift','import Flutter\nimport UIKit\nclass AppDelegate: FlutterAppDelegate {\n func setup() { GeneratedPluginRegistrant.register(with: self) }\n}\n')
    for _ in range(2):
        subprocess.run([sys.executable, str(ROOT/'scripts/patch_ios.py')], cwd=root, check=True)
    assert swift.read_text().count('KodaFxPlugin.register(with: self)') == 1
    assert 'com.koda.player/airplay' in swift.read_text()
    assert plistlib.loads(info.read_bytes())['UIBackgroundModes'] == ['audio']
    assert 'NSLocalNetworkUsageDescription' in plistlib.loads(info.read_bytes())
    if shutil.which('swiftc'):
        subprocess.run(['swiftc','-frontend','-parse',str(swift)],check=True)
        print('Swift syntax parse: PASS (no iOS SDK / typecheck)')
    print('IOS template patch: PASS (repeat execution)')
