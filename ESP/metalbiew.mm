#import "metalbiew.h"
#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#import <mach-o/dyld.h>
#include <cmath>
#include <cfloat>
#include <string>
#include <vector>
#include "imgui/imgui.h"
#include "imgui/imgui_impl_metal.h"
#import "OverlayTextRenderer.h"

using namespace SDK;

static constexpr uint64_t kOffsetGName = 0x1054E7864;
static constexpr uint64_t kOffsetGObject = 0x10AEE2368;
static constexpr uint64_t kOffsetPersistentLevelActors = 0xa0;
static constexpr float kPi = 3.14159265358979323846f;
static constexpr float kMaxEspDistanceMeters = 400.0f;

static bool g_MenuVisible = true;
static ASTExtraPlayerCharacter * g_LocalPlayer = nullptr;
static ASTExtraPlayerController * g_PlayerController = nullptr;

struct sESPMenu {
  bool Line = false;
  bool Box = false;
  bool Skeleton = false;
  bool Health = false;
  bool Name = false;
  bool Nation = false;
  bool UID = false;
  bool Distance = false;
  bool Weapon = false;
  bool Aiming = false;
  bool Invincible = false;
  bool IgnoreBot = false;
  bool Count = false;
  bool GameInfo = false;
  bool TextBorder = true;
};

struct sConfig {
  sESPMenu ESPMenu {};
};

static sConfig g_Config {};

struct ProjectionContext {
  ASTExtraPlayerController * Controller = nullptr;
  float ScaleX = 1.0f;
  float ScaleY = 1.0f;
};

struct BoneConnection {
  const char * StartBone;
  const char * EndBone;
};

static constexpr BoneConnection kSkeletonBones[] = {
  { "Head", "neck_01" },
  { "neck_01", "pelvis" },
  { "neck_01", "upperarm_l" },
  { "neck_01", "upperarm_r" },
  { "upperarm_l", "lowerarm_l" },
  { "upperarm_r", "lowerarm_r" },
  { "lowerarm_l", "hand_l" },
  { "lowerarm_r", "hand_r" },
  { "pelvis", "thigh_l" },
  { "pelvis", "thigh_r" },
  { "thigh_l", "calf_l" },
  { "thigh_r", "calf_r" },
  { "calf_l", "foot_l" },
  { "calf_r", "foot_r" }
};

static void RenderESP(ImDrawList * draw_list, int ScreenWidth, int ScreenHeight);

#pragma mark - Window & View Helpers

static UIWindow * GetActiveOverlayWindow() {
  if (@available(iOS 13.0, *)) {
    for (UIScene * scene in UIApplication.sharedApplication.connectedScenes) {
      if (![scene isKindOfClass:UIWindowScene.class]) {
        continue;
      }
      UIWindowScene * windowScene = (UIWindowScene *)scene;
      if (windowScene.activationState != UISceneActivationStateForegroundActive) {
        continue;
      }
      for (UIWindow * candidate in windowScene.windows) {
        if (!candidate.hidden) {
          return candidate;
        }
      }
      if (windowScene.windows.count > 0) {
        return windowScene.windows.firstObject;
      }
    }
  }
  if (UIApplication.sharedApplication.keyWindow) {
    return UIApplication.sharedApplication.keyWindow;
  }
  return UIApplication.sharedApplication.windows.firstObject;
}

static CGFloat GetViewScale(MTKView * view) {
  CGFloat scale = view.contentScaleFactor;
  if (scale <= 0.0f && view.window.screen) {
    scale = view.window.screen.scale;
  }
  if (scale <= 0.0f) {
    scale = UIScreen.mainScreen.scale;
  }
  return scale > 0.0f ? scale : 1.0f;
}

static void UpdateDrawableSize(MTKView * view) {
  const CGFloat scale = GetViewScale(view);
  view.contentScaleFactor = scale;
  view.drawableSize = CGSizeMake(view.bounds.size.width * scale, view.bounds.size.height * scale);
}

#pragma mark - Math & Game Helpers

static uint64_t GetBaseAddress(const char * fileName) {
  const uint32_t imageCount = _dyld_image_count();
  for (uint32_t i = 0; i < imageCount; i++) {
    const char * imageName = _dyld_get_image_name(i);
    if (imageName && strstr(imageName, fileName)) {
      return static_cast<uint64_t>(_dyld_get_image_vmaddr_slide(i));
    }
  }
  return 0;
}

