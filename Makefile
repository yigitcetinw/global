ARCHS = arm64
DEBUG = 0
FINALPACKAGE = 1
FOR_RELEASE = 1

include $(THEOS)/makefiles/common.mk
TWEAK_NAME = SDK-IMGTEST



$(TWEAK_NAME)_FRAMEWORKS = IOKit  UIKit Foundation Security QuartzCore CoreGraphics CoreText  AVFoundation Accelerate GLKit SystemConfiguration GameController

$(TWEAK_NAME)_CCFLAGS = -w -std=gnu++14 -fno-rtti -fno-exceptions -DNDEBUG -Wno-module-import-in-extern-c
$(TWEAK_NAME)_CFLAGS = -w -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable -Wno-unused-value


$(TWEAK_NAME)_FILES = $(wildcard ESP/*.mm) $(wildcard ESP/*.cpp) $(wildcard ESP/imgui/*.mm) $(wildcard ESP/imgui/*.cpp) $(wildcard SDK/PUBGM_SAQER_Basic.cpp) $(wildcard SDK/PUBGM_SAQER_Basic_functions.cpp) $(wildcard SDK/PUBGM_SAQER_CoreUObject_functions.cpp) $(wildcard SDK/PUBGM_SAQER_Engine_functions.cpp) $(wildcard SDK/PUBGM_SAQER_ShadowTrackerExtra_functions.cpp)  $(wildcard SDK/PUBGM_SAQER_Client_functions.cpp)  $(wildcard SDK/PUBGM_SAQER_Gameplay_functions.cpp)

include $(THEOS_MAKE_PATH)/tweak.mk

