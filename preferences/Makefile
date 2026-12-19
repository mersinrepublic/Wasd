include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = VeloWASDPrefs
VeloWASDPrefs_FILES = VeloPreferencesController.m
VeloWASDPrefs_INSTALL_PATH = /Library/PreferenceBundles
VeloWASDPrefs_CFLAGS = -fobjc-arc
VeloWASDPrefs_FRAMEWORKS = UIKit
VeloWASDPrefs_LDFLAGS = -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/bundle.mk
