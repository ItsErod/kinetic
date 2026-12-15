#include "KineticTablet.h"

#include "KineticCarbineComponent.h"
#include "KineticCharacter.h"
#include "KineticHUD.h"
#include "KineticExtractionRound.h"
#include "KineticSoldier.h"

#include "AnimationRuntime.h"
#include "Camera/CameraComponent.h"
#include "CanvasItem.h"
#include "Components/PoseableMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/Canvas.h"
#include "Engine/CanvasRenderTarget2D.h"
#include "Engine/Engine.h"
#include "Engine/Font.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "RenderUtils.h"

namespace
{
	// Palette from the Godot tablet theme (tablet_theme.gd) and the concept book.
	const FLinearColor Bg(0.006f, 0.012f, 0.022f, 1.f);
	const FLinearColor Panel(0.018f, 0.026f, 0.04f, 1.f);
	const FLinearColor TextC(0.92f, 0.94f, 0.96f, 1.f);
	const FLinearColor Muted(0.55f, 0.6f, 0.66f, 1.f);
	const FLinearColor Red(1.f, 0.25f, 0.2f, 1.f);
	const FLinearColor Blue(0.25f, 0.55f, 1.f, 1.f);
	const FLinearColor Cyan(0.3f, 0.9f, 1.f, 1.f);
	const FLinearColor Amber(1.f, 0.75f, 0.2f, 1.f);

	const TCHAR* TabNames[] = {TEXT("MAP"), TEXT("OBJECTIVES"), TEXT("SCOREBOARD"), TEXT("LOADOUT"), TEXT("SETTINGS"),
		TEXT("MESSAGES"), TEXT("LOGS"), TEXT("MENU")};

	constexpr float ScreenW = 1280.f;
	constexpr float ScreenH = 800.f;
	constexpr float TopBarH = 64.f;
	constexpr float TabBarH = 54.f;
	constexpr float HintBarH = 44.f;

	struct FAttachment
	{
		const TCHAR* Name;
		int32 Kills;     // unlock by playing (design decision 17)
		float Recoil;    // relative to stock, for the stat bars
		float Handling;
		float Range;
	};
	const FAttachment Sights[] = {
		{TEXT("KR-1 REFLEX"), 0, 0.f, 0.f, 0.f},
		{TEXT("HX-2 HOLO"), 5, 0.f, -0.05f, 0.1f},
		{TEXT("P3 PRISM 3X"), 15, 0.f, -0.2f, 0.35f},
	};
	const FAttachment Grips[] = {
		{TEXT("NONE"), 0, 0.f, 0.f, 0.f},
		{TEXT("ANGLED"), 3, -0.08f, 0.12f, 0.f},
		{TEXT("VERTICAL"), 8, -0.18f, -0.05f, 0.f},
	};
	const FAttachment Muzzles[] = {
		{TEXT("FLASH HIDER"), 0, 0.f, 0.f, 0.f},
		{TEXT("COMPENSATOR"), 6, -0.15f, -0.03f, -0.05f},
		{TEXT("SUPPRESSOR"), 12, -0.05f, -0.08f, 0.15f},
	};
	const FAttachment* SlotOptions[] = {Sights, Grips, Muzzles};
	const TCHAR* SlotNames[] = {TEXT("SIGHT"), TEXT("GRIP"), TEXT("MUZZLE")};

	// Radio chatter from the named contractors (design decision 16: bots with a personality and a play style).
	struct FRadio
	{
		const TCHAR* Who;
		bool bKestrel;
		const TCHAR* Line;
	};
	const FRadio Radio[] = {
		{TEXT("OPS"), false, TEXT("Extraction rounds run on the rooftops: -KineticMap=Rooftops. Data, pad, VTOL.")},
		{TEXT("VEX"), true, TEXT("Bastion's on the range again. Keep your heads down and let them come.")},
		{TEXT("ANVIL"), false, TEXT("Holding the vault boxes. Slow and steady, nobody gets past me.")},
		{TEXT("KITE"), true, TEXT("Flanking wide on the left. Don't follow me, you'll only slow me down.")},
		{TEXT("ROOK"), false, TEXT("Running the wall lane. Eyes on my six, I'm not stopping.")},
		{TEXT("HARROW"), true, TEXT("Two clean hits beat ten loud ones. Count your shots.")},
		{TEXT("MOSS"), false, TEXT("Got the corridor. Quiet out here. Too quiet.")},
	};

	FVector SafeNormal(const FVector& V, const FVector& Fallback)
	{
		const FVector N = V.GetSafeNormal();
		return N.IsNearlyZero() ? Fallback : N;
	}

	float EaseCubic(float K)
	{
		return K < 0.5f ? 4.f * K * K * K : 1.f - FMath::Pow(-2.f * K + 2.f, 3.f) * 0.5f;
	}
}

UKineticTabletComponent::UKineticTabletComponent()
{
	PrimaryComponentTick.bCanEverTick = true;
	// After the character has moved the camera, so the arm and hologram do not lag a frame.
	PrimaryComponentTick.TickGroup = TG_PostPhysics;
}

