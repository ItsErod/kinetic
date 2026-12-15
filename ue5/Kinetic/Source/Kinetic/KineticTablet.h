#pragma once

#include "CoreMinimal.h"
#include "Components/SceneComponent.h"
#include "KineticTablet.generated.h"

class AKineticCharacter;
class UCanvas;
class UCanvasRenderTarget2D;
class UFont;
class UMaterialInstanceDynamic;
class UPoseableMeshComponent;
class UStaticMeshComponent;

UENUM()
enum class EKineticTabletTab : uint8
{
	Map,
	Objectives,
	Scoreboard,
	Loadout,
	Settings,
	Messages,
	Logs,
	Menu,
	Count UMETA(Hidden)
};

/**
 * KINETIC wrist tablet, the Unreal port of the Godot tablet (scripts/game/tablet_arm.gd, scripts/ui/wrist_tablet.gd,
 * scripts/tablet/tablet_ui.gd and the page_*.gd pages).
 *
 * Tab raises the left forearm (the soldier kit's own arm, sleeve, glove and wrist unit) low and left in front of the
 * camera, screen turned to the eye. A hologram of the tablet screen unfolds out of the wrist and settles centred on the
 * view, about 78 percent of the width. In match mode it shows a tab row: MAP, OBJECTIVES, SCOREBOARD, LOADOUT,
 * SETTINGS, MESSAGES, LOGS and MENU. Q and E switch tabs, arrows or the mouse wheel pick rows, left and right change a
 * value, Enter or the left mouse button confirm, Tab or Esc lowers it. The game never pauses: movement runs at
 * MoveScale, firing and aiming are blocked and the K7 drops out of the way.
 *
 * Attach it to the player camera; its component space is camera space (X forward, Y right, Z up, cm).
 * Tunable in DefaultGame.ini under [/Script/Kinetic.KineticTabletComponent].
 */
UCLASS(Config = Game, ClassGroup = (Kinetic), meta = (BlueprintSpawnableComponent))
class KINETIC_API UKineticTabletComponent : public USceneComponent
{
	GENERATED_BODY()

public:
	UKineticTabletComponent();

	virtual void BeginPlay() override;
	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	void Toggle();
	void Raise();
	void Lower();
	/** Up or on its way up. */
	bool IsUp() const { return bWantUp; }
	/** 0 lowered to 1 raised, eased. */
	float GetRaise() const { return RaiseAlpha; }
	float GetMoveScale() const { return FMath::Lerp(1.f, MoveScale, RaiseAlpha); }

	void NextTab(int32 Dir);
	void SetTab(EKineticTabletTab InTab);
	EKineticTabletTab GetTab() const { return Tab; }
	void NavRow(int32 Dir);
	void NavValue(int32 Dir);
	void Accept();
	void Back();

	/** Adds a line to the LOGS page of the local player's tablet. */
	static void AddLog(const UObject* WorldContext, const FString& Line);

	// Tuning ------------------------------------------------------------------------------------

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float RaiseTime = 0.35f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float LowerTime = 0.25f;

