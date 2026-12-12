#import "metalbiew.h"
#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#import <pthread.h>
#import <unistd.h>
#import <mach-o/dyld.h>
#include <algorithm>
#include <cfloat>
#include <cmath>
#include <cstring>
#include <cwchar>
#include <vector>
#include <string>
#include "imgui/imgui.h"
#include "imgui/imgui_impl_metal.h"
#import "OverlayTextRenderer.h"

using namespace std;
using namespace SDK;

#define kWidth[UIScreen mainScreen].bounds.size.width
#define kHeight[UIScreen mainScreen].bounds.size.height

NSString * bundle;
uint64_t GUObjectArray;
uint64_t GNameFun;
#define gName 0x105487f70
#define gObject 0x10aeea7e8

static UIWindow * GetActiveOverlayWindow() {
  UIWindow * Window = nil;
  if (@available(iOS 13.0, *)) {
    for (UIScene * Scene in UIApplication.sharedApplication.connectedScenes) {
      if (![Scene isKindOfClass:UIWindowScene.class]) {
        continue;
      }
      UIWindowScene * WindowScene = (UIWindowScene * ) Scene;
      if (WindowScene.activationState != UISceneActivationStateForegroundActive) {
        continue;
      }
      for (UIWindow * Candidate in WindowScene.windows) {
        if (!Candidate.hidden) {
          return Candidate;
        }
      }
      if (WindowScene.windows.count > 0) {
        return WindowScene.windows.firstObject;
      }
    }
  }
  Window = UIApplication.sharedApplication.keyWindow;
  if (!Window && UIApplication.sharedApplication.windows.count > 0) {
    Window = UIApplication.sharedApplication.windows.firstObject;
  }
  return Window;
}

@interface PASSTHROUGHVIEW : MTKView
@end

@implementation PASSTHROUGHVIEW
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hitView = [super hitTest:point withEvent:event];
    if (hitView == self) {
        if (!ImGui::GetCurrentContext()) {
            return nil;
        }
        ImGuiIO& io = ImGui::GetIO();
        io.MousePos = ImVec2(point.x, point.y);
        if (io.WantCaptureMouse) {
            return self;
        }
        return nil;
    }
    return hitView;
}
@end

@interface metalbiew() < MTKViewDelegate >
  @property(nonatomic, strong) IBOutlet PASSTHROUGHVIEW * mtkView;
@property(nonatomic, strong) id < MTLDevice > device;
@property(nonatomic, strong) id < MTLCommandQueue > commandQueue;

@end

typedef uintptr_t kaddr;

bool IsValidAddress(kaddr addr) {
  return addr > 0x100000000 && addr < 0x2000000000;
}

kaddr module = (unsigned long) _dyld_get_image_vmaddr_slide(0);

ASTExtraPlayerCharacter * g_LocalPlayer;
ASTExtraPlayerController * g_PlayerController;
static bool MenDeal = true;

bool ConfigSilentAimEnable = false;
struct sESPMenu {
  bool Line;
  bool Box;
  bool Skeleton;
  bool Health;
  bool Name;
  bool Nation;
  bool UID;
  bool Distance;
  bool TeamID;
  bool Weapon;
  bool Aiming;
  bool Invincible;
  bool Alert;
  bool Vehicle;
  bool IgnoreBot;
  bool LootBox;
  bool Throwables;
  bool Count;
  bool GameInfo;
  bool TextBorder;
  bool ForFun;
};

struct sItemMenu {
  bool Enable;
  bool Airplan;
  bool Esp_Item_AirDrop;
  bool playerdeadbox;
  bool ZoneRadiation;
  bool WINMVPStatue;
  bool PlaceSelected;
  bool EmergencyCallPickup;
  bool LionDance;
  bool GrapplingHook;
  bool ShopToken;
  bool SupplyShop;
  bool FlashHiderAR;
  bool CompensatorAR;
  bool SuppressorAR;
  bool QuickdrawMagAR;
  bool ExtendedMagAR;
  bool ExtendedQuickdrawMagAR;
  bool FlashHiderSniper;
  bool CompensatorSniper;
  bool SuppressorSniper;
  bool QuickdrawMagSniper;
  bool ExtendedMagSniper;
  bool ExtendedQuickdrawMagSniper;
  bool FlashHiderSMG;
  bool CompensatorSMG;
  bool SuppressorSMG;
  bool TacticalStockSMG;
  bool ChokeSG;
  bool ThumbGrip;
  bool LightGrip;
  bool Esp_Item_M416;
  bool Esp_Item_SCARL;
  bool Esp_Item_M16A4;
  bool Esp_Item_FAMAS;
  bool Esp_Item_G36C;
  bool Esp_Item_QBZ;
  bool Esp_Item_QBU;
  bool Esp_Item_M249;
  bool Esp_Item_MG3;
  bool Esp_Item_AKM;
  bool Esp_Item_M762;
  bool Esp_Item_DP28;
  bool Esp_Item_Mk47Mutant;
  bool Esp_Item_Mk12;
  bool Esp_Item_HoneyBadger;
  bool Esp_Golden_boot;
  bool Esp_Item_Awm;
  bool Esp_Item_M24;
  bool Esp_Item_Kar98k;
  bool Esp_Item_SLR;
  bool Esp_Item_SKS;
  bool Esp_Item_Mini14;
  bool Esp_Item_VSS;
  bool Esp_Item_Win94;
  bool Esp_Item_Mosin;
  bool Esp_Item_Mk14;
  bool MK12Sniper;
  bool AMRSniper;
  bool Esp_Item_PP19;
  bool Esp_Item_TommyGun;
  bool Esp_Item_MP5K;
  bool Esp_Item_UMP9;
  bool Esp_Item_Vector;
  bool Esp_Item_Uzi;
  bool ShotGun_S686;
  bool Esp_Item_DBS;
  bool Esp_Item_S12K;
  bool Esp_Item_S1897;
  bool Esp_Item_SawedOff;
  bool Esp_Item_M1014;
  bool Esp_Item_FlareGun;
  bool Esp_Item_DesertEagle;
  bool Esp_Item_R1895;
  bool Esp_Item_Vz61;
  bool Esp_Item_P92;
  bool Esp_Item_P18C;
  bool Esp_Item_R45;
  bool Esp_Item_P1911;
  bool Esp_Item_ExplosiveBow;
  bool Pan;
  bool Crowbar;
  bool Machete;
  bool Esp_Item_762mm;
  bool Esp_Item_556mm;
  bool Esp_Item_Awmimo;
  bool Ammo_50BMG;
  bool Esp_Item_9mm;
  bool Esp_Item_45ACP;
  bool Esp_Item_Flare;
  bool Ammo_12Guage;
  bool Esp_Item_Bandages;
  bool Esp_Item_EnergyDrink;
  bool Esp_Item_Painkiller;
  bool Esp_Item_AdrenalineSyringe;
  bool Esp_Item_FirstAidKit;
  bool Esp_Item_MedKit;
  bool BosterTree;
  bool KungFuSteamedBun;
  bool Esp_Item_Bag1;
  bool Esp_Item_Bag2;
  bool Esp_Item_Bag3;
  bool Esp_Item_Helmet1;
  bool Esp_Item_Helmet2;
  bool Esp_Item_Helmet3;
  bool Esp_Item_Armor1;
  bool Esp_Item_Armor2;
  bool Esp_Item_Armor3;
  bool RedDot;
  bool Esp_Item_Holo;
  bool Esp_Item_x2;
  bool Esp_Item_x3;
  bool Esp_Item_x4;
  bool Esp_Item_x6;
  bool Esp_Item_x8;
  bool Esp_Item_Smoke;
  bool Esp_Item_Frag;
  bool Esp_Item_Molotof;
  bool StunGrenade;
  bool Smoke_Warning;
  bool Grenade_Warning;
  bool Molotov_Warning;
  bool StunGrenade_Warning;
  bool RedZoneBomb;
};

struct sConfig {
  sESPMenu ESPMenu {};
  sItemMenu ItemMenu {};
};
sConfig Config {};

struct JsonPreferences {
  enum EAimTarget {
    Head = 0,
      Chest = 1
  };

  enum EAimTrigger {
    None = 0,
      Shooting = 1,
      Scoping = 2,
      Both = 3,
      Any = 4
  };

  enum EAimPriority {
    DistancePriority = 0,
      FOVPriority = 1
  };

  struct sConfig {
    struct sAimMenu {
      bool EnableAllHack;
      bool Enable;
      bool Autofire;
      bool AimBot;
      bool CameraCache;
      EAimTarget Target;
      EAimTrigger Trigger;
      EAimPriority Priority;
      bool IgnoreKnocked;
      bool IgnoreBot;
      bool Prediction;
      bool VisCheck;
      bool LessRecoil;
      bool Norecoil;
      bool InstantHit;
      bool FastShoot;
      bool HeadShoot;
      bool ReCo;
      float Recc = 1.0f;
      bool HitX;
      int Cross = 200;
      bool test5;
      bool SpeedHack;
    };
    sAimMenu SilentAim {
      false
    };

  };
  sConfig Config {
    false
  };

}
preferences;
uintptr_t ProcessEvent_Offset, AimBullet_Offset, AimBullet_Offset2, SetControlRotation_Offset;
#define SLEEP_TIME 1000 LL / 60 LL
#define TORAD(x)((x) * (M_PI / 180.f))
int g_screenWidth;
int g_screenHeight;
int screenWidth;
int screenHeight;
int screenDensity = 0;
int getEspFramerate;
int SCOLOR;
int scc;
float WeaponSize = 18.0f;
float NameSize = 18.0f;
float UIDSize = 18.0f;
float DistanceSize = 18.0f;
float AimingSize = 18.0f;
float InvincibleSize = 18.0f;
float ESPTextScale = 1.0f;

char extra[30];
float density = -1;
float gDistance;
int localFiring {
  0
};
BOOL kaiguan1 = NO;
BOOL kaiguan2 = NO;
BOOL kaiguan3 = NO;
BOOL kaiguan4 = NO;
#define PI 3.14159265358979323846
#define __fastcall

void RenderESP(ImDrawList *draw_list, int ScreenWidth, int ScreenHeight);
std::vector<SDK::AActor*> getActors();
SDK::TNameEntryArray* GetGNames();
SDK::UWorld* GetFullWorld();
long obbbbl();
uint64_t getRealOffset(uint64_t offset);
uint64_t getBaseAddress(const char * fileName);
FVector GetBoneLocationByName(ASTExtraPlayerCharacter * Actor, const char * BoneName);
uintptr_t GetVirtualFunctionAddress(uintptr_t clazz, uintptr_t index);

struct ProjectionContext {
  ASTExtraPlayerController * Controller;
  float ScaleX;
  float ScaleY;
};

static CGFloat GetViewScale(MTKView * view) {
#if TARGET_OS_OSX
  CGFloat scale = view.window.screen.backingScaleFactor;
  if (scale <= 0.0f) {
    scale = NSScreen.mainScreen.backingScaleFactor;
  }
#else
  CGFloat scale = view.contentScaleFactor;
  if (scale <= 0.0f && view.window.screen) {
    scale = view.window.screen.scale;
  }
  if (scale <= 0.0f) {
    scale = UIScreen.mainScreen.scale;
  }
#endif
  return scale > 0.0f ? scale : 1.0f;
}

static void UpdateDrawableSize(MTKView * view) {
  const CGFloat scale = GetViewScale(view);
  view.contentScaleFactor = scale;
  view.drawableSize = CGSizeMake(view.bounds.size.width * scale, view.bounds.size.height * scale);
}

static bool IsBot(ASTExtraPlayerCharacter * Player) {
  if (!Player) {
    return false;
  }
  if (Player -> PlayerState) {
    return Player -> PlayerState -> bIsABot;
  }
  return Player -> GetIsMLAIPlayer() || Player -> GetCharacterEnsure() || Player -> GetEnsure();
}

static FVector Minus_VectorVector(const FVector & A, const FVector & B) {
  return FVector {
    A.X - B.X,
    A.Y - B.Y,
    A.Z - B.Z
  };
}

static FRotator ToRotator(FVector Start, FVector Target) {
  const FVector Direction = Minus_VectorVector(Target, Start);
  const float Hyp = std::sqrt((Direction.X * Direction.X) + (Direction.Y * Direction.Y));
  FRotator NewViewAngle;
  NewViewAngle.Pitch = -std::atan2(Direction.Z, Hyp) * (180.0f / PI);
  NewViewAngle.Yaw = std::atan2(Direction.Y, Direction.X) * (180.0f / PI);
  NewViewAngle.Roll = 0.0f;
  return NewViewAngle;
}

