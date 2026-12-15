#include "KineticExtractionRound.h"

#include "KineticHUD.h"
#include "KineticRooftopMap.h"
#include "KineticSoldier.h"
#include "KineticTablet.h"
#include "KineticVtol.h"

#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	const FLinearColor Amber(1.f, 0.72f, 0.25f, 1.f);
	const FLinearColor Cyan(0.62f, 0.93f, 1.f, 1.f);
	const FLinearColor Threat(1.f, 0.3f, 0.22f, 1.f);
	const FLinearColor Good(0.45f, 1.f, 0.6f, 1.f);

	float Smooth(float A, float B, float X) { return FMath::SmoothStep(A, B, X); }

	FString Clock(float Seconds)
	{
		const int32 S = FMath::FloorToInt(Seconds);
		return FString::Printf(TEXT("%d:%02d"), S / 60, S % 60);
	}

	/** The Kestrel team roof (R5), where downed Kestrel contractors come back during a round. */
	bool OnKestrelRoof(const FVector& L) { return L.X > -4800.f && L.X < -2400.f && L.Y > -2000.f && L.Y < 800.f; }
}

AKineticExtractionRound::AKineticExtractionRound()
{
	PrimaryActorTick.bCanEverTick = true;
	SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));

	static ConstructorHelpers::FObjectFinder<UStaticMesh> Cube(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> Sphere(TEXT("/Engine/BasicShapes/Sphere.Sphere"));

	// A field terminal in front of the server hut with the drive docked on it.
	Table = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Table"));
	Table->SetupAttachment(GetRootComponent());
	Table->SetStaticMesh(Cube.Object);
	Table->SetRelativeScale3D(FVector(1.4f, 0.7f, 1.f));
	Table->SetRelativeLocation(FVector(0.f, 0.f, 50.f));

	Drive = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Drive"));
	Drive->SetupAttachment(GetRootComponent());
	Drive->SetStaticMesh(Cube.Object);
	Drive->SetRelativeScale3D(FVector(0.22f, 0.12f, 0.06f));
	Drive->SetRelativeLocation(FVector(0.f, 0.f, 103.f));
	Drive->SetCollisionEnabled(ECollisionEnabled::NoCollision);

	DriveGlow = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("DriveGlow"));
	DriveGlow->SetupAttachment(GetRootComponent());
	DriveGlow->SetStaticMesh(Sphere.Object);
	DriveGlow->SetRelativeScale3D(FVector(0.22f));
	DriveGlow->SetRelativeLocation(FVector(0.f, 0.f, 108.f));
	DriveGlow->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	DriveGlow->SetCastShadow(false);
}

void AKineticExtractionRound::Init(AKineticRooftopMap* InMap)
{
	Map = InMap;
	if (!Map)
	{
		return;
	}
	DriveHome = Map->GetDataHut() + FVector(0.f, 450.f, 0.f);  // the hut's north door, on the roof
	SetActorLocation(DriveHome);
	PadCentre = Map->GetHelipad();
	HoverPoint = PadCentre + FVector(0.f, 0.f, 1800.f);
	// It comes in from the open city to the south east, low over the skyline.
	VtolStart = PadCentre + FVector(30000.f, -26000.f, 9000.f);
	ApproachYaw = (HoverPoint - VtolStart).Rotation().Yaw;
	DepartPoint = PadCentre + FVector(-38000.f, 30000.f, 14000.f);

	UMaterialInterface* Flat = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Generated/Materials/M_KinFlat.M_KinFlat"), nullptr, LOAD_NoWarn | LOAD_Quiet);
	UMaterialInterface* Fx = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Generated/Materials/M_KinFx.M_KinFx"), nullptr, LOAD_NoWarn | LOAD_Quiet);
	if (Flat)
	{
		UMaterialInstanceDynamic* T = UMaterialInstanceDynamic::Create(Flat, this);
		T->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.08f, 0.085f, 0.09f));
		T->SetScalarParameterValue(TEXT("Roughness"), 0.5f);
		T->SetScalarParameterValue(TEXT("Metallic"), 0.6f);
		Table->SetMaterial(0, T);
		UMaterialInstanceDynamic* D = UMaterialInstanceDynamic::Create(Flat, this);
		D->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.55f, 0.42f, 0.25f));
		D->SetScalarParameterValue(TEXT("Roughness"), 0.5f);
		Drive->SetMaterial(0, D);
	}
	if (Fx)
	{
		GlowMat = UMaterialInstanceDynamic::Create(Fx, this);
		GlowMat->SetVectorParameterValue(TEXT("Color"), Amber);
		GlowMat->SetScalarParameterValue(TEXT("Glow"), 2.2f);
		GlowMat->SetScalarParameterValue(TEXT("Opacity"), 0.5f);
		DriveGlow->SetMaterial(0, GlowMat);
	}

	FActorSpawnParameters P;
	P.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
	Vtol = GetWorld()->SpawnActor<AKineticVtol>(AKineticVtol::StaticClass(), FTransform(FRotator(0.f, ApproachYaw, 0.f), VtolStart), P);
	ResetRound();
}