	/** Raised wrist unit centre in camera space (cm): low and left, about a forearm away. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	FVector WristRaised = FVector(33.f, -11.f, -17.f);

	/** Roll of the raised wrist unit around the line of sight (deg). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float WristRollDeg = 10.f;

	/** Lowered wrist unit centre in camera space (cm), hanging at the side out of view. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	FVector WristLowered = FVector(8.f, -30.f, -80.f);

	/** Forearm direction (elbow to wrist) in the screen's frame: into the screen, screen right, screen up. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	FVector ForearmInScreen = FVector(0.56f, 0.82f, 0.18f);

	/** Depth of the screen above the forearm's bone line (cm). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float SocketDepth = 5.5f;

	/** Where the wrist unit sits along the forearm, elbow 0 to wrist 1 (matches build_soldier.py). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float SocketAlong = 0.62f;

	/** Left shoulder in camera space (cm). The arm reaches from here; it is off screen. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	FVector Shoulder = FVector(-8.f, -20.f, -24.f);

	/** Hologram distance in front of the eye (cm), share of the view width it fills, and its height cap. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float HoloDistance = 40.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float ScreenFraction = 0.78f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float HoloMaxHeight = 0.9f;

	/** Share of the raise before the hologram starts to unfold out of the wrist. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float HoloUnfoldStart = 0.35f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float HoloBrightness = 3.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float HoloOpacity = 0.94f;

	/** Movement speed scale while raised, and the field of view pulled in (deg). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float MoveScale = 0.5f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float FovPullDeg = 3.f;

	/** Idle motion of the raised arm: breathing (cm, Hz) and a slower two axis sway (cm, deg, Hz). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float BreathAmp = 0.4f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float BreathHz = 0.25f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float SwayAmp = 0.3f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float SwayRotDeg = 0.6f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float SwayHz = 0.13f;

	/** Screen redraws per second while visible. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Tablet")
	float ScreenHz = 30.f;

private:
	UFUNCTION()
	void DrawScreen(UCanvas* Canvas, int32 Width, int32 Height);

	void BuildArm();
	void PoseArm(const FTransform& Socket);
	FTransform SocketFrame() const;
	void UpdateHolo(const FTransform& Socket);
	AKineticCharacter* GetCharacter() const;
	void CacheMap();
	int32 RowCount() const;
	int32 PlayerKills() const;

	// Drawing helpers, all in screen pixels (1280 x 800).
	void Box(float X, float Y, float W, float H, const FLinearColor& C);
	void Frame(float X, float Y, float W, float H, const FLinearColor& C, float T = 2.f);
	void Line(float X0, float Y0, float X1, float Y1, const FLinearColor& C, float T = 2.f);
	void Text(float X, float Y, const FString& S, const FLinearColor& C, float Scale = 1.f, bool bRight = false);
	float TextWidth(const FString& S, float Scale) const;

	void DrawChrome();
	void DrawMap(float X, float Y, float W, float H);
	void DrawObjectives(float X, float Y, float W, float H);
	void DrawScoreboard(float X, float Y, float W, float H);
	void DrawLoadout(float X, float Y, float W, float H);
	void DrawSettings(float X, float Y, float W, float H);
	void DrawMessages(float X, float Y, float W, float H);
	void DrawLogs(float X, float Y, float W, float H);
	void DrawMenu(float X, float Y, float W, float H);
	void DrawRows(float X, float Y, float W, const TArray<FString>& Labels, const TArray<FString>& Values);

	UPROPERTY(Transient)
	TObjectPtr<UPoseableMeshComponent> Arm;

	UPROPERTY(Transient)
	TObjectPtr<UStaticMeshComponent> Holo;

	UPROPERTY(Transient)
	TObjectPtr<UCanvasRenderTarget2D> Screen;

	UPROPERTY(Transient)
	TObjectPtr<UMaterialInstanceDynamic> HoloMaterial;

	UPROPERTY(Transient)
	TObjectPtr<UFont> Font;

	UCanvas* Cv = nullptr;

	bool bWantUp = false;
	float RaiseLinear = 0.f;
	float RaiseAlpha = 0.f;
	float Clock = 0.f;
	float RedrawT = 0.f;
	float TabFlash = 0.f;
	EKineticTabletTab Tab = EKineticTabletTab::Map;
	int32 Row[(int32)EKineticTabletTab::Count] = {};

	// Arm reference pose, component space of the mesh.
	bool bArmReady = false;
	FTransform RefUpper, RefLower;
	FVector RefForearmNormal = FVector::UpVector;
	FVector RefForearmDir = FVector::ForwardVector;
	float UpperLen = 28.f;
	float ForearmLen = 26.f;

	// Loadout: index into each slot's option list (applies next round).
	int32 Pick[3] = {0, 0, 0};

	struct FLogLine
	{
		float Time;
		FString Text;
	};
	TArray<FLogLine> Logs;

	struct FMapBox
	{
		FBox2D Box;
		float Top;
	};
	TArray<FMapBox> MapBoxes;
	bool bMapCached = false;
};