static uint64_t GetRealOffset(uint64_t offset) {
  return GetBaseAddress("ShadowTrackerExtra") + offset;
}

static TNameEntryArray * GetGNames() {
  using FnGetGNames = TNameEntryArray * (*)();
  const uintptr_t addr = static_cast<uintptr_t>(GetRealOffset(kOffsetGName));
  return reinterpret_cast<FnGetGNames>(addr)();
}

static UWorld * GetFullWorld() {
  static int cachedWorldIndex = 0;
  static TUObjectArray cachedObjects;

  if (!UObject::GUObjectArray) {
    return nullptr;
  }

  if (cachedWorldIndex == 0) {
    cachedObjects = UObject::GUObjectArray->ObjObjects;
    for (int i = 0; i < cachedObjects.Num(); i++) {
      UObject * obj = cachedObjects.GetByIndex(i);
      if (obj && obj->IsA(UEngine::StaticClass())) {
        UEngine * engine = static_cast<UEngine *>(obj);
        if (engine && engine->GameViewport && engine->GameViewport->World) {
          cachedWorldIndex = i;
          return engine->GameViewport->World;
        }
      }
    }
    return nullptr;
  }

  UObject * cachedObj = cachedObjects.GetByIndex(cachedWorldIndex);
  if (cachedObj && cachedObj->IsA(UEngine::StaticClass())) {
    UEngine * engine = static_cast<UEngine *>(cachedObj);
    if (engine && engine->GameViewport && engine->GameViewport->World) {
      return engine->GameViewport->World;
    }
  }

  cachedWorldIndex = 0;
  return nullptr;
}

static std::vector<AActor *> GetActors(UWorld * world) {
  std::vector<AActor *> actors;
  if (!world || !world->PersistentLevel) {
    return actors;
  }

  auto & actorArray = *reinterpret_cast<TArray<AActor *> *>(
      reinterpret_cast<uintptr_t>(world->PersistentLevel) + kOffsetPersistentLevelActors);

  actors.reserve(actorArray.Num());
  for (int i = 0; i < actorArray.Num(); i++) {
    AActor * actor = actorArray[i];
    if (actor) {
      actors.push_back(actor);
    }
  }
  return actors;
}

static bool IsBot(ASTExtraPlayerCharacter * player) {
  if (!player) {
    return false;
  }
  if (player->PlayerState) {
    return player->PlayerState->bIsABot;
  }
  return player->GetIsMLAIPlayer() || player->GetCharacterEnsure() || player->GetEnsure();
}

static FRotator ToRotator(const FVector & start, const FVector & target) {
  const float dx = target.X - start.X;
  const float dy = target.Y - start.Y;
  const float dz = target.Z - start.Z;
  const float hyp = std::sqrt((dx * dx) + (dy * dy));

  FRotator angle;
  angle.Pitch = -std::atan2(dz, hyp) * (180.0f / kPi);
  angle.Yaw = std::atan2(dy, dx) * (180.0f / kPi);
  angle.Roll = 0.0f;
  return angle;
}

static float NormalizeAngle(float angle) {
  while (angle < -180.0f) {
    angle += 360.0f;
  }
  while (angle > 180.0f) {
    angle -= 360.0f;
  }
  return angle;
}

static FRotator ClampRotatorAngles(FRotator rot) {
  rot.Pitch = NormalizeAngle(rot.Pitch);
  if (rot.Pitch < -75.0f) {
    rot.Pitch = -75.0f;
  } else if (rot.Pitch > 75.0f) {
    rot.Pitch = 75.0f;
  }
  rot.Yaw = NormalizeAngle(rot.Yaw);
  return rot;
}

static ProjectionContext MakeProjectionContext(ASTExtraPlayerController * controller, int screenWidth, int screenHeight) {
  ProjectionContext ctx { controller, 1.0f, 1.0f };
  if (!controller) {
    return ctx;
  }

  int viewportWidth = 0;
  int viewportHeight = 0;
  controller->GetViewportSize(&viewportWidth, &viewportHeight);
  if (viewportWidth > 0 && viewportHeight > 0) {
    ctx.ScaleX = static_cast<float>(screenWidth) / static_cast<float>(viewportWidth);
    ctx.ScaleY = static_cast<float>(screenHeight) / static_cast<float>(viewportHeight);
  }
  return ctx;
}

