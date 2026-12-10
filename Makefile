ARCHS = arm64
TARGET = iphone:clang:latest:15.0

# The dylib is embedded in and signed together with the target app later.
# Do not attempt Apple code signing on the Linux build host.
TARGET_CODESIGN = /usr/bin/true

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = HolyTweak
HolyTweak_FILES = Tweak.m
HolyTweak_FRAMEWORKS = UIKit CoreMotion QuartzCore
HolyTweak_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
HolyTweak_INSTALL_PATH = /usr/lib

include $(THEOS_MAKE_PATH)/library.mk