static FRotator ClampRotatorAngles(FRotator InRot) {
  FRotator OutRot = InRot;
  if (OutRot.Pitch > 180.0f) {
    OutRot.Pitch -= 360.0f;
  }
  if (OutRot.Pitch < -180.0f) {
    OutRot.Pitch += 360.0f;
  }
  if (OutRot.Pitch < -75.0f) {
    OutRot.Pitch = -75.0f;
  } else if (OutRot.Pitch > 75.0f) {
    OutRot.Pitch = 75.0f;
  }
  while (OutRot.Yaw < -180.0f) {
    OutRot.Yaw += 360.0f;
  }
  while (OutRot.Yaw > 180.0f) {
    OutRot.Yaw -= 360.0f;
  }
  return OutRot;
}

static float NormalizeAngle(float Angle) {
  while (Angle < -180.0f) {
    Angle += 360.0f;
  }
  while (Angle > 180.0f) {
    Angle -= 360.0f;
  }
  return Angle;
}

static ProjectionContext MakeProjectionContext(ASTExtraPlayerController * Controller, int ScreenWidth, int ScreenHeight) {
  ProjectionContext Context {
    Controller,
    1.0f,
    1.0f
  };
  if (!Controller) {
    return Context;
  }

  int ViewportWidth = 0;
  int ViewportHeight = 0;
  Controller -> GetViewportSize(&ViewportWidth, &ViewportHeight);
  if (ViewportWidth > 0 && ViewportHeight > 0) {
    Context.ScaleX = static_cast < float > (ScreenWidth) / static_cast < float > (ViewportWidth);
    Context.ScaleY = static_cast < float > (ScreenHeight) / static_cast < float > (ViewportHeight);
  }
  return Context;
}

static bool ProjectWorldToOverlay(const ProjectionContext & Context, const FVector & WorldPosition, FVector2D * ScreenPosition) {
  if (!Context.Controller || !ScreenPosition) {
    return false;
  }

  FVector2D Projected;
  if (!Context.Controller -> ProjectWorldLocationToScreen(WorldPosition, true, & Projected)) {
    return false;
  }

  ScreenPosition -> X = Projected.X * Context.ScaleX;
  ScreenPosition -> Y = Projected.Y * Context.ScaleY;
  return true;
}

enum class ItemGroup {
  World,
  Attachments,
  ARWeapons,
  SniperWeapons,
  SMGWeapons,
  ShotgunWeapons,
  PistolWeapons,
  MeleeWeapons,
  Ammo,
  Health,
  Gear,
  Scope,
  Throwables
};

struct ItemFilterDefinition {
  const char * Label;
  bool sItemMenu::* Toggle;
  const char * Result;
  ItemGroup Group;
  const char * Pattern1;
  const char * Pattern2;
  const char * Pattern3;
  const char * Pattern4;
  const char * Pattern5;
  const char * Pattern6;
};

