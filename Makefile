ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SessionWiperTweak
SessionWiperTweak_FILES = Tweak.xm
SessionWiperTweak_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable -Wno-module-import-in-extern-c -Wno-incomplete-implementation
SessionWiperTweak_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore AdSupport Security
SessionWiperTweak_PRIVATE_FRAMEWORKS = IOKit
SessionWiperTweak_LIBRARIES = substrate

include $(THEOS_MAKE_PATH)/tweak.mk
