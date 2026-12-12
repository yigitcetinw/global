NAME     = ESP
BUILD    = build
SDK_PATH = $(shell xcrun --sdk iphoneos --show-sdk-path)
CXX      = $(shell xcrun --sdk iphoneos -f clang++)

# ESP ve SDK klasörlerindeki tüm kaynak dosyaları otomatik bul
ESP_SRC   = $(wildcard ESP/*.mm ESP/*.cpp)
IMGUI_SRC = $(wildcard ESP/imgui/*.cpp ESP/imgui/*.mm ESP/imgui/backends/*.cpp ESP/imgui/backends/*.mm)
SDK_SRC   = $(wildcard SDK/*.cpp)

SOURCES  = $(ESP_SRC) $(IMGUI_SRC) $(SDK_SRC)

# Klasör yolları (Header aramaları için)
INCS     = -IESP -IESP/imgui -IESP/imgui/backends -ISDK

CXXFLAGS = -arch arm64 -isysroot $(SDK_PATH) -miphoneos-version-min=14.0 \
           -std=gnu++17 -fobjc-arc -O2 -w $(INCS) -DNDEBUG -fno-exceptions -fno-rtti

# Bağlanacak Kütüphaneler
LDFLAGS  = -dynamiclib -install_name @executable_path/$(NAME).dylib \
           -framework Foundation -framework UIKit -framework Metal \
           -framework MetalKit -framework QuartzCore -framework CoreGraphics \
           -framework AVFoundation -framework IOKit -framework Security \
           -framework CoreText -framework Accelerate -framework GLKit \
           -framework SystemConfiguration -framework GameController

all: $(BUILD)/$(NAME).dylib

$(BUILD)/$(NAME).dylib: $(SOURCES)
	mkdir -p $(BUILD)
	$(CXX) $(CXXFLAGS) $(LDFLAGS) $(SOURCES) -o $@
	codesign -f -s - $@

clean:
	rm -rf $(BUILD)