AKineticHUD* AKineticExtractionRound::Hud() const
{
	APlayerController* PC = UGameplayStatics::GetPlayerController(this, 0);
	return PC ? Cast<AKineticHUD>(PC->GetHUD()) : nullptr;
}

void AKineticExtractionRound::ResetRound()
{
	RoundT = 0.f;
	Download = 0.f;
	BoardT = 0.f;
	FlightT = 0.f;
	Drive->SetVisibility(true);
	DriveGlow->SetVisibility(true);
	if (Vtol)
	{
		Vtol->SetActorHiddenInGame(true);
		Vtol->SetActorEnableCollision(false);
		Vtol->SetActorLocationAndRotation(VtolStart, FRotator(0.f, ApproachYaw, 0.f));
		Vtol->SetTilt(1.f);
		Vtol->SetGear(false);
	}
	SetStage(EKineticRoundStage::Retrieve);
}

void AKineticExtractionRound::SetStage(EKineticRoundStage NewStage)
{
	Stage = NewStage;
	StageT = 0.f;
	Descent = 0.f;
	AKineticHUD* H = Hud();
	switch (Stage)
	{
	case EKineticRoundStage::Retrieve:
		UKineticTabletComponent::AddLog(this, TEXT("Extraction round: data drive at the server hut, data roof"));
		break;
	case EKineticRoundStage::Carry:
		UKineticTabletComponent::AddLog(this, TEXT("Data secured. Get it to the helipad tower"));
		if (H) { H->Flash(TEXT("DATA SECURED"), Amber); }
		break;
	case EKineticRoundStage::Hold:
		UKineticTabletComponent::AddLog(this, FString::Printf(TEXT("VTOL called, %d s out. Hold the pad"), FMath::RoundToInt(VtolEta)));
		if (H) { H->Flash(TEXT("VTOL INBOUND"), Cyan); }
		if (Vtol)
		{
			Vtol->SetActorHiddenInGame(false);
			Vtol->SetActorEnableCollision(true);
		}
		FlightT = 0.f;
		break;
	case EKineticRoundStage::Landing:
		UKineticTabletComponent::AddLog(this, TEXT("Pad clear. VTOL coming down"));
		break;
	case EKineticRoundStage::Landed:
		UKineticTabletComponent::AddLog(this, TEXT("VTOL down. Board it"));
		if (H) { H->Flash(TEXT("BOARD THE VTOL"), Good); }
		break;
	case EKineticRoundStage::Extracted:
		++Extractions;
		UKineticTabletComponent::AddLog(this, FString::Printf(TEXT("EXTRACTED in %s. Round %d won for Bastion"), *Clock(RoundT), Extractions));
		if (H) { H->Flash(FString::Printf(TEXT("EXTRACTED  %s"), *Clock(RoundT)), Good, 5.f); }
		LiftPoint = Vtol ? Vtol->GetActorLocation() : PadCentre;
		UE_LOG(LogTemp, Log, TEXT("KINETIC: extraction complete in %.1f s"), RoundT);
		break;
	}
	UE_LOG(LogTemp, Log, TEXT("KINETIC ROUND: %s"), *GetStageLine());
}