static bool ProjectWorldToOverlay(const ProjectionContext & ctx, const FVector & worldPos, FVector2D * outScreenPos) {
  if (!ctx.Controller || !outScreenPos) {
    return false;
  }

  FVector2D projected;
  if (!ctx.Controller->ProjectWorldLocationToScreen(worldPos, true, &projected)) {
    return false;
  }

  outScreenPos->X = projected.X * ctx.ScaleX;
  outScreenPos->Y = projected.Y * ctx.ScaleY;
  return true;
}

static bool IsBoneVisible(ASTExtraPlayerController * controller, AActor * cameraActor, const FVector & boneWorld) {
  if (!controller || !cameraActor) {
    return false;
  }
  return controller->LineOfSightTo(cameraActor, boneWorld, true);
}

static ImU32 GetBoneSegmentColor(bool startVisible, bool endVisible) {
  if (startVisible && endVisible) {
    return IM_COL32(0, 255, 0, 255);
  }
  if (startVisible || endVisible) {
    return IM_COL32(255, 165, 0, 255);
  }
  return IM_COL32(255, 0, 0, 255);
}

static bool IsPlayerAimingAtLocal(ASTExtraPlayerCharacter * player, ASTExtraPlayerCharacter * localPlayer) {
  if (!player || !localPlayer || !player->RootComponent || !localPlayer->RootComponent) {
    return false;
  }

  const FRotator enemyRot = ClampRotatorAngles(player->RootComponent->RelativeRotation);
  const FRotator lookAtLocal = ClampRotatorAngles(ToRotator(player->RootComponent->RelativeLocation, localPlayer->RootComponent->RelativeLocation));
  const float aimingFov = NormalizeAngle(lookAtLocal.Yaw - enemyRot.Yaw);
  return aimingFov <= 5.0f && aimingFov >= -5.0f;
}

static bool IsPlayerInvincibleState(ASTExtraPlayerCharacter * player) {
  return player ? player->IsInvincible : false;
}

static void ResetGuestAccountData() {
  NSArray * paths = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES);
  if (paths.count == 0) {
    return;
  }

  NSString * preferencesDirectory = [paths.firstObject stringByAppendingPathComponent:@"Preferences"];
  NSFileManager * fileManager = [NSFileManager defaultManager];
  NSError * error = nil;

  if (![fileManager fileExistsAtPath:preferencesDirectory]) {
    if (![fileManager createDirectoryAtPath:preferencesDirectory withIntermediateDirectories:NO attributes:nil error:&error]) {
      NSLog(@"Error creating Preferences directory: %@", error.localizedDescription);
      return;
    }
  }

  NSString * bundleIdentifier = [[NSBundle mainBundle] bundleIdentifier] ?: @"com.unknown.app";
  NSString * uuidString = [[NSUUID UUID] UUIDString];
  NSString * plistPath = [preferencesDirectory stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.plist", bundleIdentifier]];
  NSString * loginResultPath = [preferencesDirectory stringByAppendingPathComponent:@"loginResult.plist"];

  [fileManager removeItemAtPath:plistPath error:nil];
  [fileManager removeItemAtPath:loginResultPath error:nil];

  NSMutableDictionary * preferencesDict = [NSMutableDictionary dictionaryWithDictionary:@{
    @"com.tencent.imsdk.gid.1320": uuidString,
    @"Engine/Privacy/AnonymousID": [NSString stringWithFormat:@"{%@}", uuidString],
    @"kLinkSessionUUID": uuidString,
    @"kUniqueSessionUUID": uuidString
  }];

  [preferencesDict writeToFile:plistPath atomically:YES];
}

#pragma mark - Overlay View & Controller

@interface PASSTHROUGHVIEW : MTKView
@end

@implementation PASSTHROUGHVIEW
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
  UIView * hitView = [super hitTest:point withEvent:event];
  if (hitView == self) {
    if (!ImGui::GetCurrentContext()) {
      return nil;
    }
    ImGuiIO & io = ImGui::GetIO();
    io.MousePos = ImVec2(point.x, point.y);
    return io.WantCaptureMouse ? self : nil;
  }
  return hitView;
}
@end

@interface metalbiew () <MTKViewDelegate>
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, strong) id<MTLCommandQueue> commandQueue;
@end

@implementation metalbiew

- (MTKView *)mtkView {
  return (MTKView *)self.view;
}

- (void)loadView {
  PASSTHROUGHVIEW * v = [[PASSTHROUGHVIEW alloc] initWithFrame:UIScreen.mainScreen.bounds];
  v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  v.opaque = NO;
  v.framebufferOnly = NO;
  v.multipleTouchEnabled = NO;
  v.exclusiveTouch = YES;
  v.autoResizeDrawable = YES;
  v.enableSetNeedsDisplay = NO;
  v.paused = NO;
  v.preferredFramesPerSecond = 60;
  self.view = v;
}