static const ItemFilterDefinition kItemFilterDefinitions[] = {
  {"Airplan", &sItemMenu::Airplan, "Airplan", ItemGroup::World, "BP_AirDropPlane_C"},
  {"Air Drop", &sItemMenu::Esp_Item_AirDrop, "Air Drop", ItemGroup::World, "BP_AirDropBox_C", "BP_AirDropBox_New_C", "AirDropListWrapperActor"},
  {"Loot-Box", &sItemMenu::playerdeadbox, "Loot-Box", ItemGroup::World, "PlayerDeadBox_C"},
  {"Zone Radiation", &sItemMenu::ZoneRadiation, "Zone Radiation", ItemGroup::World, "BP_radiation"},
  {"WIN MVP Statue", &sItemMenu::WINMVPStatue, "WIN MVP Statue", ItemGroup::World, "BP_MVP_Statue_C"},
  {"Place Selected", &sItemMenu::PlaceSelected, "Place Selected", ItemGroup::World, "LightCross_C"},
  {"EmergencyCall Pickup", &sItemMenu::EmergencyCallPickup, "EmergencyCall Pickup", ItemGroup::World, "BP_Grenade_EmergencyCall_Weapon_Wrapper_C"},
  {"Lion Dance", &sItemMenu::LionDance, "Lion Dance", ItemGroup::World, "BP_Pickup_LionDance_C"},
  {"Grappling Hook", &sItemMenu::GrapplingHook, "Grappling Hook", ItemGroup::World, "BP_WEP_Hook_Pickup_C"},
  {"Shop Token", &sItemMenu::ShopToken, "Shop Token", ItemGroup::World, "GoldenTokenWrapper_C"},
  {"Supply Shop", &sItemMenu::SupplyShop, "Supply Shop", ItemGroup::World, "BP_ClassicStore_C"},

  {"Flash Hider (AR)", &sItemMenu::FlashHiderAR, "Flash Hider (AR)", ItemGroup::Attachments, "BP_QK_Large_FlashHider_Pickup_C"},
  {"Compensator (AR)", &sItemMenu::CompensatorAR, "Compensator (AR)", ItemGroup::Attachments, "BP_QK_Large_Compensator_Pickup_C"},
  {"Suppressor (AR)", &sItemMenu::SuppressorAR, "Suppressor (AR)", ItemGroup::Attachments, "BP_QK_Large_Suppressor_Pickup_C"},
  {"Quickdraw Mag (AR)", &sItemMenu::QuickdrawMagAR, "Quickdraw Mag (AR)", ItemGroup::Attachments, "BP_DJ_Large_Q_Pickup_C"},
  {"Extended Mag (AR)", &sItemMenu::ExtendedMagAR, "Extended Mag (AR)", ItemGroup::Attachments, "BP_DJ_Large_E_Pickup_C"},
  {"Extended Quickdraw Mag (AR)", &sItemMenu::ExtendedQuickdrawMagAR, "Extended Quickdraw Mag (AR)", ItemGroup::Attachments, "BP_DJ_Large_EQ_Pickup_C"},
  {"Flash Hider (Sniper)", &sItemMenu::FlashHiderSniper, "FlashHider (Sniper)", ItemGroup::Attachments, "BP_QK_Sniper_FlashHider_Pickup_C"},
  {"Compensator (Sniper)", &sItemMenu::CompensatorSniper, "Compensator (Sniper)", ItemGroup::Attachments, "BP_QK_Sniper_Compensator_Pickup_C"},
  {"Suppressor (Sniper)", &sItemMenu::SuppressorSniper, "Suppressor (Sniper)", ItemGroup::Attachments, "BP_QK_Sniper_Suppressor_Pickup_C"},
  {"Quickdraw Mag (Sniper)", &sItemMenu::QuickdrawMagSniper, "Quickdraw Mag (Sniper)", ItemGroup::Attachments, "BP_DJ_Sniper_Q_Pickup_C"},
  {"Extended Mag (Sniper)", &sItemMenu::ExtendedMagSniper, "Extended Mag (Sniper)", ItemGroup::Attachments, "BP_DJ_Sniper_E_Pickup_C"},
  {"Extended Quickdraw Mag (Sniper)", &sItemMenu::ExtendedQuickdrawMagSniper, "Extended Quickdraw Mag (Sniper)", ItemGroup::Attachments, "BP_DJ_Sniper_EQ_Pickup_C"},
  {"Flash Hider (SMG)", &sItemMenu::FlashHiderSMG, "FlashHider (SMG)", ItemGroup::Attachments, "BP_QK_Mid_FlashHider_Pickup_C"},
  {"Compensator (SMG)", &sItemMenu::CompensatorSMG, "Compensator (SMG)", ItemGroup::Attachments, "BP_QK_Mid_Compensator_Pickup_C"},
  {"Suppressor (SMG)", &sItemMenu::SuppressorSMG, "Suppressor (SMG)", ItemGroup::Attachments, "BP_QK_Mid_Suppressor_Pickup_C"},
  {"Tactical Stock (SMG)", &sItemMenu::TacticalStockSMG, "Tactical Stock (SMG)", ItemGroup::Attachments, "BP_QT_A_Pickup_C"},
  {"Choke (SG)", &sItemMenu::ChokeSG, "Choke (SG)", ItemGroup::Attachments, "BP_QK_Choke_Pickup_C"},
  {"Thumb Grip", &sItemMenu::ThumbGrip, "Thumb Grip", ItemGroup::Attachments, "BP_WB_ThumbGrip_Pickup_C"},
  {"Light Grip", &sItemMenu::LightGrip, "Light Grip", ItemGroup::Attachments, "BP_WB_LightGrip_Pickup_C"},

  {"M416", &sItemMenu::Esp_Item_M416, "M416", ItemGroup::ARWeapons, "BP_Rifle_M416_Wrapper_C"},
  {"SCAR-L", &sItemMenu::Esp_Item_SCARL, "SCAR-L", ItemGroup::ARWeapons, "BP_Rifle_SCAR_Wrapper_C"},
  {"M16A4", &sItemMenu::Esp_Item_M16A4, "M16A4", ItemGroup::ARWeapons, "BP_Rifle_M16A4_Wrapper_C"},
  {"FAMAS", &sItemMenu::Esp_Item_FAMAS, "FAMAS", ItemGroup::ARWeapons, "BP_Rifle_FAMAS_Wrapper_C"},
  {"G36C", &sItemMenu::Esp_Item_G36C, "G36C", ItemGroup::ARWeapons, "BP_Rifle_G36_Wrapper_C"},
  {"QBZ", &sItemMenu::Esp_Item_QBZ, "QBZ", ItemGroup::ARWeapons, "BP_Rifle_QBZ_Wrapper_C"},
  {"QBU", &sItemMenu::Esp_Item_QBU, "QBU", ItemGroup::ARWeapons, "BP_Sniper_QBU_Wrapper_C"},
  {"M249", &sItemMenu::Esp_Item_M249, "M249", ItemGroup::ARWeapons, "BP_Other_M249_Wrapper_C"},
  {"MG3", &sItemMenu::Esp_Item_MG3, "MG3", ItemGroup::ARWeapons, "BP_Other_MG3_Wrapper_C"},
  {"AKM", &sItemMenu::Esp_Item_AKM, "AKM", ItemGroup::ARWeapons, "BP_Rifle_AKM_Wrapper_C"},
  {"M762", &sItemMenu::Esp_Item_M762, "M762", ItemGroup::ARWeapons, "BP_Rifle_M762_Wrapper_C"},
  {"DP28", &sItemMenu::Esp_Item_DP28, "DP28", ItemGroup::ARWeapons, "BP_Other_DP28_Wrapper_C"},
  {"Mk47 Mutant", &sItemMenu::Esp_Item_Mk47Mutant, "Mk47 Mutant", ItemGroup::ARWeapons, "BP_Rifle_Mk47_Wrapper_C"},
  {"MK12", &sItemMenu::Esp_Item_Mk12, "MK12", ItemGroup::ARWeapons, "BP_Other_MK12_Wrapper_C"},
  {"Honey-Badger", &sItemMenu::Esp_Item_HoneyBadger, "Honey-Badger", ItemGroup::ARWeapons, "BP_Rifle_HoneyBadger_Wrapper_C"},
  {"Golden-Boot", &sItemMenu::Esp_Golden_boot, "Golden-Boot", ItemGroup::ARWeapons, "BP_GoldenBoot_Wrapper_C"},

  {"AWM", &sItemMenu::Esp_Item_Awm, "AWM", ItemGroup::SniperWeapons, "BP_Sniper_AWM_Wrapper_C"},
  {"M24", &sItemMenu::Esp_Item_M24, "M24", ItemGroup::SniperWeapons, "BP_Sniper_M24_Wrapper_C"},
  {"Kar98k", &sItemMenu::Esp_Item_Kar98k, "Kar98k", ItemGroup::SniperWeapons, "BP_Sniper_Kar98k_Wrapper_C"},
  {"SLR", &sItemMenu::Esp_Item_SLR, "SLR", ItemGroup::SniperWeapons, "BP_Sniper_SLR_Wrapper_C"},
  {"SKS", &sItemMenu::Esp_Item_SKS, "SKS", ItemGroup::SniperWeapons, "BP_Sniper_SKS_Wrapper_C"},
  {"Mini-14", &sItemMenu::Esp_Item_Mini14, "Mini-14", ItemGroup::SniperWeapons, "BP_Sniper_Mini14_Wrapper_C"},
  {"VSS", &sItemMenu::Esp_Item_VSS, "VSS", ItemGroup::SniperWeapons, "BP_Sniper_VSS_Wrapper_C"},
  {"Win94", &sItemMenu::Esp_Item_Win94, "Win94", ItemGroup::SniperWeapons, "BP_Sniper_Win94_Wrapper_C"},
  {"Mosin", &sItemMenu::Esp_Item_Mosin, "Mosin", ItemGroup::SniperWeapons, "BP_Sniper_Mosin_Wrapper_C"},
  {"Mk14", &sItemMenu::Esp_Item_Mk14, "Mk14", ItemGroup::SniperWeapons, "BP_Sniper_Mk14_Wrapper_C"},
  {"MK12 Sniper", &sItemMenu::MK12Sniper, "MK12 Sniper", ItemGroup::SniperWeapons, "BP_Sniper_MK12_Wrapper_C"},
  {"AMR Sniper", &sItemMenu::AMRSniper, "AMR Sniper", ItemGroup::SniperWeapons, "BP_Sniper_AMR_Wrapper_C"},

  {"PP19", &sItemMenu::Esp_Item_PP19, "PP19", ItemGroup::SMGWeapons, "BP_MachineGun_PP19_Wrapper_C"},
  {"Tommy Gun", &sItemMenu::Esp_Item_TommyGun, "Tommy Gun", ItemGroup::SMGWeapons, "BP_MachineGun_TommyGun_Wrapper_C"},
  {"MP5K", &sItemMenu::Esp_Item_MP5K, "MP5K", ItemGroup::SMGWeapons, "BP_MachineGun_MP5K_Wrapper_C"},
  {"UMP9", &sItemMenu::Esp_Item_UMP9, "UMP9", ItemGroup::SMGWeapons, "BP_MachineGun_UMP9_Wrapper_C"},
  {"Vector", &sItemMenu::Esp_Item_Vector, "Vector", ItemGroup::SMGWeapons, "BP_MachineGun_Vector_Wrapper_C"},
  {"Uzi", &sItemMenu::Esp_Item_Uzi, "Uzi", ItemGroup::SMGWeapons, "BP_MachineGun_Uzi_Wrapper_C"},

  {"S686", &sItemMenu::ShotGun_S686, "ShotGun_S686", ItemGroup::ShotgunWeapons, "BP_ShotGun_S686_Wrapper_C"},
  {"DBS", &sItemMenu::Esp_Item_DBS, "DBS", ItemGroup::ShotgunWeapons, "BP_ShotGun_DP12_Wrapper_C"},
  {"S12K", &sItemMenu::Esp_Item_S12K, "S12K", ItemGroup::ShotgunWeapons, "BP_ShotGun_S12K_Wrapper_CC", "BP_ShotGun_S12K_Wrapper_C"},
  {"S1897", &sItemMenu::Esp_Item_S1897, "S1897", ItemGroup::ShotgunWeapons, "BP_ShotGun_S1897_Wrapper_C"},
  {"SawedOff", &sItemMenu::Esp_Item_SawedOff, "SawedOff", ItemGroup::ShotgunWeapons, "BP_ShotGun_SawedOff_Wrapper_C"},
  {"M1014", &sItemMenu::Esp_Item_M1014, "M1014", ItemGroup::ShotgunWeapons, "BP_ShotGun_M1014_Wrapper_C"},

  {"Flare Gun", &sItemMenu::Esp_Item_FlareGun, "Flare Gun", ItemGroup::PistolWeapons, "BP_Pistol_Flaregun_Wrapper_C"},
  {"Desert Eagle", &sItemMenu::Esp_Item_DesertEagle, "Desert Eagle", ItemGroup::PistolWeapons, "BP_Pistol_DesertEagle_C", "BP_Pistol_DesertEagle_Wrapper_C"},
  {"R1895", &sItemMenu::Esp_Item_R1895, "R1895", ItemGroup::PistolWeapons, "BP_Pistol_R1895_Wrapper_C"},
  {"Vz61", &sItemMenu::Esp_Item_Vz61, "Vz61", ItemGroup::PistolWeapons, "BP_Pistol_Vz61_Wrapper_C"},
  {"P92", &sItemMenu::Esp_Item_P92, "P92", ItemGroup::PistolWeapons, "BP_Pistol_P92_Wrapper_C"},
  {"P18C", &sItemMenu::Esp_Item_P18C, "P18C", ItemGroup::PistolWeapons, "BP_Pistol_P18C_Wrapper_C"},
  {"R45", &sItemMenu::Esp_Item_R45, "R45", ItemGroup::PistolWeapons, "BP_Pistol_R45_Wrapper_C"},
  {"P1911", &sItemMenu::Esp_Item_P1911, "P1911", ItemGroup::PistolWeapons, "BP_Pistol_P1911_Wrapper_C"},

  {"Explosive-Bow", &sItemMenu::Esp_Item_ExplosiveBow, "Explosive-Bow", ItemGroup::MeleeWeapons, "BP_Other_HuntingBowEA_Wrapper_C"},
  {"Pan", &sItemMenu::Pan, "Pan", ItemGroup::MeleeWeapons, "BP_WEP_Pan_Pickup_C"},
  {"Crowbar", &sItemMenu::Crowbar, "Crowbar", ItemGroup::MeleeWeapons, "BP_WEP_Cowbar_Pickup_C"},
  {"Machete", &sItemMenu::Machete, "Machete", ItemGroup::MeleeWeapons, "BP_WEP_Machete_Pickup_C"},

  {"7.62mm", &sItemMenu::Esp_Item_762mm, "7.62mm", ItemGroup::Ammo, "BP_Ammo_762mm_Pickup_C"},
  {"5.56mm", &sItemMenu::Esp_Item_556mm, "5.56mm", ItemGroup::Ammo, "BP_Ammo_556mm_Pickup_C"},
  {"300Magnum", &sItemMenu::Esp_Item_Awmimo, "300Magnum", ItemGroup::Ammo, "BP_Ammo_300Magnum_Pickup_C"},
  {"Ammo_50BMG", &sItemMenu::Ammo_50BMG, "Ammo_50BMG", ItemGroup::Ammo, "BP_Ammo_50BMG_Pickup_C"},
  {"9mm", &sItemMenu::Esp_Item_9mm, "9mm", ItemGroup::Ammo, "BP_Ammo_9mm_Pickup_C"},
  {"45ACP", &sItemMenu::Esp_Item_45ACP, "45ACP", ItemGroup::Ammo, "BP_Ammo_45ACP_Pickup_C"},
  {"Flare Ammo", &sItemMenu::Esp_Item_Flare, "Flare Ammo", ItemGroup::Ammo, "BP_Ammo_Flare_Pickup_C"},
  {"Ammo_12Guage", &sItemMenu::Ammo_12Guage, "Ammo_12Guage", ItemGroup::Ammo, "BP_Ammo_12Guage_Pickup_C"},

  {"Bandages", &sItemMenu::Esp_Item_Bandages, "Bandages", ItemGroup::Health, "Bandage_Pickup_C"},
  {"Energy Drink", &sItemMenu::Esp_Item_EnergyDrink, "Energy Drink", ItemGroup::Health, "Drink_Pickup_C"},
  {"Painkiller", &sItemMenu::Esp_Item_Painkiller, "Painkiller", ItemGroup::Health, "Pills_Pickup_C"},
  {"Adrenaline Syringe", &sItemMenu::Esp_Item_AdrenalineSyringe, "Adrenaline Syringe", ItemGroup::Health, "Injection_Pickup_C"},
  {"First Aid Kit", &sItemMenu::Esp_Item_FirstAidKit, "First Aid Kit", ItemGroup::Health, "Firstaid_Pickup_C"},
  {"Med Kit", &sItemMenu::Esp_Item_MedKit, "Med Kit", ItemGroup::Health, "FirstAidbox_Pickup_C"},
  {"Boster Tree", &sItemMenu::BosterTree, "Boster Tree", ItemGroup::Health, "InteractiveWeed_C"},
  {"Kung Fu Steamed Bun", &sItemMenu::KungFuSteamedBun, "Kung Fu Steamed Bun", ItemGroup::Health, "SteamedStuffedBun_Pickup_C"},

  {"Bag Lv.1", &sItemMenu::Esp_Item_Bag1, "Bag Lv.1", ItemGroup::Gear, "PickUp_BP_Bag_Lv1"},
  {"Bag Lv.2", &sItemMenu::Esp_Item_Bag2, "Bag Lv.2", ItemGroup::Gear, "PickUp_BP_Bag_Lv2"},
  {"Bag Lv.3", &sItemMenu::Esp_Item_Bag3, "Bag Lv.3", ItemGroup::Gear, "PickUp_BP_Bag_Lv3"},
  {"Helmet Lv.1", &sItemMenu::Esp_Item_Helmet1, "Helmet Lv.1", ItemGroup::Gear, "PickUp_BP_Helmet_Lv1"},
  {"Helmet Lv.2", &sItemMenu::Esp_Item_Helmet2, "Helmet Lv.2", ItemGroup::Gear, "PickUp_BP_Helmet_Lv2"},
  {"Helmet Lv.3", &sItemMenu::Esp_Item_Helmet3, "Helmet Lv.3", ItemGroup::Gear, "PickUp_BP_Helmet_Lv3"},
  {"Armor Lv.1", &sItemMenu::Esp_Item_Armor1, "Armor Lv.1", ItemGroup::Gear, "PickUp_BP_Armor_Lv1"},
  {"Armor Lv.2", &sItemMenu::Esp_Item_Armor2, "Armor Lv.2", ItemGroup::Gear, "PickUp_BP_Armor_Lv2"},
  {"Armor Lv.3", &sItemMenu::Esp_Item_Armor3, "Armor Lv.3", ItemGroup::Gear, "PickUp_BP_Armor_Lv3"},

  {"Red Dot", &sItemMenu::RedDot, "Red Dot", ItemGroup::Scope, "BP_MZJ_HD_Pickup_C"},
  {"Holo", &sItemMenu::Esp_Item_Holo, "Holo", ItemGroup::Scope, "BP_MZJ_QX_Pickup_C"},
  {"2x", &sItemMenu::Esp_Item_x2, "2x", ItemGroup::Scope, "BP_MZJ_2X_Pickup_C"},
  {"3x", &sItemMenu::Esp_Item_x3, "3x", ItemGroup::Scope, "BP_MZJ_3X_Pickup_C"},
  {"4x", &sItemMenu::Esp_Item_x4, "4x", ItemGroup::Scope, "BP_MZJ_4X_Pickup_C"},
  {"6x", &sItemMenu::Esp_Item_x6, "6x", ItemGroup::Scope, "BP_MZJ_6X_Pickup_C"},
  {"8x", &sItemMenu::Esp_Item_x8, "8x", ItemGroup::Scope, "BP_MZJ_8X_Pickup_C"},

  {"Smoke", &sItemMenu::Esp_Item_Smoke, "Smoke", ItemGroup::Throwables, "BP_Grenade_Smoke_Weapon_Wrapper_C"},
  {"Grenade", &sItemMenu::Esp_Item_Frag, "Grenade", ItemGroup::Throwables, "BP_Grenade_Shoulei_Weapon_Wrapper_C"},
  {"Molotov Cocktail", &sItemMenu::Esp_Item_Molotof, "Molotov Cocktail", ItemGroup::Throwables, "BP_Grenade_Burn_Weapon_Wrapper_C"},
  {"Stun Grenade", &sItemMenu::StunGrenade, "Stun Grenade", ItemGroup::Throwables, "BP_Grenade_Stun_Weapon_Wrapper_C"},
  {"Smoke_Warning", &sItemMenu::Smoke_Warning, "Smoke_Warning", ItemGroup::Throwables, "BP_Grenade_Smoke_C"},
  {"Grenade_Warning", &sItemMenu::Grenade_Warning, "Grenade_Warning", ItemGroup::Throwables, "BP_Grenade_Shoulei_C"},
  {"Molotov_Warning", &sItemMenu::Molotov_Warning, "Molotov_Warning", ItemGroup::Throwables, "BP_Grenade_Burn_C"},
  {"Stun Grenade_Warning", &sItemMenu::StunGrenade_Warning, "Stun Grenade_Warning", ItemGroup::Throwables, "BP_Grenade_Stun_C", "BP_Grenade_tun_C"},
  {"RedZoneBomb", &sItemMenu::RedZoneBomb, "RedZoneBomb", ItemGroup::Throwables, "BP_AirAttack_C", "AirAttackBomb_C", "AirAttackBomb_Livik_C"}
};