FString AKineticExtractionRound::GetStageLine() const
{
	switch (Stage)
	{
	case EKineticRoundStage::Retrieve: return Download > 0.f ? FString::Printf(TEXT("DOWNLOADING  %d%%"), FMath::RoundToInt(Download / DownloadTime * 100.f)) : TEXT("SECURE THE DATA DRIVE");
	case EKineticRoundStage::Carry: return TEXT("GET THE DATA TO THE HELIPAD");
	case EKineticRoundStage::Hold:
		if (!ContestNames.IsEmpty()) { return FString::Printf(TEXT("LZ CONTESTED  %s"), *ContestNames); }
		return FlightT < VtolEta ? FString::Printf(TEXT("HOLD THE PAD  VTOL %ds"), FMath::CeilToInt(VtolEta - FlightT)) : TEXT("VTOL OVERHEAD  STAY ON THE PAD");
	case EKineticRoundStage::Landing: return ContestNames.IsEmpty() ? TEXT("VTOL LANDING") : FString::Printf(TEXT("LZ CONTESTED  %s"), *ContestNames);
	case EKineticRoundStage::Landed: return BoardT > 0.f ? TEXT("BOARDING") : TEXT("BOARD THE VTOL");
	case EKineticRoundStage::Extracted: return FString::Printf(TEXT("EXTRACTED  %s"), *Clock(RoundT));
	}
	return FString();
}

bool AKineticExtractionRound::PlayerOnPad(const APawn* P) const
{
	if (!P)
	{
		return false;
	}
	const FVector L = P->GetActorLocation();
	return FVector::Dist2D(L, PadCentre) < PadRadius && L.Z > PadCentre.Z - 50.f && L.Z < PadCentre.Z + 600.f;
}

