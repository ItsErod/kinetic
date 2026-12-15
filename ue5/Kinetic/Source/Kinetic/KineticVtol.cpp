#include "KineticVtol.h"

#include "Components/PointLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	UStaticMesh* GCube = nullptr;
	UStaticMesh* GCyl = nullptr;

	enum ESlot : int32 { Body = 0, Dark, Glass, Team, Blur, RedL, GreenL, WhiteL, Blade };
}

UStaticMeshComponent* AKineticVtol::Part(USceneComponent* Parent, const TCHAR* Name, bool bCyl, const FVector& CenterM, const FVector& SizeM,
	const FRotator& Rot, int32 MatSlot)
{
	UStaticMeshComponent* C = CreateDefaultSubobject<UStaticMeshComponent>(Name);
	C->SetupAttachment(Parent);
	C->SetStaticMesh(bCyl ? GCyl : GCube);
	C->SetRelativeLocation(CenterM * 100.f);
	C->SetRelativeRotation(Rot);
	C->SetRelativeScale3D(SizeM);
	// Only the hull blocks; everything else is visual.
	const bool bSolid = MatSlot == Body || MatSlot == Dark || MatSlot == Glass;
	C->SetCollisionEnabled(bSolid ? ECollisionEnabled::QueryAndPhysics : ECollisionEnabled::NoCollision);
	C->SetCollisionProfileName(bSolid ? UCollisionProfile::BlockAll_ProfileName : UCollisionProfile::NoCollision_ProfileName);
	C->SetCastShadow(MatSlot < Blur || MatSlot == Blade);
	C->SetCanEverAffectNavigation(false);
	Parts.Add(C);
	PartSlots.Add(MatSlot);
	return C;
}

