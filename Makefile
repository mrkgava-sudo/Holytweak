ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = HolyTweak
HolyTweak_FILES = Tweak.m
HolyTweak_FRAMEWORKS = UIKit CoreMotion QuartzCore
HolyTweak_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
HolyTweak_INSTALL_PATH = /usr/lib

include $(THEOS_MAKE_PATH)/library.mk
