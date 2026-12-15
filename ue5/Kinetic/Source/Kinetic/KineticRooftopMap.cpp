#include "KineticRooftopMap.h"

#include "KineticCharacter.h"
#include "KineticTablet.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"

namespace
{
	struct FLayerDef
	{
		const TCHAR* Key;
		bool bCylinder;
		const TCHAR* Material;  // Facade, Concrete or Flat
		FLinearColor Color;
		float Roughness;
		float Metallic;
		bool bCollide;
		bool bShadow;
	};

	const FLayerDef LayerDefs[] = {
		{TEXT("facade"), false, TEXT("Facade"), FLinearColor(0.30f, 0.29f, 0.28f), 0.6f, 0.f, true, true},
		{TEXT("facade2"), false, TEXT("Facade"), FLinearColor(0.17f, 0.19f, 0.22f), 0.5f, 0.f, true, true},
		{TEXT("roof"), false, TEXT("Concrete"), FLinearColor(0.34f, 0.33f, 0.31f), 0.85f, 0.f, true, true},
		{TEXT("parapet"), false, TEXT("Concrete"), FLinearColor(0.5f, 0.48f, 0.45f), 0.8f, 0.f, true, true},
		{TEXT("metal"), false, TEXT("Flat"), FLinearColor(0.42f, 0.43f, 0.44f), 0.38f, 0.85f, true, true},
		{TEXT("metalcyl"), true, TEXT("Flat"), FLinearColor(0.5f, 0.5f, 0.5f), 0.35f, 0.85f, true, true},
		{TEXT("dark"), false, TEXT("Flat"), FLinearColor(0.045f, 0.047f, 0.05f), 0.5f, 0.2f, true, true},
		{TEXT("glass"), false, TEXT("Flat"), FLinearColor(0.02f, 0.035f, 0.05f), 0.04f, 0.4f, true, true},
		{TEXT("pad"), true, TEXT("Flat"), FLinearColor(0.07f, 0.07f, 0.075f), 0.75f, 0.f, true, true},
		{TEXT("padring"), true, TEXT("Flat"), FLinearColor(0.85f, 0.55f, 0.04f), 0.6f, 0.f, false, false},
		{TEXT("paddark"), true, TEXT("Flat"), FLinearColor(0.07f, 0.07f, 0.075f), 0.75f, 0.f, false, false},
		{TEXT("white"), false, TEXT("Flat"), FLinearColor(0.75f, 0.75f, 0.72f), 0.6f, 0.f, false, false},
		{TEXT("red"), false, TEXT("Flat"), FLinearColor(0.55f, 0.025f, 0.02f), 0.7f, 0.f, true, true},
		{TEXT("blue"), false, TEXT("Flat"), FLinearColor(0.025f, 0.1f, 0.55f), 0.7f, 0.f, true, true},
		{TEXT("skyline"), false, TEXT("Facade"), FLinearColor(0.22f, 0.22f, 0.24f), 0.5f, 0.f, false, false},
		{TEXT("skyline2"), false, TEXT("Facade"), FLinearColor(0.12f, 0.13f, 0.15f), 0.4f, 0.f, false, false},
		{TEXT("street"), false, TEXT("Concrete"), FLinearColor(0.1f, 0.1f, 0.11f), 0.9f, 0.f, true, false},
	};
}

AKineticRooftopMap::AKineticRooftopMap()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.TickInterval = 0.1f;
	SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
}

