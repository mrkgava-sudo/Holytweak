ARCHS = arm64
TARGET = iphone:clang:latest:15.0

# Theos on Linux defaults to .so; the injector needs a Mach-O iOS dylib.
HolyTweak_LIBRARY_EXTENSION = .dylib

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = HolyTweak
HolyTweak_FILES = Tweak.m
HolyTweak_FRAMEWORKS = UIKit CoreMotion
HolyTweak_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Werror=return-type
HolyTweak_INSTALL_PATH = /usr/lib

include $(THEOS_MAKE_PATH)/library.mk
