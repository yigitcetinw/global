#import "OverlayTextRenderer.h"
#import <Foundation/Foundation.h>

#include <cfloat>
#include <cwchar>
#include <sys/types.h>
#include <vector>

static id<MTLDevice> gOverlayTextDevice = nil;

struct ArabicGlyphInfo {
  unichar Base;
  unichar Isolated;
  unichar Final;
  unichar Initial;
  unichar Medial;
  bool ConnectBefore;
  bool ConnectAfter;
};

static const ArabicGlyphInfo kArabicGlyphTable[] = {
  {0x0621, 0xFE80, 0xFE80, 0xFE80, 0xFE80, false, false},
  {0x0622, 0xFE81, 0xFE82, 0xFE81, 0xFE82, true, false},
  {0x0623, 0xFE83, 0xFE84, 0xFE83, 0xFE84, true, false},
  {0x0624, 0xFE85, 0xFE86, 0xFE85, 0xFE86, true, false},
  {0x0625, 0xFE87, 0xFE88, 0xFE87, 0xFE88, true, false},
  {0x0626, 0xFE89, 0xFE8A, 0xFE8B, 0xFE8C, true, true},
  {0x0627, 0xFE8D, 0xFE8E, 0xFE8D, 0xFE8E, true, false},
  {0x0628, 0xFE8F, 0xFE90, 0xFE91, 0xFE92, true, true},
  {0x0629, 0xFE93, 0xFE94, 0xFE93, 0xFE94, true, false},
  {0x062A, 0xFE95, 0xFE96, 0xFE97, 0xFE98, true, true},
  {0x062B, 0xFE99, 0xFE9A, 0xFE9B, 0xFE9C, true, true},
  {0x062C, 0xFE9D, 0xFE9E, 0xFE9F, 0xFEA0, true, true},
  {0x062D, 0xFEA1, 0xFEA2, 0xFEA3, 0xFEA4, true, true},
  {0x062E, 0xFEA5, 0xFEA6, 0xFEA7, 0xFEA8, true, true},
  {0x062F, 0xFEA9, 0xFEAA, 0xFEA9, 0xFEAA, true, false},
  {0x0630, 0xFEAB, 0xFEAC, 0xFEAB, 0xFEAC, true, false},
  {0x0631, 0xFEAD, 0xFEAE, 0xFEAD, 0xFEAE, true, false},
  {0x0632, 0xFEAF, 0xFEB0, 0xFEAF, 0xFEB0, true, false},
  {0x0633, 0xFEB1, 0xFEB2, 0xFEB3, 0xFEB4, true, true},
  {0x0634, 0xFEB5, 0xFEB6, 0xFEB7, 0xFEB8, true, true},
  {0x0635, 0xFEB9, 0xFEBA, 0xFEBB, 0xFEBC, true, true},
  {0x0636, 0xFEBD, 0xFEBE, 0xFEBF, 0xFEC0, true, true},
  {0x0637, 0xFEC1, 0xFEC2, 0xFEC3, 0xFEC4, true, true},
  {0x0638, 0xFEC5, 0xFEC6, 0xFEC7, 0xFEC8, true, true},
  {0x0639, 0xFEC9, 0xFECA, 0xFECB, 0xFECC, true, true},
  {0x063A, 0xFECD, 0xFECE, 0xFECF, 0xFED0, true, true},
  {0x0640, 0x0640, 0x0640, 0x0640, 0x0640, true, true},
  {0x0641, 0xFED1, 0xFED2, 0xFED3, 0xFED4, true, true},
  {0x0642, 0xFED5, 0xFED6, 0xFED7, 0xFED8, true, true},
  {0x0643, 0xFED9, 0xFEDA, 0xFEDB, 0xFEDC, true, true},
  {0x0644, 0xFEDD, 0xFEDE, 0xFEDF, 0xFEE0, true, true},
  {0x0645, 0xFEE1, 0xFEE2, 0xFEE3, 0xFEE4, true, true},
  {0x0646, 0xFEE5, 0xFEE6, 0xFEE7, 0xFEE8, true, true},
  {0x0647, 0xFEE9, 0xFEEA, 0xFEEB, 0xFEEC, true, true},
  {0x0648, 0xFEED, 0xFEEE, 0xFEED, 0xFEEE, true, false},
  {0x0649, 0xFEEF, 0xFEF0, 0xFEEF, 0xFEF0, true, false},
  {0x064A, 0xFEF1, 0xFEF2, 0xFEF3, 0xFEF4, true, true},
  {0x0671, 0xFB50, 0xFB51, 0xFB50, 0xFB51, true, false},
  {0x0679, 0xFB66, 0xFB67, 0xFB68, 0xFB69, true, true},
  {0x067E, 0xFB56, 0xFB57, 0xFB58, 0xFB59, true, true},
  {0x0686, 0xFB7A, 0xFB7B, 0xFB7C, 0xFB7D, true, true},
  {0x0688, 0xFB88, 0xFB89, 0xFB88, 0xFB89, true, false},
  {0x0691, 0xFB8C, 0xFB8D, 0xFB8C, 0xFB8D, true, false},
  {0x06A4, 0xFB6A, 0xFB6B, 0xFB6C, 0xFB6D, true, true},
  {0x06A9, 0xFB8E, 0xFB8F, 0xFB90, 0xFB91, true, true},
  {0x06AF, 0xFB92, 0xFB93, 0xFB94, 0xFB95, true, true},
  {0x06BA, 0xFB9E, 0xFB9F, 0xFB9E, 0xFB9F, true, false},
  {0x06BE, 0xFBAA, 0xFBAB, 0xFBAC, 0xFBAD, true, true},
  {0x06C0, 0xFBA4, 0xFBA5, 0xFBA4, 0xFBA5, true, false},
  {0x06C1, 0xFBA6, 0xFBA7, 0xFBA8, 0xFBA9, true, true},
  {0x06CC, 0xFBFC, 0xFBFD, 0xFBFE, 0xFBFF, true, true},
  {0x06D2, 0xFBAE, 0xFBAF, 0xFBAE, 0xFBAF, true, false},
  {0x06D3, 0xFBB0, 0xFBB1, 0xFBB0, 0xFBB1, true, false}
};