void UKineticTabletComponent::BeginPlay()
{
	Super::BeginPlay();
	Font = GEngine ? GEngine->GetLargeFont() : nullptr;
	BuildArm();

	// Hologram plane: the engine's 1 m plane, scaled each frame, with the tablet UI drawn into a render target.
	Holo = NewObject<UStaticMeshComponent>(GetOwner(), TEXT("TabletHolo"));
	Holo->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Plane.Plane")));
	Holo->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Holo->SetCastShadow(false);
	Holo->SetOnlyOwnerSee(true);
	Holo->SetupAttachment(this);
	Holo->RegisterComponent();
	Holo->SetVisibility(false);

	Screen = UCanvasRenderTarget2D::CreateCanvasRenderTarget2D(this, UCanvasRenderTarget2D::StaticClass(), (int32)ScreenW, (int32)ScreenH);
	if (Screen)
	{
		Screen->ClearColor = Bg;
		Screen->OnCanvasRenderTargetUpdate.AddDynamic(this, &UKineticTabletComponent::DrawScreen);
	}
	if (UMaterialInterface* M = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Generated/Materials/M_KinScreen.M_KinScreen"), nullptr, LOAD_NoWarn | LOAD_Quiet))
	{
		HoloMaterial = UMaterialInstanceDynamic::Create(M, this);
		HoloMaterial->SetTextureParameterValue(TEXT("Screen"), Screen);
		Holo->SetMaterial(0, HoloMaterial);
	}
	else
	{
		UE_LOG(LogTemp, Warning, TEXT("KINETIC: M_KinScreen missing, run Tools/Unreal/make_ui_materials.py. The tablet hologram stays blank."));
	}
	AddLog(this, TEXT("Field unit online"));
}

AKineticCharacter* UKineticTabletComponent::GetCharacter() const
{
	return Cast<AKineticCharacter>(GetOwner());
}

// Arm ---------------------------------------------------------------------------------------------

void UKineticTabletComponent::BuildArm()
{
	USkeletalMesh* Mesh = LoadObject<USkeletalMesh>(nullptr, TEXT("/Game/Generated/Characters/Soldier/SKM_Soldier.SKM_Soldier"), nullptr, LOAD_NoWarn | LOAD_Quiet);
	if (!Mesh)
	{
		Mesh = LoadObject<USkeletalMesh>(nullptr, TEXT("/Game/Characters/Mannequins/Meshes/SKM_Manny_Simple.SKM_Manny_Simple"), nullptr, LOAD_NoWarn | LOAD_Quiet);
	}
	if (!Mesh)
	{
		return;
	}
	Arm = NewObject<UPoseableMeshComponent>(GetOwner(), TEXT("TabletArm"));
	Arm->SetSkinnedAssetAndUpdate(Mesh);
	Arm->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Arm->SetCastShadow(false);
	Arm->SetOnlyOwnerSee(true);
	Arm->bUseBoundsFromLeaderPoseComponent = false;
	// The arm swings through the whole view; keep it from being culled on stale bounds.
	Arm->SetBoundsScale(20.f);
	Arm->SetupAttachment(this);
	Arm->RegisterComponent();
	Arm->SetVisibility(false);

	// Team band on the sleeve: the player runs with Bastion on the test course.
	const int32 TeamSlot = Arm->GetMaterialIndex(TEXT("M_Team"));
	if (TeamSlot != INDEX_NONE)
	{
		if (UMaterialInstanceDynamic* MID = Arm->CreateDynamicMaterialInstance(TeamSlot))
		{
			MID->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.025f, 0.11f, 0.62f));
		}
	}

	const FReferenceSkeleton& Ref = Mesh->GetRefSkeleton();
	const int32 U = Ref.FindBoneIndex(TEXT("upperarm_l"));
	const int32 L = Ref.FindBoneIndex(TEXT("lowerarm_l"));
	const int32 H = Ref.FindBoneIndex(TEXT("hand_l"));
	if (U == INDEX_NONE || L == INDEX_NONE || H == INDEX_NONE)
	{
		return;
	}
	RefUpper = FAnimationRuntime::GetComponentSpaceTransformRefPose(Ref, U);
	RefLower = FAnimationRuntime::GetComponentSpaceTransformRefPose(Ref, L);
	const FTransform RefHand = FAnimationRuntime::GetComponentSpaceTransformRefPose(Ref, H);
	UpperLen = FVector::Dist(RefUpper.GetLocation(), RefLower.GetLocation());
	ForearmLen = FVector::Dist(RefLower.GetLocation(), RefHand.GetLocation());

	// The wrist unit's screen normal in the reference pose, built the same way build_soldier.py places it:
	// 60 percent up, 40 percent out to the side, square to the forearm.
	const FVector D = (RefHand.GetLocation() - RefLower.GetLocation()).GetSafeNormal();
	const FVector Up = SafeNormal(FVector::UpVector - D * D.Z, FVector::UpVector);
	FVector Out = SafeNormal(FVector::CrossProduct(D, FVector::UpVector), FVector::RightVector);
	if (Out.X < 0.f)
	{
		Out = -Out;
	}
	RefForearmNormal = SafeNormal(Up * 0.6f + Out * 0.4f, Up);
	RefForearmDir = D;
	bArmReady = true;
}

FTransform UKineticTabletComponent::SocketFrame() const
{
	// Frame axes: X into the screen (away from the eye), Y screen right, Z screen up.
	auto Frame = [](const FVector& Pos, const FVector& Into, float RollDeg)
	{
		const FVector X = SafeNormal(Into, FVector::ForwardVector);
		const FVector Z0 = SafeNormal(FVector::UpVector - X * FVector::DotProduct(X, FVector::UpVector), FVector::UpVector);
		const FVector Y0 = FVector::CrossProduct(Z0, X);
		FQuat Q = FMatrix(X, Y0, Z0, FVector::ZeroVector).ToQuat();
		Q = Q * FQuat(FVector::ForwardVector, FMath::DegreesToRadians(RollDeg));
		return FTransform(Q, Pos);
	};

	FTransform Raised = Frame(WristRaised, WristRaised, WristRollDeg);
	// Idle motion, only while raised.
	const float S = RaiseAlpha;
	if (S > 0.f)
	{
		const float Br = FMath::Sin(2.f * UE_PI * BreathHz * Clock) * BreathAmp;
		const float Sw = FMath::Sin(2.f * UE_PI * SwayHz * Clock);
		const float Sw2 = FMath::Sin(2.f * UE_PI * SwayHz * 1.7f * Clock + 1.3f);
		Raised.AddToTranslation(FVector(Sw2 * SwayAmp * 0.5f, Sw * SwayAmp, Br) * S);
		const FRotator Wobble(Sw * SwayRotDeg * S, Sw2 * SwayRotDeg * S, Sw * 0.5f * SwayRotDeg * S);
		Raised.SetRotation(Raised.GetRotation() * Wobble.Quaternion());
	}
	// Lowered: hanging at the side, screen facing out.
	const FTransform Lowered = Frame(WristLowered, FVector(0.3f, 1.f, 0.f), -60.f);

	FTransform Out;
	Out.Blend(Lowered, Raised, RaiseAlpha);
	return Out;
}