static bool NameContains(const std::string & Name, const char * Pattern) {
  return Pattern && Name.find(Pattern) != std::string::npos;
}

static bool MatchesItemDefinition(const std::string & Name, const ItemFilterDefinition & Definition) {
  const char * Patterns[] = {
    Definition.Pattern1,
    Definition.Pattern2,
    Definition.Pattern3,
    Definition.Pattern4,
    Definition.Pattern5,
    Definition.Pattern6
  };

  for (const char * Pattern : Patterns) {
    if (NameContains(Name, Pattern)) {
      return true;
    }
  }
  return false;
}

static const ItemFilterDefinition * GetItemDefinition(const std::string & Name) {
  if (!Config.ItemMenu.Enable) {
    return nullptr;
  }

  const size_t DefinitionCount = sizeof(kItemFilterDefinitions) / sizeof(kItemFilterDefinitions[0]);
  for (size_t Index = 0; Index < DefinitionCount; ++Index) {
    const ItemFilterDefinition & Definition = kItemFilterDefinitions[Index];
    if (!(Config.ItemMenu.*(Definition.Toggle))) {
      continue;
    }
    if (MatchesItemDefinition(Name, Definition)) {
      return &Definition;
    }
  }
  return nullptr;
}

static std::string GetItemType(const std::string & Name) {
  const ItemFilterDefinition * Definition = GetItemDefinition(Name);
  return Definition ? Definition -> Result : "Unknown";
}

static std::string GetVehicleType(const std::string & Name) {
  if (NameContains(Name, "BRDM")) return "BRDM";
  if (NameContains(Name, "MiniBus")) return "Minibus";
  if (NameContains(Name, "VH_UTV_C")) return "U.T.V";
  if (NameContains(Name, "Bigfoot")) return "Monstar Truck";
  if (NameContains(Name, "UAZ")) return "UAZ";
  if (NameContains(Name, "PickUp_07_C")) return "PickUp";
  if (NameContains(Name, "Scooter")) return "Scooter";
  if (NameContains(Name, "Motorcycle")) return "Motorcycle";
  if (NameContains(Name, "BP_Bike_WithRack") || NameContains(Name, "BP_Bike_WithRack_SI_C") || NameContains(Name, "BP_Bike_WithRack_Pickable_C") || NameContains(Name, "PickUp_BP_Bike_WithRack_C") || NameContains(Name, "PickUp_BP_Bike_WithRack1_C") || NameContains(Name, "PickUp_BP_Bike_WithRack2_C")) return "Bike";
  if (NameContains(Name, "Snowmobile")) return "Snowmobile";
  if (NameContains(Name, "Tuk")) return "Tukshai Tom Tom";
  if (NameContains(Name, "Buggy")) return "Buggy";
  if (NameContains(Name, "open")) return "Sports";
  if (NameContains(Name, "close")) return "Sportsa";
  if (NameContains(Name, "Dacia") || NameContains(Name, "VH_DAcia_SI_C")) return "Dacia";
  if (NameContains(Name, "Rony")) return "Rony";
  if (NameContains(Name, "PG117")) return "PG117";
  if (NameContains(Name, "AquaRail")) return "Aquarail";
  if (NameContains(Name, "ModelY")) return "Tesla";
  if (NameContains(Name, "G-38Anti-GravityMotorcycle")) return "Gravity";
  if (NameContains(Name, "Glider")) return "Glider";
  if (NameContains(Name, "VH_CoupeRB") || NameContains(Name, "BP_CoupeRB_Base_C")) return "Coupe RB";
  if (NameContains(Name, "VH_ATV1_C")) return "Quad";
  if (NameContains(Name, "VH_Snowbike_C")) return "SnowBike";
  if (NameContains(Name, "BP_LionDance_C")) return "Lion Dance Car";
  return "Unknown";
}

static std::string GetGrenadeType(const std::string & Name) {
  if (NameContains(Name, "BP_Grenade_Smoke_C")) return "Smoke";
  if (NameContains(Name, "BP_Grenade_Burn_C")) return "Molotov_Warning";
  if (NameContains(Name, "BP_Grenade_Burn_Weapon_Wrapper_C")) return "Molotov Cocktail";
  if (NameContains(Name, "BP_Grenade_Shoulei_C")) return "Grenade_Warning";
  if (NameContains(Name, "BP_Grenade_tun_C") || NameContains(Name, "BP_Grenade_Stun_C")) return "Granade";
  if (NameContains(Name, "AirAttackBomb")) return "Air Bomb !";
  return "!!!";
}

static ImU32 GetItemColor(ItemGroup Group) {
  switch (Group) {
    case ItemGroup::World:
      return IM_COL32(255, 210, 0, 255);
    case ItemGroup::Attachments:
      return IM_COL32(0, 220, 255, 255);
    case ItemGroup::ARWeapons:
    case ItemGroup::SniperWeapons:
    case ItemGroup::SMGWeapons:
    case ItemGroup::ShotgunWeapons:
    case ItemGroup::PistolWeapons:
    case ItemGroup::MeleeWeapons:
      return IM_COL32(255, 255, 0, 255);
    case ItemGroup::Ammo:
      return IM_COL32(255, 255, 255, 255);
    case ItemGroup::Health:
      return IM_COL32(0, 255, 120, 255);
    case ItemGroup::Gear:
      return IM_COL32(80, 200, 255, 255);
    case ItemGroup::Scope:
      return IM_COL32(160, 220, 255, 255);
    case ItemGroup::Throwables:
      return IM_COL32(255, 140, 0, 255);
  }
  return IM_COL32(255, 255, 255, 255);
}

static ImU32 GetGrenadeDangerColor(float Distance) {
  if (Distance <= 5.0f) {
    return IM_COL32(255, 0, 0, 255);
  }
  if (Distance <= 9.0f) {
    return IM_COL32(255, 140, 0, 255);
  }
  if (Distance <= 15.0f) {
    return IM_COL32(255, 220, 0, 255);
  }
  return IM_COL32(255, 255, 255, 255);
}

static void DrawGrenadeDangerCircles(ImDrawList * DrawList, const FVector2D & ScreenPos, float Distance) {
  const float BaseRadius = std::max(18.0f, 84.0f - (Distance * 2.2f));
  DrawList -> AddCircle(ImVec2(ScreenPos.X, ScreenPos.Y), BaseRadius, IM_COL32(255, 255, 255, 200), 40, 1.5f);
  DrawList -> AddCircle(ImVec2(ScreenPos.X, ScreenPos.Y), BaseRadius * 0.68f, IM_COL32(255, 220, 0, 220), 40, 2.0f);
  DrawList -> AddCircle(ImVec2(ScreenPos.X, ScreenPos.Y), BaseRadius * 0.38f, IM_COL32(255, 0, 0, 240), 40, 2.3f);
}

static std::string GetGrenadeWarningMessage(const std::string & GrenadeType) {
  if (GrenadeType == "Molotov_Warning") {
    return "Move, Move, Molotov !!!";
  }
  if (GrenadeType == "Air Bomb !") {
    return "Move, Move, Air Bomb !!!";
  }
  if (GrenadeType == "Smoke" || GrenadeType == "!!!") {
    return std::string();
  }
  return "Move, Move, Granade !!!";
}

static ImVec2 RotatePoint(const ImVec2 & P, const ImVec2 & Center, float Angle) {
  const float S = sinf(Angle);
  const float C = cosf(Angle);
  const float X = P.x - Center.x;
  const float Y = P.y - Center.y;
  return ImVec2(Center.x + (X * C) - (Y * S), Center.y + (X * S) + (Y * C));
}

static void AddEllipseFilledEx(ImDrawList * Draw, const ImVec2 & Center, float RadiusX, float RadiusY, ImU32 Color, int Segments = 64, float Rotation = 0.0f) {
  if (!Draw || Segments < 3) {
    return;
  }

  Draw -> PathClear();
  for (int Index = 0; Index < Segments; ++Index) {
    const float Angle = (2.0f * static_cast<float>(PI) * static_cast<float>(Index)) / static_cast<float>(Segments);
    ImVec2 Point(Center.x + cosf(Angle) * RadiusX, Center.y + sinf(Angle) * RadiusY);
    if (Rotation != 0.0f) {
      Point = RotatePoint(Point, Center, Rotation);
    }
    Draw -> PathLineTo(Point);
  }
  Draw -> PathFillConvex(Color);
}

static void AddEllipseOutlineEx(ImDrawList * Draw, const ImVec2 & Center, float RadiusX, float RadiusY, ImU32 Color, float Thickness = 1.0f, int Segments = 64, float Rotation = 0.0f) {
  if (!Draw || Segments < 3) {
    return;
  }

  Draw -> PathClear();
  for (int Index = 0; Index < Segments; ++Index) {
    const float Angle = (2.0f * static_cast<float>(PI) * static_cast<float>(Index)) / static_cast<float>(Segments);
    ImVec2 Point(Center.x + cosf(Angle) * RadiusX, Center.y + sinf(Angle) * RadiusY);
    if (Rotation != 0.0f) {
      Point = RotatePoint(Point, Center, Rotation);
    }
    Draw -> PathLineTo(Point);
  }
  Draw -> PathStroke(Color, true, Thickness);
}

static void DrawFedoraHat(ImDrawList * Draw, const ImVec2 & Center, float Scale) {
  if (!Draw) {
    return;
  }

  const float Tilt = -0.18f;
  const ImU32 BrimShadowColor = IM_COL32(0, 0, 0, 70);
  const ImU32 BrimColor = IM_COL32(18, 18, 18, 255);
  const ImU32 BrimLightColor = IM_COL32(34, 34, 34, 100);
  const ImU32 CrownColor = IM_COL32(24, 24, 24, 255);
  const ImU32 CrownTopColor = IM_COL32(30, 30, 30, 255);
  const ImU32 BandColor = IM_COL32(10, 10, 10, 255);
  const ImU32 OutlineColor = IM_COL32(60, 60, 60, 180);
  const ImU32 DentShadowColor = IM_COL32(0, 0, 0, 65);

  const ImVec2 BrimCenter = Center;
  const ImVec2 BrimShadowCenter(Center.x, Center.y + (18.0f * Scale));
  const ImVec2 CrownTopCenter(Center.x, Center.y - (62.0f * Scale));
  const ImVec2 CrownBodyCenter(Center.x, Center.y - (35.0f * Scale));
  const ImVec2 BandCenter(Center.x, Center.y - (25.0f * Scale));

  AddEllipseFilledEx(Draw, BrimShadowCenter, 120.0f * Scale, 30.0f * Scale, BrimShadowColor, 72, Tilt);
  AddEllipseFilledEx(Draw, BrimCenter, 112.0f * Scale, 26.0f * Scale, BrimColor, 72, Tilt);
  AddEllipseFilledEx(Draw, ImVec2(Center.x - (6.0f * Scale), Center.y - (2.0f * Scale)), 90.0f * Scale, 14.0f * Scale, BrimLightColor, 72, Tilt);

  ImVec2 BodyPoints[10] = {
    ImVec2(CrownBodyCenter.x - (47.0f * Scale), CrownBodyCenter.y + (28.0f * Scale)),
    ImVec2(CrownBodyCenter.x - (50.0f * Scale), CrownBodyCenter.y + (10.0f * Scale)),
    ImVec2(CrownBodyCenter.x - (46.0f * Scale), CrownBodyCenter.y - (8.0f * Scale)),
    ImVec2(CrownBodyCenter.x - (40.0f * Scale), CrownBodyCenter.y - (24.0f * Scale)),
    ImVec2(CrownBodyCenter.x - (32.0f * Scale), CrownBodyCenter.y - (38.0f * Scale)),
    ImVec2(CrownBodyCenter.x + (32.0f * Scale), CrownBodyCenter.y - (38.0f * Scale)),
    ImVec2(CrownBodyCenter.x + (40.0f * Scale), CrownBodyCenter.y - (24.0f * Scale)),
    ImVec2(CrownBodyCenter.x + (46.0f * Scale), CrownBodyCenter.y - (8.0f * Scale)),
    ImVec2(CrownBodyCenter.x + (50.0f * Scale), CrownBodyCenter.y + (10.0f * Scale)),
    ImVec2(CrownBodyCenter.x + (47.0f * Scale), CrownBodyCenter.y + (28.0f * Scale))
  };

  for (ImVec2 & Point : BodyPoints) {
    Point = RotatePoint(Point, Center, Tilt);
  }

  Draw -> AddConvexPolyFilled(BodyPoints, 10, CrownColor);
  Draw -> AddPolyline(BodyPoints, 10, OutlineColor, true, 1.2f * Scale);

  AddEllipseFilledEx(Draw, CrownTopCenter, 42.0f * Scale, 14.0f * Scale, CrownTopColor, 64, Tilt);
  AddEllipseOutlineEx(Draw, CrownTopCenter, 42.0f * Scale, 14.0f * Scale, OutlineColor, 1.2f * Scale, 64, Tilt);
  AddEllipseFilledEx(Draw, ImVec2(CrownTopCenter.x - (1.5f * Scale), CrownTopCenter.y + (1.5f * Scale)), 16.0f * Scale, 7.0f * Scale, DentShadowColor, 48, Tilt);

  ImVec2 BandPoints[4] = {
    ImVec2(BandCenter.x - (48.0f * Scale), BandCenter.y - (8.0f * Scale)),
    ImVec2(BandCenter.x + (48.0f * Scale), BandCenter.y - (8.0f * Scale)),
    ImVec2(BandCenter.x + (48.0f * Scale), BandCenter.y + (8.0f * Scale)),
    ImVec2(BandCenter.x - (48.0f * Scale), BandCenter.y + (8.0f * Scale))
  };

  for (ImVec2 & Point : BandPoints) {
    Point = RotatePoint(Point, Center, Tilt);
  }

  Draw -> AddConvexPolyFilled(BandPoints, 4, BandColor);
  Draw -> AddPolyline(BandPoints, 4, OutlineColor, true, 1.0f * Scale);

  ImVec2 KnotPoints[4] = {
    ImVec2(BandCenter.x + (44.0f * Scale), BandCenter.y - (6.0f * Scale)),
    ImVec2(BandCenter.x + (58.0f * Scale), BandCenter.y - (2.0f * Scale)),
    ImVec2(BandCenter.x + (56.0f * Scale), BandCenter.y + (8.0f * Scale)),
    ImVec2(BandCenter.x + (44.0f * Scale), BandCenter.y + (6.0f * Scale))
  };

  for (ImVec2 & Point : KnotPoints) {
    Point = RotatePoint(Point, Center, Tilt);
  }

  Draw -> AddConvexPolyFilled(KnotPoints, 4, IM_COL32(12, 12, 12, 255));
  Draw -> AddPolyline(KnotPoints, 4, OutlineColor, true, 1.0f * Scale);
  AddEllipseOutlineEx(Draw, BrimCenter, 112.0f * Scale, 26.0f * Scale, OutlineColor, 1.2f * Scale, 72, Tilt);
}