UInstancedStaticMeshComponent* AKineticRooftopMap::Layer(FName Key)
{
	if (TObjectPtr<UInstancedStaticMeshComponent>* Found = MeshLayers.Find(Key))
	{
		return *Found;
	}
	const FLayerDef* Def = nullptr;
	for (const FLayerDef& D : LayerDefs)
	{
		if (Key == D.Key)
		{
			Def = &D;
			break;
		}
	}
	if (!Def)
	{
		return nullptr;
	}
	UInstancedStaticMeshComponent* C = NewObject<UInstancedStaticMeshComponent>(this, Key);
	C->SetStaticMesh(Def->bCylinder ? Cylinder.Get() : Cube.Get());
	C->SetMobility(EComponentMobility::Static);
	C->SetCollisionEnabled(Def->bCollide ? ECollisionEnabled::QueryAndPhysics : ECollisionEnabled::NoCollision);
	C->SetCollisionProfileName(Def->bCollide ? UCollisionProfile::BlockAll_ProfileName : UCollisionProfile::NoCollision_ProfileName);
	C->SetCastShadow(Def->bShadow);
	C->SetupAttachment(GetRootComponent());

	const FString Path = FString::Printf(TEXT("/Game/Generated/Materials/M_Kin%s.M_Kin%s"), Def->Material, Def->Material);
	if (UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, *Path, nullptr, LOAD_NoWarn | LOAD_Quiet))
	{
		UMaterialInstanceDynamic* MID = UMaterialInstanceDynamic::Create(Base, this);
		MID->SetVectorParameterValue(TEXT("Color"), Def->Color);
		MID->SetScalarParameterValue(TEXT("Roughness"), Def->Roughness);
		MID->SetScalarParameterValue(TEXT("Metallic"), Def->Metallic);
		if (FCString::Strncmp(Def->Key, TEXT("skyline"), 7) == 0)
		{
			MID->SetScalarParameterValue(TEXT("LitShare"), 0.3f);
			MID->SetScalarParameterValue(TEXT("WindowGlow"), 1.2f);
		}
		else if (FCString::Strncmp(Def->Material, TEXT("Facade"), 6) == 0)
		{
			MID->SetScalarParameterValue(TEXT("LitShare"), 0.2f);
			MID->SetScalarParameterValue(TEXT("WindowGlow"), 0.6f);
		}
		C->SetMaterial(0, MID);
	}
	C->RegisterComponent();
	MeshLayers.Add(Key, C);
	return C;
}

void AKineticRooftopMap::Box(FName LayerKey, const FVector& CenterM, const FVector& SizeM, const FRotator& Rot)
{
	if (UInstancedStaticMeshComponent* C = Layer(LayerKey))
	{
		C->AddInstance(FTransform(Rot, CenterM * 100.f, SizeM), true);
	}
}

void AKineticRooftopMap::Cyl(FName LayerKey, const FVector& BaseM, float DiameterM, float HeightM)
{
	if (UInstancedStaticMeshComponent* C = Layer(LayerKey))
	{
		C->AddInstance(FTransform(FRotator::ZeroRotator, (BaseM + FVector(0.f, 0.f, HeightM * 0.5f)) * 100.f, FVector(DiameterM, DiameterM, HeightM)), true);
	}
}

void AKineticRooftopMap::Building(const FVector2D& C, const FVector2D& S, float Top, const TArray<FVector4>& Gaps)
{
	const float Street = StreetZ / 100.f;
	const float H = Top - 0.3f - Street;
	const bool bAlt = FMath::Abs(FMath::Fmod(C.X + C.Y, 2.f)) > 0.5f;
	Box(bAlt ? TEXT("facade2") : TEXT("facade"), FVector(C.X, C.Y, Street + H * 0.5f), FVector(S.X, S.Y, H));
	Box(TEXT("roof"), FVector(C.X, C.Y, Top - 0.15f), FVector(S.X + 0.2f, S.Y + 0.2f, 0.3f));

	// Parapets, 0.9 m (low enough to vault), split around the gaps. Edge 0 east (+X), 1 west, 2 north (+Y), 3 south.
	const float PH = 0.9f, PT = 0.3f;
	for (int32 Edge = 0; Edge < 4; ++Edge)
	{
		const bool bX = Edge < 2;  // east and west edges run along Y
		const float Fixed = bX ? C.X + (Edge == 0 ? 1.f : -1.f) * (S.X * 0.5f - PT * 0.5f) : C.Y + (Edge == 2 ? 1.f : -1.f) * (S.Y * 0.5f - PT * 0.5f);
		const float Lo = bX ? C.Y - S.Y * 0.5f : C.X - S.X * 0.5f;
		const float Hi = bX ? C.Y + S.Y * 0.5f : C.X + S.X * 0.5f;
		TArray<FVector2D> Spans = {FVector2D(Lo, Hi)};
		for (const FVector4& G : Gaps)
		{
			if ((int32)G.X != Edge)
			{
				continue;
			}
			TArray<FVector2D> Next;
			for (const FVector2D& Sp : Spans)
			{
				if (G.Z <= Sp.X || G.Y >= Sp.Y)
				{
					Next.Add(Sp);
					continue;
				}
				if (G.Y > Sp.X) { Next.Add(FVector2D(Sp.X, G.Y)); }
				if (G.Z < Sp.Y) { Next.Add(FVector2D(G.Z, Sp.Y)); }
			}
			Spans = Next;
		}
		for (const FVector2D& Sp : Spans)
		{
			const float Len = Sp.Y - Sp.X;
			if (Len < 0.2f)
			{
				continue;
			}
			const float Mid = (Sp.X + Sp.Y) * 0.5f;
			Box(TEXT("parapet"), bX ? FVector(Fixed, Mid, Top + PH * 0.5f) : FVector(Mid, Fixed, Top + PH * 0.5f),
				bX ? FVector(PT, Len, PH) : FVector(Len, PT, PH));
		}
	}
}