AKineticVtol::AKineticVtol()
{
	PrimaryActorTick.bCanEverTick = true;
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeF(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CylF(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	GCube = CubeF.Object;
	GCyl = CylF.Object;

	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);

	// Fuselage (metres; X forward, Y right, Z up, origin at the wheels).
	Part(Root, TEXT("Hull"), false, FVector(0.f, 0.f, 2.25f), FVector(11.f, 2.7f, 2.7f), FRotator::ZeroRotator, Body);
	Part(Root, TEXT("HullBelly"), false, FVector(0.f, 0.f, 1.05f), FVector(9.f, 2.3f, 0.4f), FRotator::ZeroRotator, Dark);
	Part(Root, TEXT("Nose"), false, FVector(6.4f, 0.f, 2.0f), FVector(2.4f, 2.3f, 2.1f), FRotator(-8.f, 0.f, 0.f), Body);
	Part(Root, TEXT("NoseTip"), false, FVector(7.8f, 0.f, 1.75f), FVector(1.1f, 1.6f, 1.3f), FRotator(-14.f, 0.f, 0.f), Body);
	Part(Root, TEXT("Canopy"), false, FVector(6.3f, 0.f, 3.05f), FVector(2.3f, 2.1f, 0.8f), FRotator(-16.f, 0.f, 0.f), Glass);
	Part(Root, TEXT("SideGlassL"), false, FVector(6.1f, -1.16f, 2.55f), FVector(1.6f, 0.05f, 0.7f), FRotator::ZeroRotator, Glass);
	Part(Root, TEXT("SideGlassR"), false, FVector(6.1f, 1.16f, 2.55f), FVector(1.6f, 0.05f, 0.7f), FRotator::ZeroRotator, Glass);
	Part(Root, TEXT("Tailboom"), false, FVector(-7.3f, 0.f, 2.85f), FVector(4.2f, 2.f, 1.5f), FRotator(9.f, 0.f, 0.f), Body);
	Part(Root, TEXT("Ramp"), false, FVector(-6.4f, 0.f, 1.6f), FVector(2.6f, 2.2f, 0.25f), FRotator(-22.f, 0.f, 0.f), Dark);
	Part(Root, TEXT("SponsonL"), false, FVector(0.5f, -1.55f, 1.35f), FVector(4.2f, 0.6f, 0.9f), FRotator::ZeroRotator, Body);
	Part(Root, TEXT("SponsonR"), false, FVector(0.5f, 1.55f, 1.35f), FVector(4.2f, 0.6f, 0.9f), FRotator::ZeroRotator, Body);
	Part(Root, TEXT("StripeL"), false, FVector(1.f, -1.36f, 2.75f), FVector(7.f, 0.02f, 0.28f), FRotator::ZeroRotator, Team);
	Part(Root, TEXT("StripeR"), false, FVector(1.f, 1.36f, 2.75f), FVector(7.f, 0.02f, 0.28f), FRotator::ZeroRotator, Team);
	Part(Root, TEXT("Door"), false, FVector(3.8f, 1.36f, 2.1f), FVector(1.2f, 0.03f, 1.7f), FRotator::ZeroRotator, Dark);

	// High straight wing, V tail.
	Part(Root, TEXT("Wing"), false, FVector(0.4f, 0.f, 3.75f), FVector(2.7f, 13.6f, 0.35f), FRotator::ZeroRotator, Body);
	Part(Root, TEXT("WingRoot"), false, FVector(0.4f, 0.f, 3.55f), FVector(3.2f, 2.2f, 0.5f), FRotator::ZeroRotator, Body);
	Part(Root, TEXT("FinL"), false, FVector(-9.0f, -0.9f, 4.3f), FVector(1.9f, 0.16f, 2.3f), FRotator(0.f, 0.f, -32.f), Body);
	Part(Root, TEXT("FinR"), false, FVector(-9.0f, 0.9f, 4.3f), FVector(1.9f, 0.16f, 2.3f), FRotator(0.f, 0.f, 32.f), Body);
	Part(Root, TEXT("FinStripeL"), false, FVector(-9.0f, -1.47f, 5.2f), FVector(1.5f, 0.17f, 0.25f), FRotator(0.f, 0.f, -32.f), Team);
	Part(Root, TEXT("FinStripeR"), false, FVector(-9.0f, 1.47f, 5.2f), FVector(1.5f, 0.17f, 0.25f), FRotator(0.f, 0.f, 32.f), Team);

	// Wingtip pods. Each pivot sits at the wingtip; at tilt 0 the pod points up, at tilt 1 it points forward.
	auto Pod = [this](const TCHAR* Prefix, float Side, TObjectPtr<USceneComponent>& PodOut, TObjectPtr<USceneComponent>& RotorOut)
	{
		PodOut = CreateDefaultSubobject<USceneComponent>(*FString::Printf(TEXT("%sPivot"), Prefix));
		PodOut->SetupAttachment(Root);
		PodOut->SetRelativeLocation(FVector(40.f, Side * 700.f, 375.f));
		Part(PodOut, *FString::Printf(TEXT("%sNacelle"), Prefix), true, FVector(0.f, 0.f, 0.5f), FVector(1.15f, 1.15f, 3.4f), FRotator::ZeroRotator, Body);
		Part(PodOut, *FString::Printf(TEXT("%sIntake"), Prefix), true, FVector(0.f, 0.f, 2.05f), FVector(0.95f, 0.95f, 0.3f), FRotator::ZeroRotator, Dark);
		Part(PodOut, *FString::Printf(TEXT("%sSpinner"), Prefix), true, FVector(0.f, 0.f, 2.45f), FVector(0.55f, 0.55f, 0.6f), FRotator::ZeroRotator, Dark);
		RotorOut = CreateDefaultSubobject<USceneComponent>(*FString::Printf(TEXT("%sRotor"), Prefix));
		RotorOut->SetupAttachment(PodOut);
		RotorOut->SetRelativeLocation(FVector(0.f, 0.f, 240.f));
		for (int32 i = 0; i < 3; ++i)
		{
			USceneComponent* Arm = CreateDefaultSubobject<USceneComponent>(*FString::Printf(TEXT("%sArm%d"), Prefix, i));
			Arm->SetupAttachment(RotorOut);
			Arm->SetRelativeRotation(FRotator(0.f, i * 120.f, 0.f));
			// Blades with a little twist, 4.4 m long.
			Part(Arm, *FString::Printf(TEXT("%sBlade%d"), Prefix, i), false, FVector(2.3f, 0.f, 0.f), FVector(4.4f, 0.32f, 0.05f), FRotator(0.f, 0.f, 9.f), Blade);
		}
		Part(RotorOut, *FString::Printf(TEXT("%sDisc"), Prefix), true, FVector(0.f, 0.f, 0.f), FVector(9.2f, 9.2f, 0.02f), FRotator::ZeroRotator, Blur);
	};
	Pod(TEXT("L"), -1.f, PodL, RotorL);
	Pod(TEXT("R"), 1.f, PodR, RotorR);

	// Nav lights: red left, green right (wingtips), white strobe on the tail.
	Part(Root, TEXT("NavL"), true, FVector(0.4f, -6.85f, 3.75f), FVector(0.22f, 0.22f, 0.22f), FRotator::ZeroRotator, RedL);
	Part(Root, TEXT("NavR"), true, FVector(0.4f, 6.85f, 3.75f), FVector(0.22f, 0.22f, 0.22f), FRotator::ZeroRotator, GreenL);
	Part(Root, TEXT("NavTail"), true, FVector(-9.4f, 0.f, 3.3f), FVector(0.2f, 0.2f, 0.2f), FRotator::ZeroRotator, WhiteL);
	Strobe = CreateDefaultSubobject<UPointLightComponent>(TEXT("Strobe"));
	Strobe->SetupAttachment(Root);
	Strobe->SetRelativeLocation(FVector(-940.f, 0.f, 360.f));
	Strobe->SetIntensityUnits(ELightUnits::Candelas);
	Strobe->SetIntensity(0.f);
	Strobe->SetAttenuationRadius(900.f);
	Strobe->SetCastShadows(false);

	// Gear: nose wheel and two main wheels under the sponsons, raised into the hull in flight.
	Gear = CreateDefaultSubobject<USceneComponent>(TEXT("Gear"));
	Gear->SetupAttachment(Root);
	Part(Gear, TEXT("GearNose"), true, FVector(5.2f, 0.f, 0.45f), FVector(0.45f, 0.45f, 0.9f), FRotator::ZeroRotator, Dark);
	Part(Gear, TEXT("GearL"), true, FVector(0.f, -1.6f, 0.45f), FVector(0.6f, 0.6f, 0.9f), FRotator::ZeroRotator, Dark);
	Part(Gear, TEXT("GearR"), true, FVector(0.f, 1.6f, 0.45f), FVector(0.6f, 0.6f, 0.9f), FRotator::ZeroRotator, Dark);
}

void AKineticVtol::BeginPlay()
{
	Super::BeginPlay();
	UMaterialInterface* Flat = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Generated/Materials/M_KinFlat.M_KinFlat"), nullptr, LOAD_NoWarn | LOAD_Quiet);
	UMaterialInterface* Fx = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Generated/Materials/M_KinFx.M_KinFx"), nullptr, LOAD_NoWarn | LOAD_Quiet);
	auto MakeFlat = [&](const FLinearColor& C, float Rough, float Metal) -> UMaterialInstanceDynamic*
	{
		if (!Flat) { return nullptr; }
		UMaterialInstanceDynamic* M = UMaterialInstanceDynamic::Create(Flat, this);
		M->SetVectorParameterValue(TEXT("Color"), C);
		M->SetScalarParameterValue(TEXT("Roughness"), Rough);
		M->SetScalarParameterValue(TEXT("Metallic"), Metal);
		return M;
	};
	auto MakeFx = [&](const FLinearColor& C, float Glow, float Opacity) -> UMaterialInstanceDynamic*
	{
		if (!Fx) { return nullptr; }
		UMaterialInstanceDynamic* M = UMaterialInstanceDynamic::Create(Fx, this);
		M->SetVectorParameterValue(TEXT("Color"), C);
		M->SetScalarParameterValue(TEXT("Glow"), Glow);
		M->SetScalarParameterValue(TEXT("Opacity"), Opacity);
		return M;
	};
	Mats = {
		MakeFlat(FLinearColor(0.1f, 0.11f, 0.115f), 0.5f, 0.35f),   // body: dark grey
		MakeFlat(FLinearColor(0.03f, 0.032f, 0.035f), 0.6f, 0.2f),  // dark
		MakeFlat(FLinearColor(0.015f, 0.025f, 0.035f), 0.05f, 0.6f), // glass
		MakeFlat(FLinearColor(0.025f, 0.1f, 0.55f), 0.6f, 0.f),     // Bastion blue
		MakeFx(FLinearColor(0.3f, 0.3f, 0.32f), 0.4f, 0.22f),       // rotor blur
		MakeFx(FLinearColor(1.f, 0.05f, 0.03f), 30.f, 1.f),         // red
		MakeFx(FLinearColor(0.05f, 1.f, 0.2f), 30.f, 1.f),          // green
		MakeFx(FLinearColor(1.f, 1.f, 1.f), 0.f, 1.f),              // strobe (driven in Tick)
		MakeFlat(FLinearColor(0.05f, 0.05f, 0.055f), 0.5f, 0.2f),   // blade
	};
	for (int32 i = 0; i < Parts.Num(); ++i)
	{
		if (Parts[i] && Mats.IsValidIndex(PartSlots[i]) && Mats[PartSlots[i]])
		{
			Parts[i]->SetMaterial(0, Mats[PartSlots[i]]);
		}
	}
}

void AKineticVtol::Tick(float Dt)
{
	Super::Tick(Dt);
	Age += Dt;

	// Pods move at a mechanical rate, not instantly.
	ShownTilt = FMath::FInterpConstantTo(ShownTilt, Tilt, Dt, 0.35f);
	const float Pitch = -90.f * ShownTilt;
	PodL->SetRelativeRotation(FRotator(Pitch, 0.f, 0.f));
	PodR->SetRelativeRotation(FRotator(Pitch, 0.f, 0.f));

	// Rotors turn in opposite directions.
	Spin = FMath::Fmod(Spin + RotorRps * 360.f * Dt, 360.f);
	RotorL->SetRelativeRotation(FRotator(0.f, Spin, 0.f));
	RotorR->SetRelativeRotation(FRotator(0.f, -Spin, 0.f));

	// Gear drops (slides down out of the hull) over a second.
	GearT = FMath::FInterpConstantTo(GearT, bGearDown ? 1.f : 0.f, Dt, 1.f);
	Gear->SetRelativeLocation(FVector(0.f, 0.f, FMath::Lerp(80.f, 0.f, GearT)));

	// Tail strobe: double flash every 1.4 s.
	const float Ph = FMath::Fmod(Age, 1.4f);
	const bool bFlash = Ph < 0.05f || (Ph > 0.15f && Ph < 0.2f);
	Strobe->SetIntensity(bFlash ? 3000.f : 0.f);
	if (Mats.IsValidIndex(WhiteL) && Mats[WhiteL])
	{
		Mats[WhiteL]->SetScalarParameterValue(TEXT("Glow"), bFlash ? 60.f : 0.5f);
	}
}