static void RenderItemToggleGroup(const char * Header, ItemGroup Group, ImGuiTreeNodeFlags Flags = 0) {
  if (!ImGui::CollapsingHeader(Header, Flags)) {
    return;
  }

  const size_t DefinitionCount = sizeof(kItemFilterDefinitions) / sizeof(kItemFilterDefinitions[0]);
  for (size_t Index = 0; Index < DefinitionCount; ++Index) {
    const ItemFilterDefinition & Definition = kItemFilterDefinitions[Index];
    if (Definition.Group != Group) {
      continue;
    }
    bool * Toggle = &(Config.ItemMenu.*(Definition.Toggle));
    ImGui::Checkbox(Definition.Label, Toggle);
  }
}

static inline void Box4Line(ImDrawList * Draw, float Thicc, float X, float Y, float W, float H, ImColor Color) {
  const float InnerWidth = W / 4.0f;
  const float InnerHeight = H / 4.0f;

  Draw -> AddLine(ImVec2(X, Y), ImVec2(X + InnerWidth, Y), Color, Thicc);
  Draw -> AddLine(ImVec2(X + W - InnerWidth, Y), ImVec2(X + W, Y), Color, Thicc);
  Draw -> AddLine(ImVec2(X, Y), ImVec2(X, Y + InnerHeight), Color, Thicc);
  Draw -> AddLine(ImVec2(X + W, Y), ImVec2(X + W, Y + InnerHeight), Color, Thicc);
  Draw -> AddLine(ImVec2(X, Y + H), ImVec2(X + InnerWidth, Y + H), Color, Thicc);
  Draw -> AddLine(ImVec2(X + W - InnerWidth, Y + H), ImVec2(X + W, Y + H), Color, Thicc);
  Draw -> AddLine(ImVec2(X, Y + H - InnerHeight), ImVec2(X, Y + H), Color, Thicc);
  Draw -> AddLine(ImVec2(X + W, Y + H - InnerHeight), ImVec2(X + W, Y + H), Color, Thicc);
}

static float Clamp01(float Value) {
  if (Value < 0.0f) {
    return 0.0f;
  }
  if (Value > 1.0f) {
    return 1.0f;
  }
  return Value;
}

static ImU32 GetHealthBarColor(float Ratio) {
  const float ClampedRatio = Clamp01(Ratio);
  int Red = 255;
  int Green = 0;

  if (ClampedRatio > 0.5f) {
    const float T = (ClampedRatio - 0.5f) / 0.5f;
    Red = static_cast < int > (255.0f + ((0.0f - 255.0f) * T));
    Green = static_cast < int > (140.0f + ((255.0f - 140.0f) * T));
  } else {
    const float T = ClampedRatio / 0.5f;
    Red = 255;
    Green = static_cast < int > (0.0f + ((140.0f - 0.0f) * T));
  }

  return IM_COL32(Red, Green, 0, 255);
}

static float GetDistanceTextScale(float Distance) {
  const float DistanceRatio = Clamp01((Distance - 15.0f) / 385.0f);
  return 1.02f - (DistanceRatio * 0.42f);
}

static float GetScaledESPTextSize(float BaseSize, float Distance) {
  return std::max(10.5f, (BaseSize * ESPTextScale) * GetDistanceTextScale(Distance));
}

static float GetScaledESPTextAdvance(float TextSize) {
  return std::max(11.0f, TextSize + 1.0f);
}

static bool IsBoneVisible(ASTExtraPlayerController * Controller, AActor * CameraActor, const FVector & BoneWorld) {
  if (!Controller || !CameraActor) {
    return false;
  }
  return Controller -> LineOfSightTo(CameraActor, BoneWorld, true);
}

static ImU32 GetBoneSegmentColor(bool StartVisible, bool EndVisible) {
  if (StartVisible && EndVisible) {
    return IM_COL32(0, 255, 0, 255);
  }
  if (StartVisible || EndVisible) {
    return IM_COL32(255, 165, 0, 255);
  }
  return IM_COL32(255, 0, 0, 255);
}

static bool IsPlayerAimingAtLocal(ASTExtraPlayerCharacter * Player, ASTExtraPlayerCharacter * LocalPlayer) {
  if (!Player || !LocalPlayer) {
    return false;
  }
  if (!Player -> RootComponent || !LocalPlayer -> RootComponent) {
    return false;
  }

  const FRotator EnemyRotation = ClampRotatorAngles(Player -> RootComponent -> RelativeRotation);
  const FVector LocalPosition = LocalPlayer -> RootComponent -> RelativeLocation;
  const FVector EnemyPosition = Player -> RootComponent -> RelativeLocation;
  const FRotator LookAtLocal = ClampRotatorAngles(ToRotator(EnemyPosition, LocalPosition));
  const float AimingFov = NormalizeAngle(LookAtLocal.Yaw - EnemyRotation.Yaw);
  return AimingFov <= 5.0f && AimingFov >= -5.0f;
}

static bool IsPlayerInvincibleState(ASTExtraPlayerCharacter * Player) {
  if (!Player) {
    return false;
  }
  return Player -> IsInvincible;
}

@implementation metalbiew

-
(MTKView * ) mtkView {
  return (MTKView * ) self.view;
}

- (void) loadView {
  PASSTHROUGHVIEW * v = [[PASSTHROUGHVIEW alloc] initWithFrame: UIScreen.mainScreen.bounds];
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
  self.mtkView = v;
}

-
(void) viewDidLoad {
  [super viewDidLoad];
  self.mtkView.device = self.device;
  self.mtkView.delegate = self;
  self.mtkView.clearColor = MTLClearColorMake(0, 0, 0, 0);
  self.mtkView.backgroundColor = [UIColor colorWithRed: 0 green: 0 blue: 0 alpha: 0];
  self.mtkView.clipsToBounds = YES;
  [NSNotificationCenter.defaultCenter addObserver: self selector: @selector(handleApplicationWillResignActive:) name: UIApplicationWillResignActiveNotification object: nil];
  [NSNotificationCenter.defaultCenter addObserver: self selector: @selector(handleApplicationWillEnterForeground:) name: UIApplicationWillEnterForegroundNotification object: nil];
  [NSNotificationCenter.defaultCenter addObserver: self selector: @selector(handleApplicationDidBecomeActive:) name: UIApplicationDidBecomeActiveNotification object: nil];
  [NSNotificationCenter.defaultCenter addObserver: self selector: @selector(handleApplicationDidEnterBackground:) name: UIApplicationDidEnterBackgroundNotification object: nil];
  UpdateDrawableSize(self.mtkView);
  [self restoreOverlayInteractionState];
}

-
(instancetype) initWithNibName: (nullable NSString * ) nibNameOrNil bundle: (nullable NSBundle * ) nibBundleOrNil {
  self = [super initWithNibName: nibNameOrNil bundle: nibBundleOrNil];
  _device = MTLCreateSystemDefaultDevice();
  OverlayTextRendererSetDevice(_device);
  _commandQueue = [_device newCommandQueue];
  if (!self.device) abort();
  return self;
}

- (void) viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  self.mtkView.frame = self.view.bounds;
  UpdateDrawableSize(self.mtkView);
}

- (void) resetImGuiTouchState {
  if (!ImGui::GetCurrentContext()) {
    return;
  }
  ImGuiIO & io = ImGui::GetIO();
  io.MouseDown[0] = false;
  io.MouseDown[1] = false;
  io.MouseDown[2] = false;
  io.MousePos = ImVec2(-FLT_MAX, -FLT_MAX);
}

- (void) restoreOverlayInteractionState {
  UIWindow * Window = GetActiveOverlayWindow();
  if (!Window) {
    return;
  }

  if (self.view.superview != Window) {
    [self.view removeFromSuperview];
    self.view.frame = Window.bounds;
    self.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [Window addSubview:self.view];
  } else {
    self.view.frame = Window.bounds;
    [Window bringSubviewToFront:self.view];
  }

  self.view.hidden = NO;
  self.view.userInteractionEnabled = MenDeal;
  UpdateDrawableSize(self.mtkView);
  [self resetImGuiTouchState];
}