void AKineticRooftopMap::Build()
{
	if (bBuilt)
	{
		return;
	}
	bBuilt = true;
	Cube = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube"));
	Cylinder = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	if (!Cube || !Cylinder)
	{
		return;
	}

	// The five playable roofs. Gaps in the parapets line up with the routes between them.
	Building(FVector2D(0.f, 0.f), FVector2D(30.f, 24.f), 0.f, {FVector4(0, 5.f, 12.f, 0), FVector4(1, -11.f, 6.f, 0), FVector4(2, 8.f, 15.f, 0), FVector4(3, -3.f, 3.f, 0)});
	Building(FVector2D(34.f, 2.f), FVector2D(20.f, 22.f), -2.f, {FVector4(1, 5.f, 13.f, 0), FVector4(2, 23.f, 30.f, 0), FVector4(3, 31.f, 41.f, 0)});
	Building(FVector2D(36.f, -26.f), FVector2D(22.f, 20.f), -5.f, {FVector4(2, 31.f, 41.f, 0)});
	Building(FVector2D(0.f, -36.f), FVector2D(26.f, 26.f), 6.f, {FVector4(2, -3.f, 3.f, 0)});
	Building(FVector2D(-36.f, -6.f), FVector2D(24.f, 28.f), -1.f, {FVector4(0, -11.f, 6.f, 0)});

	// R1 -> R2: billboard frame beside the 9 m gap, run along its face to cross.
	Box(TEXT("dark"), FVector(19.5f, 12.6f, 1.f), FVector(17.f, 0.5f, 8.f));
	Box(TEXT("metal"), FVector(19.5f, 12.95f, -3.4f), FVector(17.f, 0.2f, 0.4f));
	for (float X = 12.f; X <= 27.f; X += 5.f)
	{
		Box(TEXT("metal"), FVector(X, 13.1f, -2.f), FVector(0.3f, 0.3f, 14.f));
	}
	// R1 -> R5: an elevator shaft wall to run on, and a crane beam to balance across.
	Box(TEXT("parapet"), FVector(-19.5f, -11.5f, 0.f), FVector(13.f, 1.2f, 12.f));
	Box(TEXT("metal"), FVector(-19.5f, 4.f, -0.45f), FVector(10.f, 0.6f, 0.5f));
	// R2 -> R3: a steel walkway beam over the gap, then a 3 m drop onto the data roof.
	Box(TEXT("metal"), FVector(36.f, -12.5f, -2.25f), FVector(2.f, 7.6f, 0.4f));
	Box(TEXT("metal"), FVector(35.1f, -12.5f, -1.5f), FVector(0.1f, 7.6f, 1.1f));
	Box(TEXT("metal"), FVector(36.9f, -12.5f, -1.5f), FVector(0.1f, 7.6f, 1.1f));
	// R1 -> R4: a glass skybridge ramp up to the helipad tower (28 degrees).
	const float RampLen = FMath::Sqrt(11.f * 11.f + 6.f * 6.f);
	const FRotator Ramp(FMath::RadiansToDegrees(FMath::Atan2(6.f, 11.f)), -90.f, 0.f);
	Box(TEXT("roof"), FVector(0.f, -17.5f, 2.9f), FVector(RampLen, 4.f, 0.3f), Ramp);
	Box(TEXT("glass"), FVector(-2.05f, -17.5f, 3.6f), FVector(RampLen, 0.1f, 1.2f), Ramp);
	Box(TEXT("glass"), FVector(2.05f, -17.5f, 3.6f), FVector(RampLen, 0.1f, 1.2f), Ramp);

	Props();
	Skyline();

	// Street far below, big enough to reach the fog.
	Box(TEXT("street"), FVector(0.f, 0.f, StreetZ / 100.f - 0.5f), FVector(2400.f, 2400.f, 1.f));
}