void UKineticTabletComponent::PoseArm(const FTransform& Socket)
{
	if (!Arm || !bArmReady)
	{
		return;
	}
	const FVector Into = Socket.GetUnitAxis(EAxis::X);
	const FVector Right = Socket.GetUnitAxis(EAxis::Y);
	const FVector UpS = Socket.GetUnitAxis(EAxis::Z);
	const FVector Normal = -Into;
	const FVector Dir = SafeNormal(Into * ForearmInScreen.X + Right * ForearmInScreen.Y + UpS * ForearmInScreen.Z, Right);

	// Forearm bone line under the screen, then the elbow along it.
	const FVector Axis = Socket.GetLocation() + Into * SocketDepth;
	const FVector Elbow = Axis - Dir * ForearmLen * SocketAlong;
	// The upper arm points back toward the shoulder at its real length (the shoulder slides, it is off screen).
	const FVector ShoulderAt = Elbow + SafeNormal(Shoulder - Elbow, -FVector::UpVector) * UpperLen;

	const FVector RefUpperDir = (RefLower.GetLocation() - RefUpper.GetLocation()).GetSafeNormal();
	const FQuat UpperQ = FQuat::FindBetweenNormals(RefUpperDir, SafeNormal(Elbow - ShoulderAt, Dir)) * RefUpper.GetRotation();

	// Forearm: map the reference (forearm direction, screen normal) frame onto the wanted one.
	const FQuat From = FRotationMatrix::MakeFromXZ(RefForearmDir, RefForearmNormal).ToQuat();
	const FQuat To = FRotationMatrix::MakeFromXZ(Dir, Normal).ToQuat();
	const FQuat LowerQ = To * From.Inverse() * RefLower.GetRotation();

	// Everything but the left arm collapses into a point behind the eye; the arm bones are then placed in camera space.
	Arm->SetBoneTransformByName(TEXT("root"), FTransform(FQuat::Identity, FVector(-60.f, 0.f, 0.f), FVector(0.001f)), EBoneSpaces::ComponentSpace);
	Arm->SetBoneTransformByName(TEXT("upperarm_l"), FTransform(UpperQ, ShoulderAt), EBoneSpaces::ComponentSpace);
	Arm->SetBoneTransformByName(TEXT("lowerarm_l"), FTransform(LowerQ, Elbow), EBoneSpaces::ComponentSpace);
}

void UKineticTabletComponent::UpdateHolo(const FTransform& Socket)
{
	if (!Holo)
	{
		return;
	}
	const float K = FMath::Clamp((RaiseAlpha - HoloUnfoldStart) / FMath::Max(1.f - HoloUnfoldStart, 0.01f), 0.f, 1.f);
	const float P = EaseCubic(K);
	const bool bShow = P > 0.001f && HoloMaterial;
	Holo->SetVisibility(bShow);
	if (!bShow)
	{
		return;
	}

	// Size for the live field of view (Unreal fov is horizontal).
	float Fov = 90.f;
	float Aspect = 16.f / 9.f;
	if (const AKineticCharacter* C = GetCharacter())
	{
		Fov = C->GetCamera()->FieldOfView;
	}
	if (GEngine && GEngine->GameViewport)
	{
		FVector2D VS;
		GEngine->GameViewport->GetViewportSize(VS);
		if (VS.Y > 0.f)
		{
			Aspect = VS.X / VS.Y;
		}
	}
	const float ViewW = 2.f * HoloDistance * FMath::Tan(FMath::DegreesToRadians(Fov) * 0.5f);
	float W = ScreenFraction * ViewW;
	float H = W * ScreenH / ScreenW;
	const float MaxH = HoloMaxHeight * ViewW / Aspect;
	if (H > MaxH)
	{
		H = MaxH;
		W = H * ScreenW / ScreenH;
	}

	// The engine plane: normal along local Z, texture U along local X and V along local Y. So local X goes to the
	// screen's right, local Y down, and Z (= X cross Y) toward the eye.
	auto PlaneAt = [](const FVector& Pos, const FVector& Into, const FVector& Up, float Wd, float Ht)
	{
		const FVector Right = FVector::CrossProduct(Up, Into);
		const FQuat Q = FRotationMatrix::MakeFromZX(-Into, Right).ToQuat();
		return FTransform(Q, Pos, FVector(Wd / 100.f, Ht / 100.f, 1.f));
	};
	const FTransform AtWrist = PlaneAt(Socket.GetLocation(), Socket.GetUnitAxis(EAxis::X), Socket.GetUnitAxis(EAxis::Z), 6.f, 3.75f);
	const FTransform Settled = PlaneAt(FVector(HoloDistance, 0.f, 0.f), FVector::ForwardVector, FVector::UpVector, W, H);
	FTransform T;
	T.Blend(AtWrist, Settled, P);
	Holo->SetRelativeTransform(T);
	HoloMaterial->SetScalarParameterValue(TEXT("Opacity"), HoloOpacity * FMath::Min(1.f, P * 1.5f));
	HoloMaterial->SetScalarParameterValue(TEXT("Brightness"), HoloBrightness * (1.f + TabFlash * 0.6f));
}

// Tick --------------------------------------------------------------------------------------------

void UKineticTabletComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);
	const float Dt = DeltaTime;
	Clock += Dt;
	TabFlash = FMath::Max(0.f, TabFlash - Dt * 8.f);

	const float Rate = bWantUp ? 1.f / FMath::Max(RaiseTime, 0.01f) : -1.f / FMath::Max(LowerTime, 0.01f);
	RaiseLinear = FMath::Clamp(RaiseLinear + Rate * Dt, 0.f, 1.f);
	RaiseAlpha = EaseCubic(RaiseLinear);

	if (AKineticCharacter* C = GetCharacter())
	{
		if (UKineticCarbineComponent* Gun = C->GetCarbine())
		{
			Gun->SetLowered(RaiseAlpha);
		}
	}

	const bool bArmShown = RaiseAlpha > 0.02f;
	if (Arm)
	{
		Arm->SetVisibility(bArmShown);
	}
	const FTransform Socket = SocketFrame();
	if (bArmShown)
	{
		PoseArm(Socket);
	}
	UpdateHolo(Socket);

	if (Holo && Holo->IsVisible() && Screen)
	{
		RedrawT -= Dt;
		if (RedrawT <= 0.f)
		{
			RedrawT = 1.f / FMath::Max(ScreenHz, 1.f);
			Screen->UpdateResource();
		}
	}
}

// Control -----------------------------------------------------------------------------------------

void UKineticTabletComponent::Toggle()
{
	bWantUp ? Lower() : Raise();
}

void UKineticTabletComponent::Raise()
{
	if (bWantUp)
	{
		return;
	}
	bWantUp = true;
	RedrawT = 0.f;
	if (AKineticCharacter* C = GetCharacter())
	{
		if (UKineticCarbineComponent* Gun = C->GetCarbine())
		{
			Gun->SetTrigger(false);
			Gun->SetAiming(false);
		}
	}
}

void UKineticTabletComponent::Lower()
{
	bWantUp = false;
}

void UKineticTabletComponent::NextTab(int32 Dir)
{
	const int32 N = (int32)EKineticTabletTab::Count;
	SetTab((EKineticTabletTab)(((int32)Tab + Dir + N) % N));
}

void UKineticTabletComponent::SetTab(EKineticTabletTab InTab)
{
	if (InTab != Tab)
	{
		Tab = InTab;
		TabFlash = 1.f;
		RedrawT = 0.f;
	}
}

