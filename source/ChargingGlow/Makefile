ARCHS = arm64
TARGET = iphone:clang:latest:12.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ChargingGlow
ChargingGlow_FILES = Tweak.xm
ChargingGlow_FRAMEWORKS = UIKit
ChargingGlow_CFLAGS = -fobjc-arc

INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS_MAKE_PATH)/tweak.mk