void AKineticRooftopMap::Props()
{
	// R1 Bastion spawn: stair hut, AC units, team banners, a water tank.
	Box(TEXT("parapet"), FVector(-9.f, -7.f, 1.6f), FVector(5.f, 4.f, 3.2f));
	Box(TEXT("dark"), FVector(-9.f, -4.98f, 1.1f), FVector(1.4f, 0.05f, 2.2f));
	Box(TEXT("metal"), FVector(4.f, -8.f, 0.6f), FVector(2.4f, 1.6f, 1.2f));
	Box(TEXT("metal"), FVector(7.f, -8.f, 0.6f), FVector(2.4f, 1.6f, 1.2f));
	Cyl(TEXT("metalcyl"), FVector(9.f, 7.f, 0.f), 0.8f, 1.6f);
	Box(TEXT("blue"), FVector(-14.8f, 0.f, 3.f), FVector(0.1f, 3.f, 4.f));
	Box(TEXT("metal"), FVector(-14.8f, 0.f, 2.5f), FVector(0.15f, 0.15f, 5.f));
	Cyl(TEXT("metalcyl"), FVector(-10.f, 8.f, 0.f), 0.4f, 2.5f);
	Cyl(TEXT("metalcyl"), FVector(-10.f, 8.f, 2.5f), 3.2f, 3.5f);

	// R2: rows of solar panels to vault and slide between, a vent stack.
	for (int32 i = 0; i < 3; ++i)
	{
		Box(TEXT("glass"), FVector(30.f + i * 4.5f, -4.f, 0.6f - 2.f), FVector(3.f, 6.f, 0.1f), FRotator(0.f, 0.f, 25.f));
		Box(TEXT("metal"), FVector(30.f + i * 4.5f, -4.f, 0.25f - 2.f), FVector(0.2f, 5.f, 0.5f));
	}
	Cyl(TEXT("metalcyl"), FVector(40.f, 9.f, -2.f), 1.2f, 3.f);

	// R3: the server hut that holds the data drive, glass skylights on its roof.
	Box(TEXT("parapet"), FVector(36.f, -28.f, -3.4f), FVector(8.f, 6.f, 3.2f));
	Box(TEXT("dark"), FVector(36.f, -24.98f, -3.9f), FVector(1.6f, 0.05f, 2.2f));
	Box(TEXT("glass"), FVector(34.5f, -28.f, -1.75f), FVector(2.4f, 4.f, 0.1f));
	Box(TEXT("glass"), FVector(37.5f, -28.f, -1.75f), FVector(2.4f, 4.f, 0.1f));
	Box(TEXT("metal"), FVector(41.5f, -31.f, -4.4f), FVector(1.6f, 1.6f, 1.2f));
	Box(TEXT("metal"), FVector(31.f, -33.f, -4.4f), FVector(2.4f, 1.6f, 1.2f));

	// R4: the helipad (decision 8), lights at the corners, a radio mast.
	Cyl(TEXT("pad"), FVector(0.f, -37.f, 6.f), 19.f, 0.12f);
	Cyl(TEXT("padring"), FVector(0.f, -37.f, 6.12f), 16.f, 0.02f);
	Cyl(TEXT("paddark"), FVector(0.f, -37.f, 6.13f), 15.f, 0.02f);
	Box(TEXT("white"), FVector(-2.f, -37.f, 6.16f), FVector(0.8f, 6.f, 0.02f));
	Box(TEXT("white"), FVector(2.f, -37.f, 6.16f), FVector(0.8f, 6.f, 0.02f));
	Box(TEXT("white"), FVector(0.f, -37.f, 6.16f), FVector(3.2f, 0.8f, 0.02f));
	for (const FVector2D& L : {FVector2D(-11.f, -25.f), FVector2D(11.f, -25.f), FVector2D(-11.f, -47.f), FVector2D(11.f, -47.f)})
	{
		Box(TEXT("padring"), FVector(L.X, L.Y, 6.25f), FVector(0.4f, 0.4f, 0.5f));
	}
	Box(TEXT("metal"), FVector(10.f, -46.f, 12.f), FVector(0.3f, 0.3f, 12.f));
	Box(TEXT("metal"), FVector(10.f, -46.f, 14.f), FVector(2.f, 0.1f, 0.1f));

	// R5 Kestrel spawn: containers for cover, team banner, AC units.
	Box(TEXT("red"), FVector(-24.2f, 0.f, 2.f), FVector(0.1f, 3.f, 4.f));
	Box(TEXT("metal"), FVector(-24.2f, 0.f, 1.5f), FVector(0.15f, 0.15f, 5.f));
	Box(TEXT("dark"), FVector(-40.f, -14.f, 0.3f), FVector(6.f, 2.4f, 2.6f));
	Box(TEXT("metal"), FVector(-34.f, 6.f, -0.4f), FVector(2.4f, 1.6f, 1.2f));
	Box(TEXT("metal"), FVector(-44.f, 2.f, -0.4f), FVector(1.6f, 3.2f, 1.2f));
	Cyl(TEXT("metalcyl"), FVector(-30.f, -16.f, -1.f), 1.f, 2.2f);
}