int32 UKineticTabletComponent::RowCount() const
{
	switch (Tab)
	{
	case EKineticTabletTab::Loadout: return 3;
	case EKineticTabletTab::Settings: return 6;
	case EKineticTabletTab::Menu: return 3;
	case EKineticTabletTab::Logs: return FMath::Max(1, Logs.Num());
	default: return 1;
	}
}

void UKineticTabletComponent::NavRow(int32 Dir)
{
	int32& R = Row[(int32)Tab];
	R = FMath::Clamp(R + Dir, 0, RowCount() - 1);
	RedrawT = 0.f;
}

void UKineticTabletComponent::NavValue(int32 Dir)
{
	AKineticCharacter* C = GetCharacter();
	const int32 R = Row[(int32)Tab];
	if (Tab == EKineticTabletTab::Loadout)
	{
		// Cycle through the unlocked options of the slot; locked ones are skipped.
		const FAttachment* Opts = SlotOptions[R];
		const int32 Kills = PlayerKills();
		int32 Next = Pick[R];
		for (int32 i = 0; i < 3; ++i)
		{
			Next = (Next + Dir + 3) % 3;
			if (Opts[Next].Kills <= Kills)
			{
				break;
			}
		}
		if (Next != Pick[R] && Opts[Next].Kills <= Kills)
		{
			Pick[R] = Next;
			AddLog(this, FString::Printf(TEXT("%s set to %s (next round)"), SlotNames[R], Opts[Next].Name));
		}
	}
	else if (Tab == EKineticTabletTab::Settings && C)
	{
		UKineticCarbineComponent* Gun = C->GetCarbine();
		switch (R)
		{
		case 0: C->LookSensitivity = FMath::Clamp(C->LookSensitivity + Dir * 0.01f, 0.02f, 0.6f); break;
		case 1: C->BaseFOV = FMath::Clamp(C->BaseFOV + Dir * 5.f, 70.f, 120.f); break;
		case 2: C->bInvertMouseY = !C->bInvertMouseY; break;
		case 3:
			if (APlayerController* PC = Cast<APlayerController>(C->GetController()))
			{
				if (AKineticHUD* Hud = Cast<AKineticHUD>(PC->GetHUD()))
				{
					Hud->bShowDebugText = !Hud->bShowDebugText;
				}
			}
			break;
		case 4: if (Gun) { Gun->SwayPerLookRate = FMath::Clamp(Gun->SwayPerLookRate + Dir * 0.005f, 0.f, 0.08f); } break;
		case 5: if (Gun) { Gun->RandomVariation = FMath::Clamp(Gun->RandomVariation + Dir * 0.05f, 0.f, 0.5f); } break;
		default: break;
		}
	}
	RedrawT = 0.f;
}

void UKineticTabletComponent::Accept()
{
	const int32 R = Row[(int32)Tab];
	if (Tab == EKineticTabletTab::Menu)
	{
		if (R == 0)
		{
			Lower();
		}
		else if (R == 1)
		{
			UGameplayStatics::OpenLevel(this, FName(*UGameplayStatics::GetCurrentLevelName(this)));
		}
		else
		{
			APlayerController* PC = GetCharacter() ? Cast<APlayerController>(GetCharacter()->GetController()) : nullptr;
			UKismetSystemLibrary::QuitGame(this, PC, EQuitPreference::Quit, false);
		}
	}
	else if (Tab == EKineticTabletTab::Settings || Tab == EKineticTabletTab::Loadout)
	{
		NavValue(1);
	}
}

void UKineticTabletComponent::Back()
{
	Lower();
}

void UKineticTabletComponent::AddLog(const UObject* WorldContext, const FString& Line)
{
	const UWorld* World = WorldContext ? WorldContext->GetWorld() : nullptr;
	APawn* P = World ? UGameplayStatics::GetPlayerPawn(World, 0) : nullptr;
	UKineticTabletComponent* T = P ? P->FindComponentByClass<UKineticTabletComponent>() : nullptr;
	if (!T)
	{
		if (const UKineticTabletComponent* Self = Cast<UKineticTabletComponent>(WorldContext))
		{
			T = const_cast<UKineticTabletComponent*>(Self);
		}
	}
	if (T)
	{
		T->Logs.Insert({World ? (float)World->GetTimeSeconds() : 0.f, Line}, 0);
		if (T->Logs.Num() > 60)
		{
			T->Logs.SetNum(60);
		}
		T->RedrawT = 0.f;
	}
}

int32 UKineticTabletComponent::PlayerKills() const
{
	int32 N = 0;
	if (const UWorld* W = GetWorld())
	{
		for (TActorIterator<AKineticSoldier> It(W); It; ++It)
		{
			N += It->DownsByPlayer;
		}
	}
	return N;
}

// Drawing -----------------------------------------------------------------------------------------

void UKineticTabletComponent::Box(float X, float Y, float W, float H, const FLinearColor& C)
{
	FCanvasTileItem Item(FVector2D(X, Y), GWhiteTexture, FVector2D(W, H), C);
	Item.BlendMode = SE_BLEND_Translucent;
	Cv->DrawItem(Item);
}

void UKineticTabletComponent::Frame(float X, float Y, float W, float H, const FLinearColor& C, float T)
{
	Box(X, Y, W, T, C);
	Box(X, Y + H - T, W, T, C);
	Box(X, Y, T, H, C);
	Box(X + W - T, Y, T, H, C);
}

void UKineticTabletComponent::Line(float X0, float Y0, float X1, float Y1, const FLinearColor& C, float T)
{
	FCanvasLineItem Item(FVector2D(X0, Y0), FVector2D(X1, Y1));
	Item.SetColor(C);
	Item.LineThickness = T;
	Cv->DrawItem(Item);
}

float UKineticTabletComponent::TextWidth(const FString& S, float Scale) const
{
	float XL = 0.f, YL = 0.f;
	if (Cv && Font)
	{
		Cv->TextSize(Font, S, XL, YL, Scale, Scale);
	}
	return XL;
}

void UKineticTabletComponent::Text(float X, float Y, const FString& S, const FLinearColor& C, float Scale, bool bRight)
{
	if (!Font)
	{
		return;
	}
	if (bRight)
	{
		X -= TextWidth(S, Scale);
	}
	FCanvasTextItem Item(FVector2D(X, Y), FText::FromString(S), Font, C);
	Item.Scale = FVector2D(Scale, Scale);
	Item.BlendMode = SE_BLEND_Translucent;
	Cv->DrawItem(Item);
}

