#!/usr/bin/env python3
"""VELO WASD yerel dogrulama (macOS/Theos gerekmez).

Kapsam: plist'ler ayristirilabilir mi, workflow YAML gecerli mi,
istenen dosyalar var mi, Makefile tarif satirlari TAB ile mi basliyor,
ObjC kaynaklarinda parantez dengesi bozulmus mu.
Bu betik DERLEME yapmaz; derleme kaniti GitHub Actions'tir.
"""
import plistlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
failures = []
warnings = []

def check(cond, msg):
    print(("OK  " if cond else "FAIL") + " " + msg)
    if not cond:
        failures.append(msg)

required = [
    "Makefile", "control.plist", "VeloWASD.plist", "README.md", "LICENSE",
    ".github/workflows/build.yml",
    "control/Tweak.xm", "control/VeloOverlay.h", "control/VeloOverlay.m",
    "control/VeloKeyEngine.h", "control/VeloKeyEngine.m",
    "control/InputBackend.h",
    "control/KeyboardEventBackend.h", "control/KeyboardEventBackend.m",
    "control/BluetoothHIDBackend.h", "control/BluetoothHIDBackend.m",
    "control/UnsupportedBackend.h", "control/UnsupportedBackend.m",
    "control/VeloPrefs.h", "control/VeloPrefs.m",
    "control/VeloSettingsViewController.h", "control/VeloSettingsViewController.m",
    "preferences/Makefile", "preferences/VeloPreferencesController.h",
    "preferences/VeloPreferencesController.m", "preferences/Root.plist",
    "preferences/Info.plist",
    "layout/DEBIAN/control",
    "layout/Library/PreferenceLoader/Preferences/VeloWASDPrefs.plist",
    "docs/COMPATIBILITY.md", "docs/INSTALL.md",
]
for rel in required:
    check((ROOT / rel).is_file(), f"dosya var: {rel}")

plists = [
    "control.plist", "VeloWASD.plist", "preferences/Root.plist",
    "preferences/Info.plist",
    "layout/Library/PreferenceLoader/Preferences/VeloWASDPrefs.plist",
]
for rel in plists:
    p = ROOT / rel
    try:
        with p.open("rb") as f:
            plistlib.load(f)
        check(True, f"plist gecerli: {rel}")
    except Exception as e:  # noqa: BLE001
        check(False, f"plist GECERSIZ: {rel} -> {e}")

# control.plist icerik kontrolleri
try:
    with (ROOT / "control.plist").open("rb") as f:
        c = plistlib.load(f)
    check(c.get("Package") == "com.velo.wasd", "control.plist Package == com.velo.wasd")
    check(c.get("Architecture") == "iphoneos-arm64", "control.plist Architecture == iphoneos-arm64")
    check(c.get("Version") == "1.0.0", "control.plist Version == 1.0.0")
except Exception as e:  # noqa: BLE001
    check(False, f"control.plist okunamadi: {e}")

# Workflow YAML
wf = ROOT / ".github/workflows/build.yml"
try:
    import yaml  # type: ignore
    doc = yaml.safe_load(wf.read_text(encoding="utf-8"))
    check(isinstance(doc, dict) and "jobs" in doc, "build.yml YAML gecerli ve jobs var")
    # PyYAML, 'on' anahtarini True olarak ayristirir; varligini her iki haliyle de kabul et
    check(("on" in doc) or (True in doc), "build.yml tetikleyicisi var")
except ImportError:
    warnings.append("PyYAML kurulu degil; YAML yalnizca metin olarak kontrol edildi")
    text = wf.read_text(encoding="utf-8")
    for needle in ("runs-on: macos", "make package", "upload-artifact", "workflow_dispatch"):
        check(needle in text, f"build.yml icerir: {needle}")
except Exception as e:  # noqa: BLE001
    check(False, f"build.yml YAML hatasi: {e}")

# Makefile: tarif satiri gibi gorunen girintili satirlar TAB ile baslamali
for rel in ("Makefile", "preferences/Makefile"):
    lines = (ROOT / rel).read_text(encoding="utf-8").splitlines()
    bad = [i + 1 for i, ln in enumerate(lines)
           if ln.startswith("    ") and not ln.strip().startswith("#")]
    check(not bad, f"{rel}: girintili satirlar TAB/spaces sorunu yok (supheli: {bad})")
    if bad:
        warnings.append(f"{rel} satirlari kontrol edin: {bad}")

# ObjC kaynaklarinda kaba parantez dengesi (string yorumlari ayristirmadan!)
for p in sorted((ROOT / "control").glob("*.[hm]*")) + sorted((ROOT / "preferences").glob("*.[hm]*")):
    text = p.read_text(encoding="utf-8")
    for a, b, name in (("{", "}", "kume"), ("(", ")", "parantez"), ("[", "]", "koseli")):
        if text.count(a) != text.count(b):
            warnings.append(f"{p.relative_to(ROOT)}: {name} dengesi {text.count(a)} vs {text.count(b)} (string/comment icerigi dahil olabilir)")
    if "@end" not in text and ("@interface" in text or "@implementation" in text):
        check(False, f"{p.relative_to(ROOT)}: @interface/@implementation var ama @end yok")
    if "TODO" in text or "FIXME" in text:
        warnings.append(f"{p.relative_to(ROOT)}: TODO/FIXME iceriyor")

# Durustluk taramasi: "cihazda test edildi/calisti" iddiasi olmamali
for rel in ("README.md", "docs/COMPATIBILITY.md", "docs/INSTALL.md"):
    text = (ROOT / rel).read_text(encoding="utf-8").lower()
    for forbidden in ("cihazda dogrulandi ve calisiyor", "roblox'ta calisiyor", "roblox’ta calisiyor"):
        if forbidden in text:
            check(False, f"{rel}: yasakli kesin iddia bulundu: {forbidden}")

print()
for w in warnings:
    print("WARN " + w)
print(f"FAILURES: {len(failures)}")
sys.exit(1 if failures else 0)