- (void) drawInMTKView: (MTKView * ) view {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        IMGUI_CHECKVERSION();
        ImGui::CreateContext();
        ImGuiIO & io = ImGui::GetIO();
        ImGui::StyleColorsDark();
        OverlayTextRendererLoadFont(io, 15.f);
        ImGui_ImplMetal_Init(self.device);
    });

    UpdateDrawableSize(view);

    ImGuiIO & io = ImGui::GetIO();
    io.DisplaySize.x = view.bounds.size.width;
    io.DisplaySize.y = view.bounds.size.height;
    const CGFloat framebufferScale = GetViewScale(view);
    io.DisplayFramebufferScale = ImVec2(framebufferScale, framebufferScale);
    io.DeltaTime = 1 / float(view.preferredFramesPerSecond ? : 60);

    id < MTLCommandBuffer > commandBuffer = [self.commandQueue commandBuffer];

    if (MenDeal == true) {
      [self.view setUserInteractionEnabled: YES];
    } else if (MenDeal == false) {
      [self.view setUserInteractionEnabled: NO];
    }

    MTLRenderPassDescriptor * renderPassDescriptor = view.currentRenderPassDescriptor;
      if (renderPassDescriptor != nil) {
      id < MTLRenderCommandEncoder > renderEncoder = [commandBuffer renderCommandEncoderWithDescriptor: renderPassDescriptor];
      [renderEncoder pushDebugGroup: @ ""];

      ImGui_ImplMetal_NewFrame(renderPassDescriptor);
      ImGui::NewFrame();
      
      RenderESP(ImGui::GetBackgroundDrawList(), io.DisplaySize.x, io.DisplaySize.y);

      const CGFloat menuWidth = 430.0f;
      const CGFloat menuHeight = 350.0f;
      const CGFloat x = (view.bounds.size.width - menuWidth) * 0.5f;
      const CGFloat y = (view.bounds.size.height - menuHeight) * 0.5f;

      ImGui::SetNextWindowPos(ImVec2(x, y), ImGuiCond_FirstUseEver);
      ImGui::SetNextWindowSize(ImVec2(menuWidth, menuHeight), ImGuiCond_Once);

      if (MenDeal == true) {
        if (ImGui::Begin("S2G")) {
          if (ImGui::BeginTabBar("##menutabs")) {
            if (ImGui::BeginTabItem("Visual")) {
              ImGui::BeginChild("##visualchild", ImVec2(0.0f, 0.0f), false, ImGuiWindowFlags_AlwaysVerticalScrollbar);
              ImGui::Columns(3, "##visualgrid", false);
              ImGui::Checkbox("Line", &Config.ESPMenu.Line);
              ImGui::NextColumn();
              ImGui::Checkbox("Box", &Config.ESPMenu.Box);
              ImGui::NextColumn();
              ImGui::Checkbox("Skeleton", &Config.ESPMenu.Skeleton);
              ImGui::NextColumn();
              ImGui::Checkbox("Health", &Config.ESPMenu.Health);
              ImGui::NextColumn();
              ImGui::Checkbox("Name", &Config.ESPMenu.Name);
              ImGui::NextColumn();
              ImGui::Checkbox("Nation", &Config.ESPMenu.Nation);
              ImGui::NextColumn();
              ImGui::Checkbox("UID", &Config.ESPMenu.UID);
              ImGui::NextColumn();
              ImGui::Checkbox("Distance", &Config.ESPMenu.Distance);
              ImGui::NextColumn();
              ImGui::Checkbox("Weapon", &Config.ESPMenu.Weapon);
              ImGui::NextColumn();
              ImGui::Checkbox("Aiming", &Config.ESPMenu.Aiming);
              ImGui::NextColumn();
              ImGui::Checkbox("Invincible", &Config.ESPMenu.Invincible);
              ImGui::NextColumn();
              ImGui::Checkbox("Vehicle", &Config.ESPMenu.Vehicle);
              ImGui::NextColumn();
              ImGui::Checkbox("Deadbox", &Config.ESPMenu.LootBox);
              ImGui::NextColumn();
              ImGui::Checkbox("Grenade", &Config.ESPMenu.Throwables);
              ImGui::NextColumn();
              ImGui::Checkbox("Count", &Config.ESPMenu.Count);
              ImGui::NextColumn();
              ImGui::Checkbox("Game Information", &Config.ESPMenu.GameInfo);
              ImGui::NextColumn();
              ImGui::Checkbox("Text border", &Config.ESPMenu.TextBorder);
              ImGui::NextColumn();
              ImGui::Checkbox("For Fun", &Config.ESPMenu.ForFun);
              ImGui::Columns(1);
              ImGui::Separator();
              ImGui::SliderFloat("ESP Text Scale", &ESPTextScale, 0.75f, 1.35f, "%.2fx");
              ImGui::EndChild();
              ImGui::EndTabItem();
            }

            if (ImGui::BeginTabItem("Item")) {
              ImGui::BeginChild("##itemchild", ImVec2(0.0f, 0.0f), false, ImGuiWindowFlags_AlwaysVerticalScrollbar);
              ImGui::Checkbox("Enable Item ESP", &Config.ItemMenu.Enable);
              ImGui::Separator();
              RenderItemToggleGroup("World", ItemGroup::World, ImGuiTreeNodeFlags_DefaultOpen);
              RenderItemToggleGroup("Attachments", ItemGroup::Attachments);
              RenderItemToggleGroup("AR / LMG", ItemGroup::ARWeapons);
              RenderItemToggleGroup("Sniper", ItemGroup::SniperWeapons);
              RenderItemToggleGroup("SMG", ItemGroup::SMGWeapons);
              RenderItemToggleGroup("Shotgun", ItemGroup::ShotgunWeapons);
              RenderItemToggleGroup("Pistol", ItemGroup::PistolWeapons);
              RenderItemToggleGroup("Melee", ItemGroup::MeleeWeapons);
              RenderItemToggleGroup("Ammo", ItemGroup::Ammo);
              RenderItemToggleGroup("Health", ItemGroup::Health);
              RenderItemToggleGroup("Gear", ItemGroup::Gear);
              RenderItemToggleGroup("Scopes", ItemGroup::Scope);
              RenderItemToggleGroup("Throwable Items", ItemGroup::Throwables);
              ImGui::EndChild();
              ImGui::EndTabItem();
            }
            if (ImGui::BeginTabItem("Settings")) {
              if (ImGui::Button("Reset Guest"))
{
    ImGui::OpenPopup("Wait Message");
    
    dispatch_after
    (
        dispatch_time
        (
            DISPATCH_TIME_NOW,
            5 * NSEC_PER_SEC
        ),
        dispatch_get_main_queue(),
        ^{
            ImGui::CloseCurrentPopup();
        }
    );

    if (ImGui::BeginPopupModal("Wait Message", NULL, ImGuiWindowFlags_AlwaysAutoResize))
    {
        ImGui::Text("Reset Guest 5 seconds");
        ImGui::EndPopup();
    }

    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES);
    NSString *documentsDirectory = [paths objectAtIndex:0];
    NSString *preferencesDirectory = [documentsDirectory stringByAppendingPathComponent:@"Preferences"];
    
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSError *error;
    
    if (![fileManager fileExistsAtPath:preferencesDirectory])
    {
        [fileManager createDirectoryAtPath:preferencesDirectory withIntermediateDirectories:NO attributes:nil error:&error];
        if (error)
        {
            NSLog(@"Error creating directory: %@", error.localizedDescription);
            return;
        }
    }
    
    NSString *bundleIdentifier = [[NSBundle mainBundle] bundleIdentifier];
    NSUUID *uuid = [NSUUID UUID];
    NSString *uuidString = [uuid UUIDString];
    
    NSString *plistPath = [preferencesDirectory stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.plist", bundleIdentifier]];
    NSString *loginResultPath = [preferencesDirectory stringByAppendingPathComponent:@"loginResult.plist"];
    
    [fileManager removeItemAtPath:plistPath error:nil];
    [fileManager removeItemAtPath:loginResultPath error:nil];
    
    NSMutableDictionary *preferencesDict = [[NSMutableDictionary alloc] init];
    [preferencesDict setObject:uuidString forKey:@"com.tencent.imsdk.gid.1320"];
    NSString *UDIDss = [NSString stringWithFormat:@"{%@}", uuidString];
    [preferencesDict setObject:UDIDss forKey:@"Engine/Privacy/AnonymousID"];
    [preferencesDict setObject:uuidString forKey:@"kLinkSessionUUID"];
    [preferencesDict setObject:uuidString forKey:@"kUniqueSessionUUID"];
    
    NSString *cacheDir = [preferencesDirectory stringByAppendingString:@"/"];
    NSString *plistFileName = [NSString stringWithFormat:@"%@.plist", bundleIdentifier];
    NSString *filePath = [cacheDir stringByAppendingPathComponent:plistFileName];
    
    [preferencesDict writeToFile:filePath atomically:YES];
}

              ImGui::EndTabItem();
            }

            ImGui::EndTabBar();
          }
        }
        ImGui::End();
      }

      ImGui::Render();
      ImDrawData * draw_data = ImGui::GetDrawData();
      ImGui_ImplMetal_RenderDrawData(draw_data,
        commandBuffer,
        renderEncoder);

      [renderEncoder popDebugGroup];
      [renderEncoder endEncoding];

      [commandBuffer presentDrawable: view.currentDrawable];

    }

    [commandBuffer commit];

  }

  -
  (void) mtkView: (MTKView * ) view drawableSizeWillChange: (CGSize) size {}