void UKineticTabletComponent::DrawScreen(UCanvas* Canvas, int32 Width, int32 Height)
{
	Cv = Canvas;
	if (!Cv)
	{
		return;
	}
	Box(0.f, 0.f, ScreenW, ScreenH, Bg);
	DrawChrome();

	const float X = 32.f;
	const float Y = TopBarH + TabBarH + 20.f;
	const float W = ScreenW - 64.f;
	const float H = ScreenH - Y - HintBarH - 16.f;
	switch (Tab)
	{
	case EKineticTabletTab::Map: DrawMap(X, Y, W, H); break;
	case EKineticTabletTab::Objectives: DrawObjectives(X, Y, W, H); break;
	case EKineticTabletTab::Scoreboard: DrawScoreboard(X, Y, W, H); break;
	case EKineticTabletTab::Loadout: DrawLoadout(X, Y, W, H); break;
	case EKineticTabletTab::Settings: DrawSettings(X, Y, W, H); break;
	case EKineticTabletTab::Messages: DrawMessages(X, Y, W, H); break;
	case EKineticTabletTab::Logs: DrawLogs(X, Y, W, H); break;
	case EKineticTabletTab::Menu: DrawMenu(X, Y, W, H); break;
	default: break;
	}

	// Scanlines, as on the Godot screen shader.
	for (float SY = 0.f; SY < ScreenH; SY += 4.f)
	{
		Box(0.f, SY, ScreenW, 1.f, FLinearColor(0.f, 0.f, 0.f, 0.08f));
	}
	Cv = nullptr;
}

void UKineticTabletComponent::DrawChrome()
{
	// Top bar: unit name, breadcrumb, clock, signal and battery.
	Box(0.f, 0.f, ScreenW, TopBarH, Panel);
	Text(28.f, 14.f, TEXT("KINETIC // FIELD UNIT K-7"), TextC, 1.35f);
	Text(430.f, 18.f, FString::Printf(TEXT("MATCH  >  %s"), TabNames[(int32)Tab]), Muted, 1.1f);
	const UWorld* W = GetWorld();
	const int32 Secs = W ? (int32)W->GetTimeSeconds() : 0;
	Text(ScreenW - 150.f, 16.f, FString::Printf(TEXT("%02d:%02d"), Secs / 60, Secs % 60), TextC, 1.25f, true);
	for (int32 i = 0; i < 4; ++i)
	{
		Box(ScreenW - 128.f + i * 9.f, 40.f - i * 6.f, 6.f, 8.f + i * 6.f, i < 3 ? TextC : Muted);
	}
	Frame(ScreenW - 80.f, 22.f, 46.f, 22.f, TextC, 2.f);
	Box(ScreenW - 34.f, 28.f, 4.f, 10.f, TextC);
	Box(ScreenW - 76.f, 26.f, 30.f, 14.f, Cyan);
	// Red and blue accent line.
	Box(0.f, TopBarH - 3.f, ScreenW * 0.5f, 3.f, Red);
	Box(ScreenW * 0.5f, TopBarH - 3.f, ScreenW * 0.5f, 3.f, Blue);

	// Tab row, MENU at the far right.
	const float TY = TopBarH + 4.f;
	float TX = 20.f;
	for (int32 i = 0; i < (int32)EKineticTabletTab::Count; ++i)
	{
		const bool bMenu = i == (int32)EKineticTabletTab::Menu;
		const FString Name = TabNames[i];
		const float TW = TextWidth(Name, 1.05f) + 30.f;
		const float BX = bMenu ? ScreenW - 20.f - TW : TX;
		const bool bSel = i == (int32)Tab;
		Box(BX, TY, TW, TabBarH - 10.f, bSel ? FLinearColor(0.04f, 0.06f, 0.08f, 1.f) : FLinearColor(0.f, 0.f, 0.f, 0.f));
		if (bSel)
		{
			Box(BX, TY + TabBarH - 13.f, TW, 3.f, Cyan);
		}
		Text(BX + 15.f, TY + 9.f, Name, bSel ? TextC : Muted, 1.05f);
		if (!bMenu)
		{
			TX += TW + 6.f;
		}
	}
	Text(TX + 6.f, TY + 9.f, TEXT("Q  /  E"), FLinearColor(Muted.R, Muted.G, Muted.B, 0.6f), 0.9f);

	// Hint bar.
	Box(0.f, ScreenH - HintBarH, ScreenW, HintBarH, Panel);
	Text(28.f, ScreenH - HintBarH + 10.f,
		TEXT("Q / E  tabs      Up / Down or wheel  select      Left / Right  change      Enter or click  confirm      Tab  close"),
		Muted, 0.95f);
}

void UKineticTabletComponent::CacheMap()
{
	bMapCached = true;
	MapBoxes.Reset();
	for (TActorIterator<AActor> It(GetWorld()); It; ++It)
	{
		if (Cast<APawn>(*It))
		{
			continue;
		}
		TArray<UStaticMeshComponent*> Comps;
		It->GetComponents(Comps);
		for (UStaticMeshComponent* C : Comps)
		{
			if (!C->IsVisible() || C->GetCollisionEnabled() == ECollisionEnabled::NoCollision)
			{
				continue;
			}
			const FBox B = C->Bounds.GetBox();
			const FVector E = B.GetExtent();
			if (E.X > 8000.f || E.Y > 8000.f || E.Z < 5.f || B.Max.Z < 20.f)
			{
				continue;  // the ground slab and anything flat on it
			}
			MapBoxes.Add({FBox2D(FVector2D(B.Min.X, B.Min.Y), FVector2D(B.Max.X, B.Max.Y)), (float)B.Max.Z});
		}
	}
}

