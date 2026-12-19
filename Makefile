# VELO WASD — Theos Makefile
# Hedef: iPhoneos ARM64, rootless paketleme varsayilan.
# Deployment hedefi iOS 14.0 (GCVirtualController iOS 14+ ister).
# iOS 27 SDK'si gerekmez; derleme en guncel SDK ile yapilir ve
# binary iOS 14+ cihaza kurulur (bkz. docs/COMPATIBILITY.md).

TARGET := iphone:clang:latest:14.0
ARCHS = arm64
THEOS_PACKAGE_SCHEME ?= rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = VeloWASD
VeloWASD_FILES = control/Tweak.xm \
	control/VeloOverlay.m \
	control/VeloKeyEngine.m \
	control/KeyboardEventBackend.m \
	control/BluetoothHIDBackend.m \
	control/UnsupportedBackend.m \
	control/VeloPrefs.m \
	control/VeloSettingsViewController.m
VeloWASD_CFLAGS = -fobjc-arc -Wall -Wextra -Wno-unused-parameter
VeloWASD_FRAMEWORKS = UIKit GameController Foundation CoreGraphics QuartzCore
VeloWASD_LDFLAGS = -ldl

SUBPROJECTS += preferences

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