- (void)viewDidLoad {
  [super viewDidLoad];
  self.mtkView.device = self.device;
  self.mtkView.delegate = self;
  self.mtkView.clearColor = MTLClearColorMake(0, 0, 0, 0);
  self.mtkView.backgroundColor = [UIColor clearColor];
  self.mtkView.clipsToBounds = YES;

  NSNotificationCenter * center = NSNotificationCenter.defaultCenter;
  [center addObserver:self selector:@selector(handleApplicationWillResignActive:) name:UIApplicationWillResignActiveNotification object:nil];
  [center addObserver:self selector:@selector(handleApplicationWillEnterForeground:) name:UIApplicationWillEnterForegroundNotification object:nil];
  [center addObserver:self selector:@selector(handleApplicationDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
  [center addObserver:self selector:@selector(handleApplicationDidEnterBackground:) name:UIApplicationDidEnterBackgroundNotification object:nil];

  [self restoreOverlayInteractionState];
}

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil {
  self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
  if (!self) {
    return nil;
  }
  _device = MTLCreateSystemDefaultDevice();
  if (!_device) {
    abort();
  }
  OverlayTextRendererSetDevice(_device);
  _commandQueue = [_device newCommandQueue];
  return self;
}

- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  self.mtkView.frame = self.view.bounds;
  UpdateDrawableSize(self.mtkView);
}

- (void)resetImGuiTouchState {
  if (!ImGui::GetCurrentContext()) {
    return;
  }
  ImGuiIO & io = ImGui::GetIO();
  io.MouseDown[0] = false;
  io.MouseDown[1] = false;
  io.MouseDown[2] = false;
  io.MousePos = ImVec2(-FLT_MAX, -FLT_MAX);
}

- (void)restoreOverlayInteractionState {
  UIWindow * window = GetActiveOverlayWindow();
  if (!window) {
    return;
  }

  if (self.view.superview != window) {
    [self.view removeFromSuperview];
    self.view.frame = window.bounds;
    self.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [window addSubview:self.view];
  } else {
    self.view.frame = window.bounds;
    [window bringSubviewToFront:self.view];
  }

  self.view.hidden = NO;
  self.view.userInteractionEnabled = g_MenuVisible;
  UpdateDrawableSize(self.mtkView);
  [self resetImGuiTouchState];
}

- (void)drawMenu {
  if (!g_MenuVisible) {
    return;
  }

  const CGFloat menuWidth = 430.0f;
  const CGFloat menuHeight = 350.0f;
  const CGFloat x = (self.view.bounds.size.width - menuWidth) * 0.5f;
  const CGFloat y = (self.view.bounds.size.height - menuHeight) * 0.5f;

  ImGui::SetNextWindowPos(ImVec2(x, y), ImGuiCond_FirstUseEver);
  ImGui::SetNextWindowSize(ImVec2(menuWidth, menuHeight), ImGuiCond_Once);

  if (!ImGui::Begin("S2G", &g_MenuVisible)) {
    ImGui::End();
    return;
  }

  if (ImGui::BeginTabBar("##menutabs")) {
    if (ImGui::BeginTabItem("Visual")) {
      ImGui::BeginChild("##visualchild", ImVec2(0.0f, 0.0f), false, ImGuiWindowFlags_AlwaysVerticalScrollbar);
      ImGui::Columns(3, "##visualgrid", false);

      struct MenuToggle {
        const char * label;
        bool * value;
      };

      MenuToggle toggles[] = {
        { "Line", &g_Config.ESPMenu.Line },
        { "Box", &g_Config.ESPMenu.Box },
        { "Skeleton", &g_Config.ESPMenu.Skeleton },
        { "Health", &g_Config.ESPMenu.Health },
        { "Name", &g_Config.ESPMenu.Name },
        { "Nation", &g_Config.ESPMenu.Nation },
        { "UID", &g_Config.ESPMenu.UID },
        { "Distance", &g_Config.ESPMenu.Distance },
        { "Weapon", &g_Config.ESPMenu.Weapon },
        { "Aiming", &g_Config.ESPMenu.Aiming },
        { "Invincible", &g_Config.ESPMenu.Invincible },
        { "Ignore Bot", &g_Config.ESPMenu.IgnoreBot },
        { "Count", &g_Config.ESPMenu.Count },
        { "Game Info", &g_Config.ESPMenu.GameInfo },
        { "Text Border", &g_Config.ESPMenu.TextBorder }
      };

      for (const auto & toggle : toggles) {
        ImGui::Checkbox(toggle.label, toggle.value);
        ImGui::NextColumn();
      }

      ImGui::Columns(1);
      ImGui::EndChild();
      ImGui::EndTabItem();
    }

    if (ImGui::BeginTabItem("Settings")) {
      if (ImGui::Button("Reset Guest")) {
        ResetGuestAccountData();
      }
      ImGui::EndTabItem();
    }

    ImGui::EndTabBar();
  }

  ImGui::End();
}

- (void)drawInMTKView:(MTKView *)view {
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO & io = ImGui::GetIO();
    ImGui::StyleColorsDark();
    OverlayTextRendererLoadFont(io, 15.f);
    ImGui_ImplMetal_Init(self.device);
  });

  const CGFloat framebufferScale = GetViewScale(view);
  view.contentScaleFactor = framebufferScale;
  view.drawableSize = CGSizeMake(view.bounds.size.width * framebufferScale, view.bounds.size.height * framebufferScale);
  self.view.userInteractionEnabled = g_MenuVisible;

  ImGuiIO & io = ImGui::GetIO();
  io.DisplaySize = ImVec2(view.bounds.size.width, view.bounds.size.height);
  io.DisplayFramebufferScale = ImVec2(framebufferScale, framebufferScale);
  const float fps = view.preferredFramesPerSecond > 0 ? static_cast<float>(view.preferredFramesPerSecond) : 60.0f;
  io.DeltaTime = 1.0f / fps;

  id<MTLCommandBuffer> commandBuffer = [self.commandQueue commandBuffer];
  MTLRenderPassDescriptor * renderPassDescriptor = view.currentRenderPassDescriptor;
  if (renderPassDescriptor != nil) {
    id<MTLRenderCommandEncoder> renderEncoder = [commandBuffer renderCommandEncoderWithDescriptor:renderPassDescriptor];

    ImGui_ImplMetal_NewFrame(renderPassDescriptor);
    ImGui::NewFrame();

    RenderESP(ImGui::GetBackgroundDrawList(), static_cast<int>(io.DisplaySize.x), static_cast<int>(io.DisplaySize.y));
    [self drawMenu];

    ImGui::Render();
    ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(), commandBuffer, renderEncoder);

    [renderEncoder endEncoding];
    [commandBuffer presentDrawable:view.currentDrawable];
  }

  [commandBuffer commit];
}

- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {
  UpdateDrawableSize(view);
}

#pragma mark - Interaction

- (void)handleApplicationWillResignActive:(NSNotification *)notification {
  [self resetImGuiTouchState];
}

- (void)handleApplicationWillEnterForeground:(NSNotification *)notification {
  [self restoreOverlayInteractionState];
}

- (void)handleApplicationDidBecomeActive:(NSNotification *)notification {
  [self restoreOverlayInteractionState];
}

- (void)handleApplicationDidEnterBackground:(NSNotification *)notification {
  [self resetImGuiTouchState];
}

- (void)updateIOWithTouchEvent:(UIEvent *)event {
  if (!ImGui::GetCurrentContext()) {
    return;
  }
  ImGuiIO & io = ImGui::GetIO();
  UITouch * anyTouch = event.allTouches.anyObject;
  if (!anyTouch) {
    io.MouseDown[0] = false;
    return;
  }

  const CGPoint touchLocation = [anyTouch locationInView:self.view];
  io.MousePos = ImVec2(touchLocation.x, touchLocation.y);

  BOOL hasActiveTouch = NO;
  for (UITouch * touch in event.allTouches) {
    if (touch.phase != UITouchPhaseEnded && touch.phase != UITouchPhaseCancelled) {
      hasActiveTouch = YES;
      break;
    }
  }
  io.MouseDown[0] = hasActiveTouch;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
  [self updateIOWithTouchEvent:event];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
  [self updateIOWithTouchEvent:event];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
  [self updateIOWithTouchEvent:event];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
  [self updateIOWithTouchEvent:event];
}

- (void)dealloc {
  [NSNotificationCenter.defaultCenter removeObserver:self];
}

@end

#pragma mark - ESP Rendering