void AKineticExtractionRound::Tick(float Dt)
{
	Super::Tick(Dt);
	if (!Map)
	{
		return;
	}
	StageT += Dt;
	if (Stage != EKineticRoundStage::Extracted)
	{
		RoundT += Dt;
	}
	APawn* Player = UGameplayStatics::GetPlayerPawn(this, 0);

	// Kestrel on the pad contest it; downed Kestrel come back on their own roof (instant respawn at the team spot).
	ContestNames.Reset();
	int32 KestrelIndex = 0;
	for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
	{
		AKineticSoldier* S = *It;
		if (S->Team != EKineticTeam::Kestrel)
		{
			continue;
		}
		++KestrelIndex;
		if (S->IsDead())
		{
			if (!OnKestrelRoof(S->GetHome()))
			{
				S->SetHome(FVector(-3300.f - 250.f * KestrelIndex, -1500.f + 300.f * KestrelIndex, 10.f), FRotator(0.f, 0.f, 0.f));
			}
			continue;
		}
		const FVector L = S->GetActorLocation();
		if (FVector::Dist2D(L, PadCentre) < PadRadius && FMath::Abs(L.Z - PadCentre.Z) < 400.f)
		{
			ContestNames += (ContestNames.IsEmpty() ? TEXT("") : TEXT(", ")) + S->Callsign.ToUpper();
		}
	}
	if (!ContestNames.IsEmpty() && ContestNames != LastContest && (Stage == EKineticRoundStage::Hold || Stage == EKineticRoundStage::Landing))
	{
		UKineticTabletComponent::AddLog(this, FString::Printf(TEXT("LZ contested by %s"), *ContestNames));
	}
	LastContest = ContestNames;

	// Falling off the roofs with the drive loses it.
	const bool bCarrying = Stage == EKineticRoundStage::Carry || Stage == EKineticRoundStage::Hold || Stage == EKineticRoundStage::Landing || Stage == EKineticRoundStage::Landed;
	if (bCarrying && Player && Player->GetActorLocation().Z < -1500.f)
	{
		UKineticTabletComponent::AddLog(this, TEXT("Drive lost in the fall. It is back at the server hut"));
		if (AKineticHUD* H = Hud()) { H->Flash(TEXT("DRIVE LOST"), Threat); }
		ResetRound();
		return;
	}

	switch (Stage)
	{
	case EKineticRoundStage::Retrieve:
	{
		const bool bNear = Player && FVector::Dist(Player->GetActorLocation(), DriveHome + FVector(0.f, 0.f, 100.f)) < DownloadRadius;
		Download = bNear ? Download + Dt : FMath::Max(Download - Dt * 0.5f, 0.f);
		if (Download >= DownloadTime)
		{
			Download = 0.f;
			Drive->SetVisibility(false);
			DriveGlow->SetVisibility(false);
			SetStage(EKineticRoundStage::Carry);
		}
		break;
	}
	case EKineticRoundStage::Carry:
		if (PlayerOnPad(Player))
		{
			SetStage(EKineticRoundStage::Hold);
		}
		break;
	case EKineticRoundStage::Hold:
		if (FlightT >= VtolEta && ContestNames.IsEmpty() && PlayerOnPad(Player))
		{
			SetStage(EKineticRoundStage::Landing);
		}
		break;
	case EKineticRoundStage::Landing:
		if (StageT >= LandTime)
		{
			SetStage(EKineticRoundStage::Landed);
		}
		break;
	case EKineticRoundStage::Landed:
		if (Player && Vtol && FVector::Dist2D(Player->GetActorLocation(), Vtol->GetActorLocation()) < BoardRadius)
		{
			BoardT += Dt;
			if (BoardT >= BoardTime)
			{
				SetStage(EKineticRoundStage::Extracted);
			}
		}
		else
		{
			BoardT = 0.f;
		}
		break;
	case EKineticRoundStage::Extracted:
		if (StageT >= ResetDelay)
		{
			ResetRound();
		}
		break;
	}

	// The drive pulses on its dock; faster while downloading.
	if (GlowMat)
	{
		const float Rate = Download > 0.f ? 10.f : 2.5f;
		GlowMat->SetScalarParameterValue(TEXT("Opacity"), 0.3f + 0.25f * FMath::Sin(GetWorld()->GetTimeSeconds() * Rate));
	}

	FlyVtol(Dt);
	UpdateHud(Dt);
}

