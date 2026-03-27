TARGET := iphone:clang:latest:7.0
INSTALL_TARGET_PROCESSES = Hamster
THEOS_PACKAGE_SCHEME=roothide


ifeq ($(THEOS_PACKAGE_SCHEME),rootless)
THEOS_PACKAGE_DIR = rootless
else ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
THEOS_PACKAGE_DIR = roothide
else
THEOS_PACKAGE_DIR = rootful
endif

THEOS_DEVICE_IP = 192.168.1.109
THEOS_DEVICE_PORT = 22

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HamsterHook

HamsterHook_FILES = Tweak.xm
HamsterHook_CFLAGS = -fobjc-arc
HamsterHook_FRAMEWORKS = Foundation UIKit

include $(THEOS_MAKE_PATH)/tweak.mk
