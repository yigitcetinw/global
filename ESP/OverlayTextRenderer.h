#pragma once

#import <Metal/Metal.h>
#include <string>
#include "imgui/imgui.h"
#import "../SDK.hpp"

void OverlayTextRendererSetDevice(id<MTLDevice> device);
void OverlayTextRendererLoadFont(ImGuiIO & IO, float FontSize);
void OverlayTextRendererDraw(ImDrawList * DrawList, float FontSize, const std::string & Text, float X, float Y, ImU32 Color, bool DrawBorder);
std::string OverlayTextRendererFStringToUTF8(const SDK::FString & Text);