void UKineticTabletComponent::DrawMap(float X, float Y, float W, float H)
{
	if (!bMapCached)
	{
		CacheMap();
	}
	const AKineticCharacter* C = GetCharacter();
	const FVector Me = C ? C->GetActorLocation() : FVector::ZeroVector;
	const float Yaw = C && C->GetController() ? C->GetController()->GetControlRotation().Yaw : 0.f;

	// Square map on the left, legend on the right. North (+X) is up, 70 m across.
	const float MS = H;
	Box(X, Y, MS, MS, Panel);
	Frame(X, Y, MS, MS, Muted, 2.f);
	const float Range = 7000.f;
	const float K = MS / Range;
	const FVector2D Centre(X + MS * 0.5f, Y + MS * 0.5f);
	auto ToMap = [&](const FVector2D& P) { return Centre + FVector2D((P.Y - Me.Y) * K, -(P.X - Me.X) * K); };
	auto Inside = [&](const FVector2D& P) { return P.X > X + 2.f && P.X < X + MS - 2.f && P.Y > Y + 2.f && P.Y < Y + MS - 2.f; };

	// Grid every 10 m.
	for (float G = -30000.f; G <= 30000.f; G += 1000.f)
	{
		const FVector2D A = ToMap(FVector2D(G, Me.Y));
		if (A.Y > Y && A.Y < Y + MS)
		{
			Box(X, A.Y, MS, 1.f, FLinearColor(1.f, 1.f, 1.f, 0.05f));
		}
		const FVector2D B = ToMap(FVector2D(Me.X, G));
		if (B.X > X && B.X < X + MS)
		{
			Box(B.X, Y, 1.f, MS, FLinearColor(1.f, 1.f, 1.f, 0.05f));
		}
	}
	for (const FMapBox& MB : MapBoxes)
	{
		const FVector2D A = ToMap(MB.Box.Min);
		const FVector2D B = ToMap(MB.Box.Max);
		const float L = FMath::Max(FMath::Min(A.X, B.X), X);
		const float R = FMath::Min(FMath::Max(A.X, B.X), X + MS);
		const float T = FMath::Max(FMath::Min(A.Y, B.Y), Y);
		const float Bt = FMath::Min(FMath::Max(A.Y, B.Y), Y + MS);
		if (R > L && Bt > T)
		{
			const float Tall = FMath::Clamp(MB.Top / 800.f, 0.f, 1.f);
			Box(L, T, R - L, Bt - T, FLinearColor(0.35f + Tall * 0.3f, 0.4f + Tall * 0.3f, 0.46f + Tall * 0.3f, 0.55f));
		}
	}
	int32 Kes = 0, Bas = 0;
	for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
	{
		const FVector2D P = ToMap(FVector2D(It->GetActorLocation()));
		const bool bK = It->Team == EKineticTeam::Kestrel;
		(bK ? Kes : Bas) += It->IsDead() ? 0 : 1;
		if (!Inside(P))
		{
			continue;
		}
		const FLinearColor Col = It->IsDead() ? Muted : (bK ? Red : Blue);
		Box(P.X - 6.f, P.Y - 6.f, 12.f, 12.f, Col);
		Text(P.X + 10.f, P.Y - 12.f, It->Callsign.ToUpper(), Col, 0.8f);
	}
	// Player arrow.
	const float Rad = FMath::DegreesToRadians(Yaw);
	const FVector2D Fw(FMath::Sin(Rad), -FMath::Cos(Rad));
	const FVector2D Rt(-Fw.Y, Fw.X);
	const FVector2D Tip = Centre + Fw * 18.f;
	const FVector2D L = Centre - Fw * 10.f - Rt * 11.f;
	const FVector2D R = Centre - Fw * 10.f + Rt * 11.f;
	Line(Tip.X, Tip.Y, L.X, L.Y, Cyan, 3.f);
	Line(Tip.X, Tip.Y, R.X, R.Y, Cyan, 3.f);
	Line(L.X, L.Y, R.X, R.Y, Cyan, 3.f);
	Text(X + 12.f, Y + 10.f, TEXT("N"), Muted, 1.f);
	Text(X + MS - 12.f, Y + MS - 32.f, TEXT("10 m grid"), Muted, 0.85f, true);

	// Legend.
	const float LX = X + MS + 36.f;
	Text(LX, Y, TEXT("TEST COURSE"), TextC, 1.6f);
	Text(LX, Y + 44.f, FString::Printf(TEXT("Grid %d . %d"), (int32)(Me.X / 100.f), (int32)(Me.Y / 100.f)), Muted, 1.1f);
	Box(LX, Y + 100.f, 14.f, 14.f, Red);
	Text(LX + 26.f, Y + 94.f, FString::Printf(TEXT("KESTREL TACTICAL   %d active"), Kes), TextC, 1.1f);
	Box(LX, Y + 140.f, 14.f, 14.f, Blue);
	Text(LX + 26.f, Y + 134.f, FString::Printf(TEXT("BASTION SECURITY   %d active"), Bas), TextC, 1.1f);
	Line(LX, Y + 182.f, LX + 14.f, Y + 190.f, Cyan, 3.f);
	Text(LX + 26.f, Y + 174.f, TEXT("YOU"), TextC, 1.1f);
	Text(LX, Y + 240.f, TEXT("Rooftop sector and helipad"), Muted, 1.05f);
	Text(LX, Y + 270.f, TEXT("appear with the megacity map."), Muted, 1.05f);
}

void UKineticTabletComponent::DrawRows(float X, float Y, float W, const TArray<FString>& Labels, const TArray<FString>& Values)
{
	const int32 Sel = Row[(int32)Tab];
	for (int32 i = 0; i < Labels.Num(); ++i)
	{
		const float RY = Y + i * 62.f;
		const bool bSel = i == Sel;
		Box(X, RY, W, 52.f, bSel ? FLinearColor(0.04f, 0.06f, 0.08f, 1.f) : Panel);
		Frame(X, RY, W, 52.f, bSel ? Cyan : FLinearColor(Muted.R, Muted.G, Muted.B, 0.4f), 2.f);
		Text(X + 20.f, RY + 12.f, Labels[i], bSel ? TextC : Muted, 1.2f);
		if (Values.IsValidIndex(i))
		{
			Text(X + W - 20.f, RY + 12.f, bSel ? FString::Printf(TEXT("<  %s  >"), *Values[i]) : Values[i], bSel ? Cyan : TextC, 1.2f, true);
		}
	}
}