static NSString * UTF8ToNSString(const std::string & Text) {
  if (Text.empty()) {
    return @"";
  }

  NSString * Result = [[NSString alloc] initWithBytes: Text.data() length: Text.size() encoding: NSUTF8StringEncoding];
  if (!Result) {
    Result = [[NSString alloc] initWithCString: Text.c_str() encoding: NSUTF8StringEncoding];
  }
  return Result ?: @"";
}

static NSString * FStringToNSString(const SDK::FString & Text) {
  const wchar_t * WideText = Text.ToWString();
  if (!WideText) {
    return @"";
  }

  const size_t WideLength = std::wcslen(WideText);
  NSString * Result = [[NSString alloc] initWithBytes: WideText
                                               length: WideLength * sizeof(wchar_t)
                                             encoding: CFStringConvertEncodingToNSStringEncoding(kCFStringEncodingUTF32LE)];
  delete[] WideText;
  return Result ?: @"";
}

static std::string NSStringToUTF8String(NSString * Text) {
  if (!Text || Text.length == 0) {
    return std::string();
  }

  NSData * Data = [Text dataUsingEncoding: NSUTF8StringEncoding allowLossyConversion: NO];
  if (!Data || Data.length == 0) {
    return std::string();
  }

  return std::string(reinterpret_cast<const char *>(Data.bytes), Data.length);
}

static const ArabicGlyphInfo * GetArabicGlyphInfo(unichar Character) {
  const size_t Count = sizeof(kArabicGlyphTable) / sizeof(kArabicGlyphTable[0]);
  for (size_t Index = 0; Index < Count; ++Index) {
    if (kArabicGlyphTable[Index].Base == Character) {
      return &kArabicGlyphTable[Index];
    }
  }
  return nullptr;
}

static bool IsArabicDiacritic(unichar Character) {
  return (Character >= 0x0610 && Character <= 0x061A) ||
         (Character >= 0x064B && Character <= 0x065F) ||
         Character == 0x0670 ||
         (Character >= 0x06D6 && Character <= 0x06ED) ||
         (Character >= 0x08D3 && Character <= 0x08FF);
}