void AKineticExtractionRound::FlyVtol(float Dt)
{
	if (!Vtol || Stage == EKineticRoundStage::Retrieve || Stage == EKineticRoundStage::Carry)
	{
		return;
	}
	const float Now = GetWorld()->GetTimeSeconds();
	FVector Pos = HoverPoint;
	FRotator Rot(0.f, ApproachYaw, 0.f);
	float Tilt = 0.f;
	switch (Stage)
	{
	case EKineticRoundStage::Hold:
	{
		FlightT += Dt;
		const float S = FMath::Clamp(FlightT / FMath::Max(VtolEta, 1.f), 0.f, 1.f);
		// Fast cruise that brakes into the hover: position eases out, pods convert from forward to up.
		const float E = 1.f - FMath::Pow(1.f - S, 2.4f);
		Pos = FMath::Lerp(VtolStart, HoverPoint, E);
		Pos.Z += FMath::Sin(Now * 1.3f) * 25.f * S;
		Tilt = 1.f - Smooth(0.45f, 0.85f, S);
		// Nose slightly down in cruise, flaring nose up while braking, level in the hover.
		Rot.Pitch = FMath::Lerp(-3.f, 0.f, Smooth(0.3f, 0.5f, S)) + 8.f * Smooth(0.55f, 0.75f, S) * (1.f - Smooth(0.85f, 1.f, S));
		Rot.Roll = FMath::Sin(Now * 0.7f) * 1.5f * S;
		Vtol->SetGear(S > 0.8f);
		break;
	}
	case EKineticRoundStage::Landing:
	{
		// Contested mid-descent: stop and wait.
		if (ContestNames.IsEmpty())
		{
			Descent = FMath::Min(Descent + Dt / FMath::Max(LandTime, 0.5f), 1.f);
		}
		else
		{
			StageT -= Dt;  // the landing clock waits too
		}
		Pos = FMath::Lerp(HoverPoint, PadCentre, FMath::SmoothStep(0.f, 1.f, Descent));
		Pos.Z += FMath::Sin(Now * 1.3f) * 25.f * (1.f - Descent);
		Vtol->SetGear(true);
		break;
	}
	case EKineticRoundStage::Landed:
		Pos = PadCentre;
		Vtol->SetGear(true);
		break;
	case EKineticRoundStage::Extracted:
	{
		// Straight up, then convert and fly off over the city.
		const float Up = Smooth(0.f, 3.f, StageT);
		const float Away = FMath::Max(StageT - 2.5f, 0.f);
		const FVector Dir = (DepartPoint - LiftPoint).GetSafeNormal2D();
		Pos = LiftPoint + FVector(0.f, 0.f, 2500.f * Up) + Dir * (Away * Away * 380.f) + FVector(0.f, 0.f, Away * Away * 60.f);
		Rot.Yaw = FMath::Lerp(ApproachYaw, Dir.Rotation().Yaw, Smooth(1.f, 3.f, StageT));
		Rot.Pitch = -4.f * Smooth(2.5f, 4.f, StageT);
		Tilt = Smooth(2.5f, 6.f, StageT);
		Vtol->SetGear(StageT < 2.f);
		break;
	}
	default:
		break;
	}
	Vtol->SetTilt(Tilt);
	Vtol->SetActorLocationAndRotation(Pos, Rot);
}

void AKineticExtractionRound::UpdateHud(float Dt)
{
	AKineticHUD* H = Hud();
	if (!H)
	{
		return;
	}
	const bool bContested = !ContestNames.IsEmpty() && (Stage == EKineticRoundStage::Hold || Stage == EKineticRoundStage::Landing);
	float Progress = -1.f;
	FLinearColor Col = Cyan;
	switch (Stage)
	{
	case EKineticRoundStage::Retrieve:
		Col = Amber;
		Progress = Download > 0.f ? Download / DownloadTime : -1.f;
		H->SetMarker(TEXT("obj"), DriveHome + FVector(0.f, 0.f, 160.f), TEXT("DATA"), Amber, true);
		H->ClearMarker(TEXT("vtol"));
		break;
	case EKineticRoundStage::Carry:
		H->SetMarker(TEXT("obj"), PadCentre + FVector(0.f, 0.f, 200.f), TEXT("HELIPAD"), Cyan, true);
		break;
	case EKineticRoundStage::Hold:
	case EKineticRoundStage::Landing:
		Col = bContested ? Threat : Cyan;
		Progress = Stage == EKineticRoundStage::Hold ? FMath::Clamp(FlightT / VtolEta, 0.f, 1.f) : -1.f;
		H->SetMarker(TEXT("obj"), PadCentre + FVector(0.f, 0.f, 200.f), TEXT("LZ"), Col, bContested);
		if (Vtol) { H->SetMarker(TEXT("vtol"), Vtol->GetActorLocation() + FVector(0.f, 0.f, 600.f), TEXT("VTOL"), Good); }
		break;
	case EKineticRoundStage::Landed:
		Col = Good;
		Progress = BoardT > 0.f ? BoardT / BoardTime : -1.f;
		H->ClearMarker(TEXT("obj"));
		if (Vtol) { H->SetMarker(TEXT("vtol"), Vtol->GetActorLocation() + FVector(0.f, 0.f, 350.f), TEXT("BOARD"), Good, true); }
		break;
	case EKineticRoundStage::Extracted:
		Col = Good;
		H->ClearMarker(TEXT("obj"));
		H->ClearMarker(TEXT("vtol"));
		break;
	}
	H->SetObjective(GetStageLine(), Col, Progress);
}