void UKineticTabletComponent::DrawObjectives(float X, float Y, float W, float H)
{
	// On the rooftops: the live extraction round.
	for (TActorIterator<AKineticExtractionRound> It(GetWorld()); It; ++It)
	{
		const AKineticExtractionRound* R = *It;
		const int32 St = (int32)R->GetStage();
		Text(X, Y, TEXT("EXTRACTION ROUND"), TextC, 1.6f);
		const int32 Secs = FMath::FloorToInt(R->GetRoundTime());
		Text(X, Y + 44.f, FString::Printf(TEXT("Bastion Security  /  round time %d:%02d  /  extractions %d"), Secs / 60, Secs % 60, R->GetExtractions()), Muted, 1.1f);
		struct FStep { const TCHAR* Name; const TCHAR* Where; };
		const FStep Steps[] = {
			{TEXT("Download the data drive"), TEXT("server hut, data roof")},
			{TEXT("Carry it to the helipad"), TEXT("across the roofs")},
			{TEXT("Hold the pad for the VTOL"), TEXT("helipad tower")},
			{TEXT("Board the VTOL"), TEXT("on the pad")},
		};
		// Stage index to step: Retrieve 0, Carry 1, Hold and Landing 2, Landed 3, Extracted all done.
		const int32 Active = St <= 1 ? St : (St <= 3 ? 2 : (St == 4 ? 3 : 4));
		float RY = Y + 100.f;
		for (int32 i = 0; i < 4; ++i)
		{
			const bool bDone = i < Active;
			const bool bNow = i == Active;
			Frame(X, RY + 6.f, 22.f, 22.f, bDone ? Cyan : (bNow ? Amber : Muted), 2.f);
			if (bDone)
			{
				Box(X + 5.f, RY + 11.f, 12.f, 12.f, Cyan);
			}
			Text(X + 40.f, RY, Steps[i].Name, bNow ? TextC : (bDone ? Muted : TextC), 1.25f);
			Text(X + 40.f, RY + 30.f, Steps[i].Where, Muted, 0.95f);
			RY += 74.f;
		}
		const float EX = X + W * 0.6f;
		Box(EX, Y, W * 0.4f, H, Panel);
		Frame(EX, Y, W * 0.4f, H, FLinearColor(Amber.R, Amber.G, Amber.B, 0.6f), 2.f);
		Text(EX + 20.f, Y + 16.f, TEXT("NOW"), Amber, 1.3f);
		Text(EX + 20.f, Y + 60.f, R->GetStageLine(), R->GetContestNames().IsEmpty() ? TextC : Red, 1.05f);
		Text(EX + 20.f, Y + 130.f, TEXT("Kestrel on the pad stop the landing."), Muted, 0.95f);
		Text(EX + 20.f, Y + 160.f, TEXT("Falling off the roofs loses the drive."), Muted, 0.95f);
		Text(EX + 20.f, Y + 190.f, TEXT("Smart grenades home on your last hit."), Muted, 0.95f);
		return;
	}

	int32 KesDown = 0, KesTotal = 0;
	for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
	{
		if (It->Team == EKineticTeam::Kestrel)
		{
			++KesTotal;
			KesDown += It->DownsByPlayer > 0 ? 1 : 0;
		}
	}
	Text(X, Y, TEXT("TEST COURSE"), TextC, 1.6f);
	Text(X, Y + 44.f, TEXT("No extraction round is running. Course drills:"), Muted, 1.1f);
	struct FObj { FString Name; FString State; bool bDone; };
	TArray<FObj> Drills = {
		{TEXT("Run the long wall"), TEXT("WALL RUN"), false},
		{FString::Printf(TEXT("Down each Kestrel contractor once")), FString::Printf(TEXT("%d / %d"), KesDown, KesTotal), KesTotal > 0 && KesDown >= KesTotal},
		{TEXT("Empty a magazine and reload"), TEXT("K7"), false},
	};
	float RY = Y + 90.f;
	for (const FObj& O : Drills)
	{
		Frame(X, RY + 6.f, 22.f, 22.f, O.bDone ? Cyan : Muted, 2.f);
		if (O.bDone)
		{
			Box(X + 5.f, RY + 11.f, 12.f, 12.f, Cyan);
		}
		Text(X + 40.f, RY, O.Name, TextC, 1.2f);
		Text(X + W * 0.55f, RY, O.State, O.bDone ? Cyan : Amber, 1.2f, true);
		RY += 48.f;
	}
	// The extraction round plan (design decisions 7 and 8), shown as the next mode.
	const float EX = X + W * 0.6f;
	Box(EX, Y, W * 0.4f, H, Panel);
	Frame(EX, Y, W * 0.4f, H, FLinearColor(Amber.R, Amber.G, Amber.B, 0.6f), 2.f);
	Text(EX + 20.f, Y + 16.f, TEXT("EXTRACTION ROUND"), Amber, 1.3f);
	Text(EX + 20.f, Y + 52.f, TEXT("coming with the rooftop map"), Muted, 1.f);
	const TCHAR* Steps[] = {TEXT("1  Grab the data drive"), TEXT("2  Carry it across the rooftops"), TEXT("3  Hold the helipad"), TEXT("4  Board the VTOL")};
	for (int32 i = 0; i < 4; ++i)
	{
		Text(EX + 20.f, Y + 110.f + i * 46.f, Steps[i], TextC, 1.15f);
	}
}

void UKineticTabletComponent::DrawScoreboard(float X, float Y, float W, float H)
{
	struct FRowS { FString Name; FString State; int32 Downs; bool bDead; bool bYou; };
	TArray<FRowS> Teams[2];
	for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
	{
		Teams[It->Team == EKineticTeam::Kestrel ? 0 : 1].Add({It->Callsign.ToUpper(), It->IsDead() ? TEXT("DOWN") : TEXT("ACTIVE"), It->Downs, It->IsDead(), false});
	}
	Teams[1].Insert({TEXT("YOU"), TEXT("ACTIVE"), PlayerKills(), false, true}, 0);
	const TCHAR* Names[] = {TEXT("KESTREL TACTICAL"), TEXT("BASTION SECURITY")};
	const FLinearColor Cols[] = {Red, Blue};
	const float CW = (W - 30.f) * 0.5f;
	for (int32 t = 0; t < 2; ++t)
	{
		const float CX = X + t * (CW + 30.f);
		Box(CX, Y, CW, 56.f, FLinearColor(Cols[t].R * 0.35f, Cols[t].G * 0.35f, Cols[t].B * 0.35f, 0.9f));
		Box(CX, Y + 53.f, CW, 3.f, Cols[t]);
		Text(CX + 18.f, Y + 12.f, Names[t], TextC, 1.3f);
		Text(CX + CW - 18.f, Y + 16.f, t == 1 ? TEXT("KILLS") : TEXT("DOWNS"), Muted, 1.f, true);
		for (int32 i = 0; i < Teams[t].Num(); ++i)
		{
			const FRowS& R = Teams[t][i];
			const float RY = Y + 70.f + i * 52.f;
			Box(CX, RY, CW, 44.f, R.bYou ? FLinearColor(0.04f, 0.06f, 0.08f, 1.f) : Panel);
			Text(CX + 18.f, RY + 8.f, R.Name, R.bDead ? Muted : TextC, 1.15f);
			Text(CX + CW * 0.55f, RY + 10.f, R.State, R.bDead ? Red : Muted, 1.f);
			Text(CX + CW - 18.f, RY + 8.f, FString::FromInt(R.Downs), TextC, 1.15f, true);
		}
	}
}

