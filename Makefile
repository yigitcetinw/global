NAME     = ESP
BUILD    = build
SDK_PATH = $(shell xcrun --sdk iphoneos --show-sdk-path)
CXX      = $(shell xcrun --sdk iphoneos -f clang++)

# Kaynak dosyaları bul
ESP_SRC   = $(wildcard ESP/*.mm ESP/*.cpp)
IMGUI_SRC = $(wildcard ESP/imgui/*.cpp ESP/imgui/*.mm ESP/imgui/backends/*.cpp ESP/imgui/backends/*.mm)
SDK_SRC   = $(wildcard SDK/*.cpp)
SOURCES   = $(ESP_SRC) $(IMGUI_SRC) $(SDK_SRC)

# Object dosyalarını oluştur (build/obj/ altında)
OBJ_DIR = $(BUILD)/obj
OBJECTS = $(patsubst %.mm,$(OBJ_DIR)/%.o,$(patsubst %.cpp,$(OBJ_DIR)/%.o,$(SOURCES)))

INCS     = -IESP -IESP/imgui -IESP/imgui/backends -ISDK
CXXFLAGS = -arch arm64 -isysroot $(SDK_PATH) -miphoneos-version-min=14.0 \
           -std=gnu++17 -fobjc-arc -w $(INCS) -DNDEBUG -fno-exceptions -fno-rtti

LDFLAGS  = -dynamiclib -install_name @executable_path/$(NAME).dylib \
           -framework Foundation -framework UIKit -framework Metal \
           -framework MetalKit -framework QuartzCore -framework CoreGraphics \
           -framework AVFoundation -framework IOKit -framework Security \
           -framework CoreText -framework Accelerate -framework GLKit \
           -framework SystemConfiguration -framework GameController

all: $(BUILD)/$(NAME).dylib

# Dylib'i object dosyalarından oluştur
$(BUILD)/$(NAME).dylib: $(OBJECTS)
	mkdir -p $(BUILD)
	$(CXX) $(LDFLAGS) $(OBJECTS) -o $@
	codesign -f -s - $@

# Her bir .mm ve .cpp dosyası için ayrı derleme kuralı
$(OBJ_DIR)/%.o: %.mm
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -c $< -o $@

$(OBJ_DIR)/%.o: %.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -c $< -o $@

clean:
	rm -rf $(BUILD)