static void RenderPlayerESP(ImDrawList * draw_list,
                            const ProjectionContext & projection,
                            ASTExtraPlayerCharacter * player,
                            ASTExtraPlayerCharacter * localPlayer,
                            ASTExtraPlayerController * controller,
                            AActor * cameraActor,
                            float distanceMeters,
                            bool isBot,
                            int screenWidth) {
  const FVector headWorld = player->GetBonePos("Head", {});
  const FVector rootWorld = player->GetBonePos("Root", {});

  FVector2D headScreen;
  FVector2D rootScreen;
  if (!ProjectWorldToOverlay(projection, headWorld, &headScreen) ||
      !ProjectWorldToOverlay(projection, rootWorld, &rootScreen)) {
    return;
  }

  const float currentHealth = player->Health <= 0.0f ? player->NearDeathBreath : player->Health;
  float maxHealth = player->GetHPBarHealthMax();
  if (maxHealth <= 0.0f) {
    maxHealth = currentHealth > 100.0f ? currentHealth : 100.0f;
  }

  const bool isVisible = cameraActor
      ? controller->LineOfSightTo(cameraActor, headWorld, true)
      : controller->LineOfSightTo(player, { 0, 0, 0 }, true);
  const bool isInvincible = IsPlayerInvincibleState(player);
  const bool isAiming = g_Config.ESPMenu.Aiming && localPlayer && IsPlayerAimingAtLocal(player, localPlayer);

  const ImU32 visibilityColor = isInvincible
      ? IM_COL32(255, 255, 0, 255)
      : (isVisible ? IM_COL32(0, 255, 0, 255) : IM_COL32(255, 0, 0, 255));

  const float height = std::fabs(headScreen.Y - rootScreen.Y);
  const float width = height * 0.65f;
  const float left = headScreen.X - (width * 0.5f);
  const float right = headScreen.X + (width * 0.5f);
  const float top = headScreen.Y;
  const float bottom = rootScreen.Y;

  if (g_Config.ESPMenu.Line) {
    draw_list->AddLine(ImVec2(screenWidth * 0.5f, 0.0f), ImVec2(headScreen.X, headScreen.Y - 7.0f), visibilityColor, 1.0f);
  }

  if (g_Config.ESPMenu.Box) {
    draw_list->AddRect(ImVec2(left, top), ImVec2(right, bottom), visibilityColor, 0.0f, 0, 1.2f);
  }

  if (g_Config.ESPMenu.Health && maxHealth > 0.0f) {
    const float ratio = std::max(0.0f, std::min(1.0f, currentHealth / maxHealth));
    const float barWidth = 4.0f;
    const float barX = left - barWidth - 3.0f;
    draw_list->AddRectFilled(ImVec2(barX, top), ImVec2(barX + barWidth, bottom), IM_COL32(0, 0, 0, 180));
    draw_list->AddRectFilled(ImVec2(barX, bottom - (height * ratio)), ImVec2(barX + barWidth, bottom), IM_COL32(0, 255, 0, 255));
  }

  if (g_Config.ESPMenu.Weapon) {
    std::string weaponText = "Fist";
    if (player->WeaponManagerComponent && player->WeaponManagerComponent->CurrentWeaponReplicated) {
      weaponText = OverlayTextRendererFStringToUTF8(player->WeaponManagerComponent->CurrentWeaponReplicated->GetWeaponName());
      if (weaponText.empty()) {
        weaponText = "Fist";
      }
    }
    const ImU32 weaponColor = weaponText == "Fist" ? IM_COL32(0, 255, 0, 255) : IM_COL32(255, 255, 0, 255);
    OverlayTextRendererDraw(draw_list, 16.0f, weaponText, headScreen.X, headScreen.Y - 22.0f, weaponColor, g_Config.ESPMenu.TextBorder);
  }

  if (g_Config.ESPMenu.Skeleton) {
    for (const auto & conn : kSkeletonBones) {
      const FVector startWorld = (std::strcmp(conn.StartBone, "Head") == 0)
          ? headWorld
          : player->GetBonePos(conn.StartBone, {});
      const FVector endWorld = player->GetBonePos(conn.EndBone, {});

      FVector2D startScreen;
      FVector2D endScreen;
      if (!ProjectWorldToOverlay(projection, startWorld, &startScreen) ||
          !ProjectWorldToOverlay(projection, endWorld, &endScreen)) {
        continue;
      }

      const bool startVis = cameraActor ? IsBoneVisible(controller, cameraActor, startWorld) : isVisible;
      const bool endVis = cameraActor ? IsBoneVisible(controller, cameraActor, endWorld) : isVisible;
      draw_list->AddLine(ImVec2(startScreen.X, startScreen.Y), ImVec2(endScreen.X, endScreen.Y), GetBoneSegmentColor(startVis, endVis), 1.0f);
    }
  }

  float textOffsetY = 6.0f;
  if (g_Config.ESPMenu.Name || (g_Config.ESPMenu.Nation && !isBot)) {
    std::string label;
    if (g_Config.ESPMenu.Name) {
      label += isBot ? "Bot" : OverlayTextRendererFStringToUTF8(player->PlayerName);
    }
    if (g_Config.ESPMenu.Name && g_Config.ESPMenu.Nation && !isBot) {
      label += " - ";
    }
    if (g_Config.ESPMenu.Nation && !isBot) {
      label += OverlayTextRendererFStringToUTF8(player->Nation);
    }
    const ImU32 nameColor = currentHealth > 0.0f
        ? (isBot ? IM_COL32(0, 200, 255, 255) : IM_COL32(255, 255, 0, 255))
        : IM_COL32(255, 255, 255, 255);
    OverlayTextRendererDraw(draw_list, 16.0f, label, rootScreen.X, rootScreen.Y + textOffsetY, nameColor, g_Config.ESPMenu.TextBorder);
    textOffsetY += 16.0f;
  }

  if (g_Config.ESPMenu.UID && !isBot) {
    OverlayTextRendererDraw(draw_list, 16.0f, OverlayTextRendererFStringToUTF8(player->PlayerUID), rootScreen.X, rootScreen.Y + textOffsetY, IM_COL32(255, 255, 255, 255), g_Config.ESPMenu.TextBorder);
    textOffsetY += 16.0f;
  }

  if (g_Config.ESPMenu.Distance) {
    OverlayTextRendererDraw(draw_list, 16.0f, std::to_string(static_cast<int>(distanceMeters)) + "m", rootScreen.X, rootScreen.Y + textOffsetY, IM_COL32(255, 255, 255, 255), g_Config.ESPMenu.TextBorder);
    textOffsetY += 16.0f;
  }

  if (isAiming) {
    OverlayTextRendererDraw(draw_list, 16.0f, "AIMING", rootScreen.X, rootScreen.Y + textOffsetY, IM_COL32(255, 0, 0, 255), g_Config.ESPMenu.TextBorder);
    textOffsetY += 16.0f;
  }

  if (g_Config.ESPMenu.Invincible && isInvincible) {
    OverlayTextRendererDraw(draw_list, 16.0f, "INVINCIBLE", rootScreen.X, rootScreen.Y + textOffsetY, IM_COL32(255, 255, 0, 255), g_Config.ESPMenu.TextBorder);
  }
}