void UKineticTabletComponent::DrawLoadout(float X, float Y, float W, float H)
{
	const int32 Kills = PlayerKills();
	Text(X, Y, TEXT("K7 CARBINE"), TextC, 1.6f);
	Text(X, Y + 44.f, TEXT("Swap attachments between rounds. Changes apply next round. Kills unlock parts."), Muted, 1.05f);
	TArray<FString> Labels, Values;
	for (int32 s = 0; s < 3; ++s)
	{
		Labels.Add(SlotNames[s]);
		Values.Add(SlotOptions[s][Pick[s]].Name);
	}
	const float LW = W * 0.55f;
	DrawRows(X, Y + 90.f, LW, Labels, Values);

	// Options of the selected slot, with lock state.
	const int32 Sel = Row[(int32)Tab];
	float OY = Y + 290.f;
	for (int32 o = 0; o < 3; ++o)
	{
		const FAttachment& A = SlotOptions[Sel][o];
		const bool bLocked = A.Kills > Kills;
		const bool bPicked = Pick[Sel] == o;
		Text(X + 20.f, OY, A.Name, bLocked ? Muted : (bPicked ? Cyan : TextC), 1.1f);
		Text(X + LW - 20.f, OY, bLocked ? FString::Printf(TEXT("LOCKED  %d / %d kills"), Kills, A.Kills) : (bPicked ? TEXT("EQUIPPED") : TEXT("READY")),
			bLocked ? Amber : Muted, 1.f, true);
		OY += 40.f;
	}

	// Stat bars for the whole build.
	float Recoil = 0.f, Handling = 0.f, Range = 0.f;
	for (int32 s = 0; s < 3; ++s)
	{
		Recoil += SlotOptions[s][Pick[s]].Recoil;
		Handling += SlotOptions[s][Pick[s]].Handling;
		Range += SlotOptions[s][Pick[s]].Range;
	}
	const float SX = X + LW + 40.f;
	const float SW = W - LW - 40.f;
	Box(SX, Y + 90.f, SW, 300.f, Panel);
	Text(SX + 20.f, Y + 104.f, TEXT("BUILD"), TextC, 1.2f);
	const TCHAR* StatNames[] = {TEXT("RECOIL CONTROL"), TEXT("HANDLING"), TEXT("RANGE")};
	const float Vals[] = {0.55f - Recoil, 0.6f + Handling, 0.5f + Range};
	for (int32 i = 0; i < 3; ++i)
	{
		const float BY = Y + 160.f + i * 70.f;
		Text(SX + 20.f, BY, StatNames[i], Muted, 1.f);
		Box(SX + 20.f, BY + 32.f, SW - 40.f, 10.f, FLinearColor(1.f, 1.f, 1.f, 0.08f));
		Box(SX + 20.f, BY + 32.f, (SW - 40.f) * FMath::Clamp(Vals[i], 0.f, 1.f), 10.f, Cyan);
	}
}

void UKineticTabletComponent::DrawSettings(float X, float Y, float W, float H)
{
	const AKineticCharacter* C = GetCharacter();
	const UKineticCarbineComponent* Gun = C ? C->GetCarbine() : nullptr;
	bool bSpeed = true;
	if (C)
	{
		if (const APlayerController* PC = Cast<APlayerController>(C->GetController()))
		{
			if (const AKineticHUD* Hud = Cast<AKineticHUD>(PC->GetHUD()))
			{
				bSpeed = Hud->bShowDebugText;
			}
		}
	}
	Text(X, Y, TEXT("SETTINGS"), TextC, 1.6f);
	const TArray<FString> Labels = {TEXT("LOOK SENSITIVITY"), TEXT("FIELD OF VIEW"), TEXT("INVERT LOOK"), TEXT("SPEED READOUT"), TEXT("WEAPON SWAY"), TEXT("MOTION VARIATION")};
	const TArray<FString> Values = {
		C ? FString::Printf(TEXT("%.2f"), C->LookSensitivity) : TEXT("-"),
		C ? FString::Printf(TEXT("%.0f"), C->BaseFOV) : TEXT("-"),
		C && C->bInvertMouseY ? TEXT("ON") : TEXT("OFF"),
		bSpeed ? TEXT("ON") : TEXT("OFF"),
		Gun ? FString::Printf(TEXT("%.0f %%"), Gun->SwayPerLookRate / 0.03f * 100.f) : TEXT("-"),
		Gun ? FString::Printf(TEXT("%.0f %%"), Gun->RandomVariation * 100.f) : TEXT("-"),
	};
	DrawRows(X, Y + 60.f, W, Labels, Values);
}

void UKineticTabletComponent::DrawMessages(float X, float Y, float W, float H)
{
	Text(X, Y, TEXT("RADIO"), TextC, 1.6f);
	float RY = Y + 60.f;
	for (const FRadio& M : Radio)
	{
		const bool bOps = FCString::Strcmp(M.Who, TEXT("OPS")) == 0;
		const FLinearColor Col = bOps ? Amber : (M.bKestrel ? Red : Blue);
		Box(X, RY, 6.f, 40.f, Col);
		Text(X + 22.f, RY + 2.f, M.Who, Col, 1.1f);
		Text(X + 170.f, RY + 4.f, M.Line, TextC, 1.05f);
		RY += 56.f;
		if (RY > Y + H - 40.f)
		{
			break;
		}
	}
}

void UKineticTabletComponent::DrawLogs(float X, float Y, float W, float H)
{
	Text(X, Y, TEXT("EVENT LOG"), TextC, 1.6f);
	const int32 First = FMath::Clamp(Row[(int32)Tab], 0, FMath::Max(0, Logs.Num() - 1));
	float RY = Y + 60.f;
	for (int32 i = First; i < Logs.Num() && RY < Y + H - 30.f; ++i)
	{
		const int32 S = (int32)Logs[i].Time;
		Text(X, RY, FString::Printf(TEXT("%02d:%02d"), S / 60, S % 60), Muted, 1.05f);
		Text(X + 110.f, RY, Logs[i].Text, i == 0 ? TextC : FLinearColor(TextC.R, TextC.G, TextC.B, 0.8f), 1.05f);
		RY += 40.f;
	}
}

void UKineticTabletComponent::DrawMenu(float X, float Y, float W, float H)
{
	Text(X, Y, TEXT("MENU"), TextC, 1.6f);
	DrawRows(X, Y + 60.f, W * 0.5f, {TEXT("RESUME"), TEXT("RESTART COURSE"), TEXT("QUIT TO DESKTOP")}, {});
	Text(X + W * 0.55f, Y + 70.f, TEXT("The match keeps running"), Muted, 1.05f);
	Text(X + W * 0.55f, Y + 100.f, TEXT("while the tablet is up."), Muted, 1.05f);
}