static bool IsStrongRTLChar(unichar Character) {
  if ((Character >= 0x0590 && Character <= 0x05FF) ||
      (Character >= 0x0600 && Character <= 0x08FF) ||
      (Character >= 0xFB1D && Character <= 0xFDFF) ||
      (Character >= 0xFE70 && Character <= 0xFEFF)) {
    return !((Character >= 0x0660 && Character <= 0x0669) || (Character >= 0x06F0 && Character <= 0x06F9));
  }
  return false;
}

static bool IsStrongLTRChar(unichar Character) {
  if ((Character >= 'A' && Character <= 'Z') ||
      (Character >= 'a' && Character <= 'z') ||
      (Character >= '0' && Character <= '9') ||
      (Character >= 0x0030 && Character <= 0x0040) ||
      (Character >= 0x0060 && Character <= 0x007E) ||
      (Character >= 0x00C0 && Character <= 0x02AF) ||
      (Character >= 0x1E00 && Character <= 0x1EFF) ||
      (Character >= 0x0660 && Character <= 0x0669) ||
      (Character >= 0x06F0 && Character <= 0x06F9)) {
    return true;
  }
  return false;
}

static bool ContainsRightToLeftScript(NSString * Text) {
  if (!Text || Text.length == 0) {
    return false;
  }
  for (NSUInteger Index = 0; Index < Text.length; ++Index) {
    if (IsStrongRTLChar([Text characterAtIndex: Index])) {
      return true;
    }
  }
  return false;
}

static bool CanLamAlefLigature(unichar Lam, unichar Alef) {
  return Lam == 0x0644 && (Alef == 0x0622 || Alef == 0x0623 || Alef == 0x0625 || Alef == 0x0627);
}

static unichar GetLamAlefLigature(unichar Alef, bool ConnectBefore) {
  switch (Alef) {
    case 0x0622:
      return ConnectBefore ? 0xFEF6 : 0xFEF5;
    case 0x0623:
      return ConnectBefore ? 0xFEF8 : 0xFEF7;
    case 0x0625:
      return ConnectBefore ? 0xFEFA : 0xFEF9;
    case 0x0627:
      return ConnectBefore ? 0xFEFC : 0xFEFB;
    default:
      return Alef;
  }
}

static bool CanConnect(const ArabicGlyphInfo * Previous, const ArabicGlyphInfo * Current) {
  return Previous && Current && Previous -> ConnectAfter && Current -> ConnectBefore;
}

static std::vector<unichar> ShapeArabicText(const std::vector<unichar> & Input) {
  std::vector<unichar> Output;
  Output.reserve(Input.size());

  for (size_t Index = 0; Index < Input.size(); ++Index) {
    const unichar Character = Input[Index];
    if (IsArabicDiacritic(Character)) {
      Output.push_back(Character);
      continue;
    }

    const ArabicGlyphInfo * CurrentInfo = GetArabicGlyphInfo(Character);
    if (!CurrentInfo) {
      Output.push_back(Character);
      continue;
    }

    ssize_t PreviousIndex = static_cast<ssize_t>(Index) - 1;
    while (PreviousIndex >= 0 && IsArabicDiacritic(Input[PreviousIndex])) {
      --PreviousIndex;
    }

    size_t NextIndex = Index + 1;
    while (NextIndex < Input.size() && IsArabicDiacritic(Input[NextIndex])) {
      ++NextIndex;
    }

    const ArabicGlyphInfo * PreviousInfo = PreviousIndex >= 0 ? GetArabicGlyphInfo(Input[PreviousIndex]) : nullptr;
    const ArabicGlyphInfo * NextInfo = NextIndex < Input.size() ? GetArabicGlyphInfo(Input[NextIndex]) : nullptr;
    const bool ConnectBefore = CanConnect(PreviousInfo, CurrentInfo);
    const bool ConnectAfter = CanConnect(CurrentInfo, NextInfo);

    if (NextIndex < Input.size() && CanLamAlefLigature(Character, Input[NextIndex])) {
      Output.push_back(GetLamAlefLigature(Input[NextIndex], ConnectBefore));
      Index = NextIndex;
      continue;
    }

    if (ConnectBefore && ConnectAfter && CurrentInfo -> Medial != 0) {
      Output.push_back(CurrentInfo -> Medial);
    } else if (ConnectBefore && CurrentInfo -> Final != 0) {
      Output.push_back(CurrentInfo -> Final);
    } else if (ConnectAfter && CurrentInfo -> Initial != 0) {
      Output.push_back(CurrentInfo -> Initial);
    } else {
      Output.push_back(CurrentInfo -> Isolated);
    }
  }

  return Output;
}