static void RenderESP(ImDrawList * draw_list, int ScreenWidth, int ScreenHeight) {
  UWorld * world = GetFullWorld();
  if (!world) {
    return;
  }

  std::vector<AActor *> allActors = GetActors(world);
  if (allActors.empty()) {
    return;
  }

  ASTExtraPlayerController * controller = nullptr;
  if (world->NetDriver && world->NetDriver->ServerConnection) {
    controller = static_cast<ASTExtraPlayerController *>(world->NetDriver->ServerConnection->PlayerController);
  }
  if (!controller || !controller->RootComponent) {
    return;
  }

  ASTExtraPlayerCharacter * localPlayer = nullptr;
  for (AActor * actor : allActors) {
    if (actor && actor->IsA(ASTExtraPlayerCharacter::StaticClass())) {
      ASTExtraPlayerCharacter * candidate = static_cast<ASTExtraPlayerCharacter *>(actor);
      if (candidate->PlayerKey == controller->PlayerKey) {
        localPlayer = candidate;
        break;
      }
    }
  }

  if (!localPlayer) {
    if (controller->AcknowledgedPawn && controller->AcknowledgedPawn->IsA(ASTExtraPlayerCharacter::StaticClass())) {
      localPlayer = static_cast<ASTExtraPlayerCharacter *>(controller->AcknowledgedPawn);
    } else if (controller->Character && controller->Character->IsA(ASTExtraPlayerCharacter::StaticClass())) {
      localPlayer = static_cast<ASTExtraPlayerCharacter *>(controller->Character);
    }
  }

  AActor * localDistanceActor = localPlayer ? static_cast<AActor *>(localPlayer) : static_cast<AActor *>(controller);
  AActor * cameraActor = controller->PlayerCameraManager ? static_cast<AActor *>(controller->PlayerCameraManager) : nullptr;
  const ProjectionContext projection = MakeProjectionContext(controller, ScreenWidth, ScreenHeight);

  int totalPlayers = 0;
  int totalBots = 0;
  int totalTeams = 0;
  int realPlayers = 0;
  int alivePlayerNum = 0;
  float matchTime = 0.0f;

  for (AActor * actor : allActors) {
    if (!actor) {
      continue;
    }

    if (actor->IsA(ASTExtraPlayerCharacter::StaticClass())) {
      ASTExtraPlayerCharacter * player = static_cast<ASTExtraPlayerCharacter *>(actor);
      if (player == localPlayer ||
          player->PlayerKey == controller->PlayerKey ||
          player->TeamID == controller->TeamID ||
          player->bDead ||
          player->bHidden ||
          !player->RootComponent) {
        continue;
      }

      const float distanceMeters = player->GetDistanceTo(localDistanceActor) / 100.0f;
      if (distanceMeters > kMaxEspDistanceMeters) {
        continue;
      }

      const bool isBot = IsBot(player);
      if (g_Config.ESPMenu.IgnoreBot && isBot) {
        continue;
      }

      if (isBot) {
        totalBots++;
      } else {
        totalPlayers++;
      }

      RenderPlayerESP(draw_list, projection, player, localPlayer, controller, cameraActor, distanceMeters, isBot, ScreenWidth);
    } else if (actor->IsA(ASTExtraGameStateBase::StaticClass())) {
      ASTExtraGameStateBase * gameState = static_cast<ASTExtraGameStateBase *>(actor);
      alivePlayerNum = gameState->AlivePlayerNum;
      totalTeams = gameState->AliveTeamNum;
      realPlayers = gameState->PlayerNum;
      matchTime = gameState->ElapsedTime;
    }
  }

  if (g_Config.ESPMenu.Count) {
    ImGui::PushStyleVar(ImGuiStyleVar_WindowRounding, 6.0f);
    ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 1.0f);
    ImGui::SetNextWindowPos(ImVec2(ImGui::GetMainViewport()->GetCenter().x, 85.0f), ImGuiCond_FirstUseEver, ImVec2(0.5f, 0.5f));
    if (ImGui::Begin("##TotalEnemy", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoNav)) {
      ImGui::Text("Total enemy around you: %d", totalPlayers + totalBots);
    }
    ImGui::PopStyleVar(2);
    ImGui::End();
  }

  if (g_Config.ESPMenu.GameInfo) {
    ImGui::PushStyleVar(ImGuiStyleVar_WindowRounding, 8.0f);
    ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 1.0f);
    ImGui::SetNextWindowPos(ImVec2(340.0f, 35.0f), ImGuiCond_FirstUseEver, ImVec2(0.5f, 0.5f));
    if (ImGui::Begin("##GameInfo", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoNav)) {
      ImGui::Text("Game Information");
      ImGui::Separator();
      if (alivePlayerNum == 0 && totalTeams == 0 && realPlayers == 0) {
        ImGui::Text("Not in match.");
      } else {
        ImGui::Text("%d players with %d teams, real players: %d", alivePlayerNum, totalTeams, realPlayers);
        ImGui::Separator();
        if (alivePlayerNum <= 4 && totalTeams == 1) {
          ImGui::Text("Connected to lobby, please exit.");
        } else {
          ImGui::Text("In match (%d seconds)", static_cast<int>(matchTime));
        }
      }
    }
    ImGui::PopStyleVar(2);
    ImGui::End();
  }

  g_LocalPlayer = localPlayer;
  g_PlayerController = controller;
}

@implementation metalbiew (Initialization)
+ (void)load {
  while (!FName::GNames) {
    FName::GNames = GetGNames();
    if (!FName::GNames) {
      sleep(1);
    }
  }

  while (!UObject::GUObjectArray) {
    UObject::GUObjectArray = reinterpret_cast<FUObjectArray *>(GetRealOffset(kOffsetGObject));
    if (!UObject::GUObjectArray) {
      sleep(1);
    }
  }

  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, static_cast<int64_t>(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    static metalbiew * vc = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
      vc = [[metalbiew alloc] init];
      UIWindow * window = GetActiveOverlayWindow();
      if (window) {
        vc.view.frame = window.bounds;
        vc.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [window addSubview:vc.view];
      }
    });
  });
}
@end