void AKineticRooftopMap::Skyline()
{
	// A ring of towers, taller further out, none inside the playable area. Deterministic per seed.
	FRandomStream R(SkylineSeed);
	const float Street = StreetZ / 100.f;
	int32 Placed = 0;
	for (int32 Tries = 0; Tries < SkylineTowers * 4 && Placed < SkylineTowers; ++Tries)
	{
		const float Ang = R.FRandRange(0.f, 2.f * UE_PI);
		const float Rad = R.FRandRange(95.f, 700.f);
		const FVector2D C(FMath::Cos(Ang) * Rad, FMath::Sin(Ang) * Rad);
		const float W = R.FRandRange(18.f, 55.f);
		const float D = R.FRandRange(18.f, 55.f);
		// The near ring sits around roof height, the far ring towers over it.
		const float Top = FMath::Lerp(R.FRandRange(-25.f, 15.f), R.FRandRange(40.f, 220.f), FMath::Clamp((Rad - 95.f) / 500.f, 0.f, 1.f));
		const float H = Top - Street;
		Box(R.FRand() < 0.5f ? TEXT("skyline") : TEXT("skyline2"), FVector(C.X, C.Y, Street + H * 0.5f), FVector(W, D, H), FRotator(0.f, R.FRandRange(-8.f, 8.f), 0.f));
		// A setback crown on some.
		if (R.FRand() < 0.35f)
		{
			const float H2 = R.FRandRange(8.f, 30.f);
			Box(TEXT("skyline2"), FVector(C.X, C.Y, Top + H2 * 0.5f), FVector(W * 0.6f, D * 0.6f, H2));
		}
		++Placed;
	}
}

void AKineticRooftopMap::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	// Instant respawn at the team spot (decision 11) when the player falls off the roofs.
	APawn* P = UGameplayStatics::GetPlayerPawn(this, 0);
	if (P && P->GetActorLocation().Z < KillZ)
	{
		const FTransform S = GetPlayerSpawn();
		P->SetActorLocation(S.GetLocation(), false, nullptr, ETeleportType::ResetPhysics);
		if (ACharacter* C = Cast<ACharacter>(P))
		{
			C->GetCharacterMovement()->StopMovementImmediately();
		}
		if (AController* Ctrl = P->GetController())
		{
			Ctrl->SetControlRotation(S.Rotator());
		}
		UKineticTabletComponent::AddLog(this, TEXT("Fell off the roofs. Back at the Bastion spot"));
	}
}