static unichar MirrorRTLCharacter(unichar Character) {
  switch (Character) {
    case '(':
      return ')';
    case ')':
      return '(';
    case '[':
      return ']';
    case ']':
      return '[';
    case '{':
      return '}';
    case '}':
      return '{';
    case '<':
      return '>';
    case '>':
      return '<';
    default:
      return Character;
  }
}

enum class TextDirection {
  Neutral,
  LTR,
  RTL
};

static TextDirection GetStrongDirection(unichar Character) {
  if (IsStrongRTLChar(Character)) {
    return TextDirection::RTL;
  }
  if (IsStrongLTRChar(Character)) {
    return TextDirection::LTR;
  }
  return TextDirection::Neutral;
}

static TextDirection ResolveNeutralDirection(const std::vector<unichar> & Text, size_t Index) {
  for (ssize_t Previous = static_cast<ssize_t>(Index) - 1; Previous >= 0; --Previous) {
    const TextDirection Direction = GetStrongDirection(Text[Previous]);
    if (Direction != TextDirection::Neutral) {
      return Direction;
    }
  }
  for (size_t Next = Index + 1; Next < Text.size(); ++Next) {
    const TextDirection Direction = GetStrongDirection(Text[Next]);
    if (Direction != TextDirection::Neutral) {
      return Direction;
    }
  }
  return TextDirection::LTR;
}

static bool IsArabicVisualChar(unichar Character) {
  return GetArabicGlyphInfo(Character) != nullptr ||
         IsArabicDiacritic(Character) ||
         (Character >= 0xFB50 && Character <= 0xFDFF) ||
         (Character >= 0xFE70 && Character <= 0xFEFF);
}

static bool IsArabicRunSeparator(unichar Character) {
  return Character == ' ' ||
         Character == '-' ||
         Character == '_' ||
         Character == 0x060C ||
         Character == 0x061B ||
         Character == 0x061F;
}

static bool HasArabicVisualNeighborLeft(const std::vector<unichar> & Text, size_t Index) {
  for (ssize_t Cursor = static_cast<ssize_t>(Index) - 1; Cursor >= 0; --Cursor) {
    const unichar Character = Text[Cursor];
    if (IsArabicDiacritic(Character)) {
      continue;
    }
    return IsArabicVisualChar(Character);
  }
  return false;
}

static bool HasArabicVisualNeighborRight(const std::vector<unichar> & Text, size_t Index) {
  for (size_t Cursor = Index + 1; Cursor < Text.size(); ++Cursor) {
    const unichar Character = Text[Cursor];
    if (IsArabicDiacritic(Character)) {
      continue;
    }
    return IsArabicVisualChar(Character);
  }
  return false;
}

static bool IsArabicRunCharacter(const std::vector<unichar> & Text, size_t Index) {
  const unichar Character = Text[Index];
  if (IsArabicVisualChar(Character)) {
    return true;
  }
  if (IsArabicRunSeparator(Character)) {
    return HasArabicVisualNeighborLeft(Text, Index) && HasArabicVisualNeighborRight(Text, Index);
  }
  return false;
}

