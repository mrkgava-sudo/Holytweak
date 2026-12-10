ARCHS = arm64
TARGET = iphone:clang:latest:15.0

# macOS runner uses Apple's native codesign; the final injected app is re-signed by the injector.

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = HolyTweak
HolyTweak_FILES = Tweak.m
HolyTweak_FRAMEWORKS = UIKit CoreMotion QuartzCore
HolyTweak_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
HolyTweak_INSTALL_PATH = /usr/lib

include $(THEOS_MAKE_PATH)/library.mk