#pragma mark - Interaction

  -
  (void) handleApplicationWillResignActive: (NSNotification * ) notification {
    [self resetImGuiTouchState];
  }

  -
  (void) handleApplicationWillEnterForeground: (NSNotification * ) notification {
    [self restoreOverlayInteractionState];
  }

  -
  (void) handleApplicationDidBecomeActive: (NSNotification * ) notification {
    [self restoreOverlayInteractionState];
  }

  -
  (void) handleApplicationDidEnterBackground: (NSNotification * ) notification {
    [self resetImGuiTouchState];
  }

  -
  (void) updateIOWithTouchEvent: (UIEvent * ) event {
    if (!ImGui::GetCurrentContext()) {
      return;
    }
    ImGuiIO & io = ImGui::GetIO();
    UITouch * anyTouch = event.allTouches.anyObject;
    if (!anyTouch) {
      io.MouseDown[0] = false;
      return;
    }
    CGPoint touchLocation = [anyTouch locationInView: self.view];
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

  -
  (void) touchesBegan: (NSSet < UITouch * > * ) touches withEvent: (UIEvent * ) event {
    [self updateIOWithTouchEvent: event];
  }

  -
  (void) touchesMoved: (NSSet < UITouch * > * ) touches withEvent: (UIEvent * ) event {
    [self updateIOWithTouchEvent: event];
  }

  -
  (void) touchesCancelled: (NSSet < UITouch * > * ) touches withEvent: (UIEvent * ) event {
    [self updateIOWithTouchEvent: event];
  }

  -
  (void) touchesEnded: (NSSet < UITouch * > * ) touches withEvent: (UIEvent * ) event {
    [self updateIOWithTouchEvent: event];
  }

  -
  (void) dealloc {
    [NSNotificationCenter.defaultCenter removeObserver: self];
  }

#pragma esp method-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --

@end

typedef uintptr_t kaddr;
using namespace std;
using namespace SDK;

uint64_t getBaseAddress(const char * fileName) {
  for (int i = 0; i < _dyld_image_count(); i++) {
    if (strstr(_dyld_get_image_name(0), fileName)) {
      return _dyld_get_image_vmaddr_slide(0);
    }
  }
  return 0;
}

uint64_t getRealOffset(uint64_t offset) {
  uint64_t vmaddr = getBaseAddress("ShadowTrackerExtra");
  return vmaddr + offset;
}
long obbbbl() {
  return getRealOffset(gObject);
};
UWorld * GEWorld;
int GWorldNum = 0;
TUObjectArray gobjects;
UWorld * GetFullWorld() {
  if (GWorldNum == 0) {
    gobjects = UObject::GUObjectArray -> ObjObjects;
    for (int i = 0; i < gobjects.Num(); i++)
      if (auto obj = gobjects.GetByIndex(i)) {
        if (obj -> IsA(UEngine::StaticClass())) {
          auto GEngine = (UEngine * ) obj;
          if (GEngine) {
            auto ViewPort = GEngine -> GameViewport;
            if (ViewPort) {
              GEWorld = ViewPort -> World;
              GWorldNum = i;
              return ViewPort -> World;
            }
          }
        }
      }
  } else {
    auto GEngine = (UEngine * )(gobjects.GetByIndex(GWorldNum));
    if (GEngine) {
      auto ViewPort = GEngine -> GameViewport;
      if (ViewPort) {
        GEWorld = ViewPort -> World;
        return ViewPort -> World;
      }
    }
  }
  return 0;
}

TNameEntryArray * GetGNames() {
  return ((TNameEntryArray * ( * )())(
    (unsigned long) _dyld_get_image_vmaddr_slide(0) + gName))();
}

std::vector < AActor * > getActors() {
  auto World = GetFullWorld();
  if (!World)
    return std::vector < AActor * > ();

  auto PersistentLevel = World -> PersistentLevel;
  if (!PersistentLevel)
    return std::vector < AActor * > ();

  auto Actors = * (TArray < AActor * > * )((uintptr_t) PersistentLevel + 0xa0);

  std::vector < AActor * > actors;
  for (int i = 0; i < Actors.Num(); i++) {
    auto Actor = Actors[i];
    if (Actor) {
      actors.push_back(Actor);
    }
  }
  return actors;
}

FVector GetBoneLocationByName(ASTExtraPlayerCharacter * Actor,
  const char * BoneName) {
  return Actor -> GetBonePos(BoneName,
    FVector());
}

uintptr_t GetVirtualFunctionAddress(uintptr_t clazz, uintptr_t index) {
  if (!clazz) {
    return 0;
  }
  uintptr_t vtablePtr = * (uintptr_t * ) clazz;
  if (!vtablePtr) {
    return 0;
  }
  
  if (index < 0) {
    return 0;
  }
  return * ((uintptr_t * ) vtablePtr + index);
}
int glWidth, glHeight;

void RenderESP(ImDrawList * draw_list, int ScreenWidth, int ScreenHeight) {
  ASTExtraPlayerCharacter * localPlayer = 0;
  ASTExtraPlayerController * localPlayerController = 0;

  auto GWorld = GetFullWorld();
  if (!GWorld) {
    return;
  }

  std::vector < AActor * > AllActors = getActors();
  if (AllActors.empty()) {
    return;
  }

  UNetDriver * NetDriver = GWorld -> NetDriver;
  if (NetDriver && NetDriver -> ServerConnection) {
    localPlayerController = (ASTExtraPlayerController * ) NetDriver -> ServerConnection -> PlayerController;
  }
  if (!localPlayerController) {
    return;
  }

  for (auto Actor : AllActors) {
    if (!Actor || !Actor -> IsA(ASTExtraPlayerCharacter::StaticClass())) {
      continue;
    }
    auto Player = (ASTExtraPlayerCharacter * ) Actor;
    if (Player -> PlayerKey == localPlayerController -> PlayerKey) {
      localPlayer = Player;
      break;
    }
  }

  if (!localPlayer) {
    APawn * AcknowledgedPawn = localPlayerController -> AcknowledgedPawn;
    if (AcknowledgedPawn && AcknowledgedPawn -> IsA(ASTExtraPlayerCharacter::StaticClass())) {
      localPlayer = static_cast < ASTExtraPlayerCharacter * > (AcknowledgedPawn);
    } else if (localPlayerController -> Character && localPlayerController -> Character -> IsA(ASTExtraPlayerCharacter::StaticClass())) {
      localPlayer = static_cast < ASTExtraPlayerCharacter * > (localPlayerController -> Character);
    }
  }

  if (!localPlayerController -> RootComponent) {
    return;
  }

  AActor * LocalDistanceActor = localPlayer ? static_cast < AActor * > (localPlayer) : static_cast < AActor * > (localPlayerController);
  if (!LocalDistanceActor) {
    return;
  }

  const ProjectionContext Projection = MakeProjectionContext(localPlayerController, ScreenWidth, ScreenHeight);
  float ClosestGrenadeDistance = FLT_MAX;
  std::string ClosestGrenadeWarning;

  int TotalPlayer = 0;
  int TotalBot = 0;
  int TotalTeams = 0;
  int RealPlayers = 0;
  int AlivePlayerNum = 0;
  float MatchTime = 0.0f;

  if (Config.ESPMenu.ForFun && localPlayer) {
    FVector HeadWorld = localPlayer -> GetBonePos("Head", {});
    FVector RootWorld = localPlayer -> GetBonePos("Root", {});
    FVector2D HeadScreen;
    FVector2D RootScreen;
    if (ProjectWorldToOverlay(Projection, HeadWorld, & HeadScreen) && ProjectWorldToOverlay(Projection, RootWorld, & RootScreen)) {
      const float PlayerHeight = std::fabs(HeadScreen.Y - RootScreen.Y);
      const float FedoraScale = std::max(0.15f, std::min(0.34f, PlayerHeight / 320.0f));
      DrawFedoraHat(draw_list, ImVec2(HeadScreen.X, HeadScreen.Y - (24.0f * FedoraScale)), FedoraScale);
    }
  }

  for (auto Actor : AllActors) {
    if (!Actor) {
      continue;
    }

    if (Actor -> IsA(ASTExtraPlayerCharacter::StaticClass())) {
      auto Player = (ASTExtraPlayerCharacter * ) Actor;
      if (Player == localPlayer || Player -> PlayerKey == localPlayerController -> PlayerKey || Player -> TeamID == localPlayerController -> TeamID || Player -> bDead || Player -> bHidden || !Player -> RootComponent) {
        continue;
      }

      const float Distance = Player -> GetDistanceTo(LocalDistanceActor) / 100.0f;
      if (Distance > 400.0f) {
        continue;
      }

      const bool Bot = IsBot(Player);
      if (Config.ESPMenu.IgnoreBot && Bot) {
        continue;
      }
      if (Bot) {
        TotalBot++;
      } else {
        TotalPlayer++;
      }

      const bool IsEnemyAiming = Config.ESPMenu.Aiming && localPlayer && IsPlayerAimingAtLocal(Player, localPlayer);

      const FVector HeadPosition = Player -> GetBonePos("Head", {});
      const FVector RootPosition = Player -> GetBonePos("Root", {});
      const float CurrentHealth = Player -> Health <= 0.0f ? Player -> NearDeathBreath : Player -> Health;
      float MaxHealth = Player -> GetHPBarHealthMax();
      if (MaxHealth <= 0.0f) {
        MaxHealth = CurrentHealth > 100.0f ? CurrentHealth : 100.0f;
      }
      const float HealthRatio = Clamp01(CurrentHealth / MaxHealth);
      const bool IsVisible = localPlayerController -> PlayerCameraManager ? localPlayerController -> LineOfSightTo(localPlayerController -> PlayerCameraManager, HeadPosition, true) : localPlayerController -> LineOfSightTo(Player, {0, 0, 0}, true);
      const bool IsInvincibleState = IsPlayerInvincibleState(Player);
      AActor * CameraActor = localPlayerController -> PlayerCameraManager ? (AActor * ) localPlayerController -> PlayerCameraManager : nullptr;
      const ImU32 EspVisibilityColor = IsInvincibleState ? IM_COL32(255, 255, 0, 255) : (IsVisible ? IM_COL32(0, 255, 0, 255) : IM_COL32(255, 0, 0, 255));

      FVector2D HeadPos;
      FVector2D RootPos;
      if (!ProjectWorldToOverlay(Projection, HeadPosition, & HeadPos) || !ProjectWorldToOverlay(Projection, RootPosition, & RootPos)) {
        continue;
      }

      const float Height = std::fabs(HeadPos.Y - RootPos.Y);
      const float Width = Height * 0.65f;
      const float Left = HeadPos.X - (Width * 0.5f);
      const float Right = HeadPos.X + (Width * 0.5f);
      const float Top = HeadPos.Y;
      const float Bottom = RootPos.Y;

      if (Config.ESPMenu.Line) {
        draw_list -> AddLine(ImVec2(ScreenWidth * 0.5f, 0.0f), ImVec2(HeadPos.X, HeadPos.Y - 7.0f), EspVisibilityColor, 1.0f);
      }

      if (Config.ESPMenu.Box) {
        Box4Line(draw_list, 1.0f, Left, Top, Width, Height, ImColor(IM_COL32(255, 255, 255, 255)));
      }

      if (Config.ESPMenu.Health) {
        const float BarWidth = 4.0f;
        const float BarOffset = 5.0f;
        const float BarLeft = Left - BarOffset - BarWidth;
        const float FilledTop = Bottom - (Height * HealthRatio);
        const ImU32 HealthColor = GetHealthBarColor(HealthRatio);

        draw_list -> AddRectFilled(ImVec2(BarLeft, Top), ImVec2(BarLeft + BarWidth, Bottom), IM_COL32(0, 0, 0, 55));
        draw_list -> AddRectFilled(ImVec2(BarLeft, FilledTop), ImVec2(BarLeft + BarWidth, Bottom), HealthColor);
      }

      const float WeaponTextSize = GetScaledESPTextSize(WeaponSize, Distance);
      const float NameTextSize = GetScaledESPTextSize(NameSize, Distance);
      const float UIDTextSize = GetScaledESPTextSize(UIDSize, Distance);
      const float DistanceTextSize = GetScaledESPTextSize(DistanceSize, Distance);
      const float AimingTextSize = GetScaledESPTextSize(AimingSize, Distance);
      const float InvincibleTextSize = GetScaledESPTextSize(InvincibleSize, Distance);

      if (Config.ESPMenu.Weapon) {
        std::string WeaponText = "Fist";
        if (Player -> WeaponManagerComponent && Player -> WeaponManagerComponent -> CurrentWeaponReplicated) {
          WeaponText = OverlayTextRendererFStringToUTF8(Player -> WeaponManagerComponent -> CurrentWeaponReplicated -> GetWeaponName());
          if (WeaponText.empty()) {
            WeaponText = "Fist";
          }
        }
        OverlayTextRendererDraw(draw_list, WeaponTextSize, WeaponText, HeadPos.X, HeadPos.Y - (WeaponTextSize + 6.0f), WeaponText == "Fist" ? IM_COL32(0, 255, 0, 255) : IM_COL32(255, 255, 0, 255), Config.ESPMenu.TextBorder);
      }

      if (Config.ESPMenu.Skeleton) {
        const FVector Pelvis = Player -> GetBonePos("pelvis", {});
        const FVector Neck01 = Player -> GetBonePos("neck_01", {});
        const FVector UpperL = Player -> GetBonePos("upperarm_l", {});
        const FVector UpperR = Player -> GetBonePos("upperarm_r", {});
        const FVector LowerArmL = Player -> GetBonePos("lowerarm_l", {});
        const FVector LowerArmR = Player -> GetBonePos("lowerarm_r", {});
        const FVector HandL = Player -> GetBonePos("hand_l", {});
        const FVector HandR = Player -> GetBonePos("hand_r", {});
        const FVector ThighL = Player -> GetBonePos("thigh_l", {});
        const FVector ThighR = Player -> GetBonePos("thigh_r", {});
        const FVector CalfL = Player -> GetBonePos("calf_l", {});
        const FVector CalfR = Player -> GetBonePos("calf_r", {});
        const FVector FootL = Player -> GetBonePos("foot_l", {});
        const FVector FootR = Player -> GetBonePos("foot_r", {});

        FVector2D PelvisPos, Neck01Pos, UpperLPos, UpperRPos, LowerArmLPos, LowerArmRPos, HandLPos, HandRPos, ThighLPos, ThighRPos, CalfLPos, CalfRPos, FootLPos, FootRPos;
        if (ProjectWorldToOverlay(Projection, Pelvis, & PelvisPos) &&
            ProjectWorldToOverlay(Projection, Neck01, & Neck01Pos) &&
            ProjectWorldToOverlay(Projection, UpperL, & UpperLPos) &&
            ProjectWorldToOverlay(Projection, UpperR, & UpperRPos) &&
            ProjectWorldToOverlay(Projection, LowerArmL, & LowerArmLPos) &&
            ProjectWorldToOverlay(Projection, LowerArmR, & LowerArmRPos) &&
            ProjectWorldToOverlay(Projection, HandL, & HandLPos) &&
            ProjectWorldToOverlay(Projection, HandR, & HandRPos) &&
            ProjectWorldToOverlay(Projection, ThighL, & ThighLPos) &&
            ProjectWorldToOverlay(Projection, ThighR, & ThighRPos) &&
            ProjectWorldToOverlay(Projection, CalfL, & CalfLPos) &&
            ProjectWorldToOverlay(Projection, CalfR, & CalfRPos) &&
            ProjectWorldToOverlay(Projection, FootL, & FootLPos) &&
            ProjectWorldToOverlay(Projection, FootR, & FootRPos)) {
          const bool HeadVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, HeadPosition) : IsVisible;
          const bool NeckVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, Neck01) : IsVisible;
          const bool PelvisVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, Pelvis) : IsVisible;
          const bool UpperLVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, UpperL) : IsVisible;
          const bool UpperRVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, UpperR) : IsVisible;
          const bool LowerArmLVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, LowerArmL) : IsVisible;
          const bool LowerArmRVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, LowerArmR) : IsVisible;
          const bool HandLVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, HandL) : IsVisible;
          const bool HandRVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, HandR) : IsVisible;
          const bool ThighLVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, ThighL) : IsVisible;
          const bool ThighRVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, ThighR) : IsVisible;
          const bool CalfLVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, CalfL) : IsVisible;
          const bool CalfRVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, CalfR) : IsVisible;
          const bool FootLVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, FootL) : IsVisible;
          const bool FootRVisible = CameraActor ? IsBoneVisible(localPlayerController, CameraActor, FootR) : IsVisible;

          auto AddBoneSegment = [&](const FVector2D & Start, bool StartVisible, const FVector2D & End, bool EndVisible) {
            draw_list -> AddLine(ImVec2(Start.X, Start.Y), ImVec2(End.X, End.Y), GetBoneSegmentColor(StartVisible, EndVisible), 1.0f);
          };

          AddBoneSegment(HeadPos, HeadVisible, Neck01Pos, NeckVisible);
          AddBoneSegment(Neck01Pos, NeckVisible, PelvisPos, PelvisVisible);
          AddBoneSegment(Neck01Pos, NeckVisible, UpperLPos, UpperLVisible);
          AddBoneSegment(Neck01Pos, NeckVisible, UpperRPos, UpperRVisible);
          AddBoneSegment(UpperLPos, UpperLVisible, LowerArmLPos, LowerArmLVisible);
          AddBoneSegment(UpperRPos, UpperRVisible, LowerArmRPos, LowerArmRVisible);
          AddBoneSegment(LowerArmLPos, LowerArmLVisible, HandLPos, HandLVisible);
          AddBoneSegment(LowerArmRPos, LowerArmRVisible, HandRPos, HandRVisible);
          AddBoneSegment(PelvisPos, PelvisVisible, ThighLPos, ThighLVisible);
          AddBoneSegment(PelvisPos, PelvisVisible, ThighRPos, ThighRVisible);
          AddBoneSegment(ThighLPos, ThighLVisible, CalfLPos, CalfLVisible);
          AddBoneSegment(ThighRPos, ThighRVisible, CalfRPos, CalfRVisible);
          AddBoneSegment(CalfLPos, CalfLVisible, FootLPos, FootLVisible);
          AddBoneSegment(CalfRPos, CalfRVisible, FootRPos, FootRVisible);
        }
      }

      float TextOffsetY = 6.0f;
      if (Config.ESPMenu.Name || (Config.ESPMenu.Nation && !Bot)) {
        std::string Text;
        if (Config.ESPMenu.Name) {
          Text += Bot ? "Bot" : OverlayTextRendererFStringToUTF8(Player -> PlayerName);
        }
        if (Config.ESPMenu.Name && (Config.ESPMenu.Nation && !Bot)) {
          Text += " - ";
        }
        if (Config.ESPMenu.Nation && !Bot) {
          Text += OverlayTextRendererFStringToUTF8(Player -> Nation);
        }
        OverlayTextRendererDraw(draw_list, NameTextSize, Text, RootPos.X, RootPos.Y + TextOffsetY, CurrentHealth > 0.0f ? (Bot ? IM_COL32(0, 200, 255, 255) : IM_COL32(255, 255, 0, 255)) : IM_COL32(255, 255, 255, 255), Config.ESPMenu.TextBorder);
        TextOffsetY += GetScaledESPTextAdvance(NameTextSize);
      }

      if (Config.ESPMenu.UID && !Bot) {
        OverlayTextRendererDraw(draw_list, UIDTextSize, OverlayTextRendererFStringToUTF8(Player -> PlayerUID), RootPos.X, RootPos.Y + TextOffsetY, IM_COL32(255, 255, 255, 255), Config.ESPMenu.TextBorder);
        TextOffsetY += GetScaledESPTextAdvance(UIDTextSize);
      }

      if (Config.ESPMenu.Distance) {
        OverlayTextRendererDraw(draw_list, DistanceTextSize, std::to_string((int) Distance) + "m", RootPos.X, RootPos.Y + TextOffsetY, IM_COL32(255, 255, 255, 255), Config.ESPMenu.TextBorder);
        TextOffsetY += GetScaledESPTextAdvance(DistanceTextSize);
      }

      if (Config.ESPMenu.Aiming && IsEnemyAiming) {
        OverlayTextRendererDraw(draw_list, AimingTextSize, "AIMING", RootPos.X, RootPos.Y + TextOffsetY, IM_COL32(255, 0, 0, 255), Config.ESPMenu.TextBorder);
        TextOffsetY += GetScaledESPTextAdvance(AimingTextSize);
      }

      if (Config.ESPMenu.Invincible && IsInvincibleState) {
        OverlayTextRendererDraw(draw_list, InvincibleTextSize, "INVINCIBLE", RootPos.X, RootPos.Y + TextOffsetY, IM_COL32(255, 255, 0, 255), Config.ESPMenu.TextBorder);
      }
    } else if (Actor -> IsA(ASTExtraVehicleBase::StaticClass())) {
      auto Vehicle = (ASTExtraVehicleBase * ) Actor;
      if (Vehicle -> bHidden) {
        continue;
      }
      const float Distance = Vehicle -> GetDistanceTo(LocalDistanceActor) / 100.0f;
      if (Distance > 400.0f) {
        continue;
      }
      FVector2D VehiclePos;
      if (Config.ESPMenu.Vehicle && ProjectWorldToOverlay(Projection, Vehicle -> K2_GetActorLocation(), & VehiclePos)) {
        std::string VehicleName = GetVehicleType(Vehicle -> GetName());
        if (VehicleName == "Unknown") {
          VehicleName = Vehicle -> GetName();
        }
        OverlayTextRendererDraw(draw_list, 15.0f, VehicleName + " - " + std::to_string((int) Distance) + "m", VehiclePos.X, VehiclePos.Y + 5.0f, IM_COL32(255, 255, 0, 255), Config.ESPMenu.TextBorder);
      }
    } else if (Actor -> IsA(APlayerTombBox::StaticClass())) {
      auto TombBox = (APlayerTombBox * ) Actor;
      if (TombBox -> bHidden) {
        continue;
      }
      const float Distance = TombBox -> GetDistanceTo(LocalDistanceActor) / 100.0f;
      if (Distance > 400.0f) {
        continue;
      }
      FVector2D TombBoxPos;
      if (Config.ESPMenu.LootBox && ProjectWorldToOverlay(Projection, TombBox -> K2_GetActorLocation(), & TombBoxPos)) {
        OverlayTextRendererDraw(draw_list, 15.0f, TombBox -> GetName() + " - " + std::to_string((int) Distance) + "m", TombBoxPos.X, TombBoxPos.Y, IM_COL32(255, 255, 255, 255), Config.ESPMenu.TextBorder);
      }
    } else if (Actor -> IsA(ASTExtraGrenadeBase::StaticClass())) {
      auto Grenade = (ASTExtraGrenadeBase * ) Actor;
      if (Grenade -> bHidden) {
        continue;
      }
      const float Distance = Grenade -> GetDistanceTo(LocalDistanceActor) / 100.0f;
      if (Distance > 400.0f) {
        continue;
      }
      FVector2D GrenadePos;
      if (Config.ESPMenu.Throwables && ProjectWorldToOverlay(Projection, Grenade -> K2_GetActorLocation(), & GrenadePos)) {
        const std::string GrenadeType = GetGrenadeType(Grenade -> GetName());
        const ImU32 DangerColor = GetGrenadeDangerColor(Distance);
        const std::string Label = (GrenadeType == "!!!" ? Grenade -> GetName() : GrenadeType) + " - " + std::to_string((int) Distance) + "m";
        OverlayTextRendererDraw(draw_list, 15.0f, Label, GrenadePos.X, GrenadePos.Y, DangerColor, Config.ESPMenu.TextBorder);
        if (GrenadeType != "Smoke" && GrenadeType != "!!!") {
          DrawGrenadeDangerCircles(draw_list, GrenadePos, Distance);
          if (Distance < ClosestGrenadeDistance) {
            ClosestGrenadeDistance = Distance;
            ClosestGrenadeWarning = GetGrenadeWarningMessage(GrenadeType);
          }
        }
      }
    } else if (Actor -> IsA(ASTExtraGameStateBase::StaticClass())) {
      auto GameState = (ASTExtraGameStateBase * ) Actor;
      AlivePlayerNum = GameState -> AlivePlayerNum;
      TotalTeams = GameState -> AliveTeamNum;
      RealPlayers = GameState -> PlayerNum;
      MatchTime = GameState -> ElapsedTime;
    } else if (Config.ItemMenu.Enable && !Actor -> bHidden) {
      const std::string ActorName = Actor -> GetName();
      const ItemFilterDefinition * ItemDefinition = GetItemDefinition(ActorName);
      if (!ItemDefinition) {
        continue;
      }

      const float Distance = Actor -> GetDistanceTo(LocalDistanceActor) / 100.0f;
      const float MaxDistance = ItemDefinition -> Group == ItemGroup::World ? 1200.0f : 250.0f;
      if (Distance > MaxDistance) {
        continue;
      }

      FVector2D ItemPos;
      if (!ProjectWorldToOverlay(Projection, Actor -> K2_GetActorLocation(), & ItemPos)) {
        continue;
      }

      OverlayTextRendererDraw(draw_list, 14.0f, std::string(ItemDefinition -> Result) + " - " + std::to_string((int) Distance) + "m", ItemPos.X, ItemPos.Y, GetItemColor(ItemDefinition -> Group), Config.ESPMenu.TextBorder);
    }
  }

  if (!ClosestGrenadeWarning.empty()) {
    OverlayTextRendererDraw(draw_list, 20.0f, ClosestGrenadeWarning, ScreenWidth * 0.5f, 125.0f, GetGrenadeDangerColor(ClosestGrenadeDistance), true);
  }

  if (Config.ESPMenu.Count) {
    ImGui::PushStyleVar(ImGuiStyleVar_WindowRounding, 6.0f);
    ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 1.0f);
    ImGui::SetNextWindowBgAlpha((TotalPlayer + TotalBot > 0) ? 0.60f : 0.42f);
    ImGui::SetNextWindowPos(ImVec2(ImGui::GetMainViewport() -> GetCenter().x, 85.0f), ImGuiCond_FirstUseEver, ImVec2(0.5f, 0.5f));
    if (ImGui::Begin("##TotalEnemy", 0, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoNav)) {
      ImGui::Text("Total enemy around you: %d", TotalPlayer + TotalBot);
    }
    ImGui::PopStyleVar(2);
    ImGui::End();
  }

  if (Config.ESPMenu.GameInfo) {
    ImGui::PushStyleVar(ImGuiStyleVar_WindowRounding, 8.0f);
    ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 1.0f);
    ImGui::SetNextWindowBgAlpha(0.55f);
    ImGui::SetNextWindowPos(ImVec2(340.0f, 35.0f), ImGuiCond_FirstUseEver, ImVec2(0.5f, 0.5f));
    if (ImGui::Begin("##GameInfo", 0, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoNav)) {
      ImGui::Text("Game Information");
      ImGui::Separator();
      if (AlivePlayerNum == 0 && TotalTeams == 0 && RealPlayers == 0) {
        ImGui::Text("Not in match.");
      } else {
        ImGui::Text("%d players with %d teams, real players: %d", AlivePlayerNum, TotalTeams, RealPlayers);
        ImGui::Separator();
        if (AlivePlayerNum <= 4 && TotalTeams == 1) {
          ImGui::Text("Connected to lobby, please exit.");
        } else {
          ImGui::Text("In match (%d seconds)", (int) MatchTime);
        }
      }
    }
    ImGui::PopStyleVar(2);
    ImGui::End();
  }

  g_LocalPlayer = localPlayer;
  g_PlayerController = localPlayerController;
}
@implementation metalbiew (Initialization)
  + (void) load {
    FName::GNames = GetGNames();
    while (!FName::GNames) {
      FName::GNames = GetGNames();
      sleep(1);
    }

    UObject::GUObjectArray = (FUObjectArray * )(obbbbl());

    while (!UObject::GUObjectArray) {
      UObject::GUObjectArray = (FUObjectArray * )(obbbbl());
      sleep(1);
    }

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^ {
      static metalbiew *vc;
      static dispatch_once_t onceToken;
      dispatch_once(&onceToken, ^{
        vc = [[metalbiew alloc] init];
        UIWindow *window = nil;
        if (@available(iOS 13.0, *)) {
            for (UIWindowScene* windowScene in [UIApplication sharedApplication].connectedScenes) {
                if (windowScene.activationState == UISceneActivationStateForegroundActive) {
                    window = windowScene.windows.firstObject;
                    break;
                }
            }
        }
        if (!window) {
            window = [UIApplication sharedApplication].keyWindow;
        }
        if (!window && [UIApplication sharedApplication].windows.count > 0) {
            window = [UIApplication sharedApplication].windows[0];
        }
        
        if (window) {
            vc.view.frame = window.bounds;
            vc.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [window addSubview:vc.view];
        }
      });
    });
  }
@end