static std::vector<unichar> ReverseArabicRun(const std::vector<unichar> & Run) {
  std::vector<std::vector<unichar>> Clusters;
  for (size_t Index = 0; Index < Run.size(); ++Index) {
    const unichar Character = Run[Index];
    if (IsArabicDiacritic(Character) && !Clusters.empty()) {
      Clusters.back().push_back(Character);
    } else {
      Clusters.push_back({Character});
    }
  }

  std::vector<unichar> Output;
  Output.reserve(Run.size());
  for (ssize_t ClusterIndex = static_cast<ssize_t>(Clusters.size()) - 1; ClusterIndex >= 0; --ClusterIndex) {
    std::vector<unichar> Cluster = Clusters[ClusterIndex];
    if (!Cluster.empty()) {
      Cluster[0] = MirrorRTLCharacter(Cluster[0]);
    }
    Output.insert(Output.end(), Cluster.begin(), Cluster.end());
  }
  return Output;
}

static std::vector<unichar> MakeVisualOrder(const std::vector<unichar> & ShapedText) {
  if (ShapedText.empty()) {
    return {};
  }

  std::vector<unichar> Visual;
  Visual.reserve(ShapedText.size());

  for (size_t Index = 0; Index < ShapedText.size();) {
    if (!IsArabicRunCharacter(ShapedText, Index)) {
      Visual.push_back(ShapedText[Index]);
      ++Index;
      continue;
    }

    size_t RunEnd = Index + 1;
    while (RunEnd < ShapedText.size() && IsArabicRunCharacter(ShapedText, RunEnd)) {
      ++RunEnd;
    }

    const std::vector<unichar> Run(ShapedText.begin() + Index, ShapedText.begin() + RunEnd);
    const std::vector<unichar> VisualRun = ReverseArabicRun(Run);
    Visual.insert(Visual.end(), VisualRun.begin(), VisualRun.end());
    Index = RunEnd;
  }

  return Visual;
}

static NSString * PrepareTextForImGui(NSString * Text) {
  if (!Text || Text.length == 0) {
    return @"";
  }

  NSString * LogicalText = [Text precomposedStringWithCanonicalMapping];
  if (!ContainsRightToLeftScript(LogicalText)) {
    return LogicalText;
  }

  std::vector<unichar> LogicalBuffer(LogicalText.length);
  [LogicalText getCharacters: LogicalBuffer.data() range: NSMakeRange(0, LogicalText.length)];
  const std::vector<unichar> ShapedBuffer = ShapeArabicText(LogicalBuffer);
  const std::vector<unichar> VisualBuffer = MakeVisualOrder(ShapedBuffer);
  if (VisualBuffer.empty()) {
    return LogicalText;
  }
  return [[NSString alloc] initWithCharacters: VisualBuffer.data() length: VisualBuffer.size()] ?: LogicalText;
}

std::string OverlayTextRendererFStringToUTF8(const SDK::FString & Text) {
  NSString * NativeText = FStringToNSString(Text);
  if (!NativeText || NativeText.length == 0) {
    return std::string();
  }
  return NSStringToUTF8String([NativeText precomposedStringWithCanonicalMapping]);
}

void OverlayTextRendererSetDevice(id<MTLDevice> device) {
  gOverlayTextDevice = device;
  (void) gOverlayTextDevice;
}

static bool TryAddOverlayFont(ImGuiIO & IO, const char * FontPath, float FontSize, const ImFontConfig & Config, const ImWchar * GlyphRanges) {
  if (!FontPath || FontPath[0] == '\0') {
    return false;
  }
  ImFontConfig LocalConfig = Config;
  return IO.Fonts -> AddFontFromFileTTF(FontPath, FontSize, & LocalConfig, GlyphRanges) != nullptr;
}

static const ImWchar * GetOverlayGlyphRanges(ImGuiIO & IO) {
  static ImVector<ImWchar> GlyphRanges;
  if (!GlyphRanges.empty()) {
    return GlyphRanges.Data;
  }

  ImFontGlyphRangesBuilder Builder;
  Builder.AddRanges(IO.Fonts -> GetGlyphRangesDefault());
  Builder.AddRanges(IO.Fonts -> GetGlyphRangesCyrillic());
  Builder.AddRanges(IO.Fonts -> GetGlyphRangesThai());
  Builder.AddRanges(IO.Fonts -> GetGlyphRangesVietnamese());
  Builder.AddRanges(IO.Fonts -> GetGlyphRangesChineseSimplifiedCommon());

  static const ImWchar ExtraRanges[] = {
    0x0100, 0x024F,
    0x0300, 0x036F,
    0x0590, 0x05FF,
    0x0600, 0x06FF,
    0x0750, 0x077F,
    0x08A0, 0x08FF,
    0x1E00, 0x1EFF,
    0x2000, 0x206F,
    0x20A0, 0x20CF,
    0x2100, 0x214F,
    0x2190, 0x21FF,
    0x2460, 0x24FF,
    0x25A0, 0x25FF,
    0x2600, 0x26FF,
    0x2700, 0x27BF,
    0xFB50, 0xFDFF,
    0xFE70, 0xFEFF,
    0
  };
  Builder.AddRanges(ExtraRanges);
  Builder.BuildRanges(& GlyphRanges);
  return GlyphRanges.Data;
}

