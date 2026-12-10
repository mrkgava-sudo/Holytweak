ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = HolyTweak
HolyTweak_FILES = Tweak.xm
HolyTweak_FRAMEWORKS = UIKit CoreMotion QuartzCore
HolyTweak_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/tweak.mk
