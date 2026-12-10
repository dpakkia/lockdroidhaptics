THEOS ?= $(HOME)/theos
THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LockDroidHaptics
LockDroidHaptics_FILES = Tweak.xm
LockDroidHaptics_FRAMEWORKS = Foundation UIKit
LockDroidHaptics_LIBRARIES = substrate
LockDroidHaptics_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