void OverlayTextRendererLoadFont(ImGuiIO & IO, float FontSize) {
  IO.Fonts -> Flags |= ImFontAtlasFlags_NoPowerOfTwoHeight;
  IO.Fonts -> TexDesiredWidth = 4096;
  IO.Fonts -> TexGlyphPadding = 1;

  const ImWchar * GlyphRanges = GetOverlayGlyphRanges(IO);
  ImFontConfig BaseConfig;
  BaseConfig.OversampleH = 2;
  BaseConfig.OversampleV = 1;
  BaseConfig.PixelSnapH = true;
  BaseConfig.RasterizerMultiply = 1.08f;

  ImFont * BaseFont = nullptr;
  const char * BaseFontPaths[] = {
    "/System/Library/Fonts/CoreUI/SFUI-Regular.otf",
    "/System/Library/Fonts/Core/SFUI.ttf",
    "/System/Library/Fonts/LanguageSupport/PingFang.ttc",
    "/System/Library/Fonts/Cache/PingFang.ttc"
  };

  for (const char * FontPath : BaseFontPaths) {
    if ((BaseFont = IO.Fonts -> AddFontFromFileTTF(FontPath, FontSize, & BaseConfig, GlyphRanges))) {
      break;
    }
  }
  if (!BaseFont) {
    BaseFont = IO.Fonts -> AddFontDefault();
  }

  ImFontConfig MergeConfig = BaseConfig;
  MergeConfig.MergeMode = true;
  MergeConfig.GlyphMinAdvanceX = 0.0f;

  const char * FallbackFontPaths[] = {
    "/System/Library/Fonts/Core/GeezaPro.ttc",
    "/System/Library/Fonts/Core/Damascus.ttc",
    "/System/Library/Fonts/Core/ArialHB.ttc",
    "/System/Library/Fonts/Core/Apple Symbols.ttf"
  };

  for (const char * FontPath : FallbackFontPaths) {
    TryAddOverlayFont(IO, FontPath, FontSize, MergeConfig, GlyphRanges);
  }

  IO.FontDefault = BaseFont;
}

void OverlayTextRendererDraw(ImDrawList * DrawList, float FontSize, const std::string & Text, float X, float Y, ImU32 Color, bool DrawBorder) {
  NSString * NativeText = UTF8ToNSString(Text);
  if (!NativeText || NativeText.length == 0) {
    return;
  }

  const std::string PreparedText = NSStringToUTF8String(PrepareTextForImGui(NativeText));
  if (PreparedText.empty()) {
    return;
  }

  const ImVec2 TextSize = ImGui::GetFont() -> CalcTextSizeA(FontSize, FLT_MAX, 0.0f, PreparedText.c_str());
  const float CenteredX = X - (TextSize.x * 0.5f);
  if (DrawBorder) {
    for (int OffsetX = -1; OffsetX <= 1; ++OffsetX) {
      for (int OffsetY = -1; OffsetY <= 1; ++OffsetY) {
        if (OffsetX == 0 && OffsetY == 0) {
          continue;
        }
        DrawList -> AddText(nullptr, FontSize, ImVec2(CenteredX + OffsetX, Y + OffsetY), IM_COL32(0, 0, 0, 255), PreparedText.c_str());
      }
    }
  }
  DrawList -> AddText(nullptr, FontSize, ImVec2(CenteredX, Y), Color, PreparedText.c_str());
}
