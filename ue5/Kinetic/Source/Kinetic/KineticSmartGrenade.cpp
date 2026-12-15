#include "KineticSmartGrenade.h"

#include "KineticSoldier.h"
#include "KineticTablet.h"

#include "Components/PointLightComponent.h"
#include "Components/SphereComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/OverlapResult.h"
#include "Engine/World.h"
#include "GameFramework/ProjectileMovementComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	UMaterialInstanceDynamic* FlatMat(UObject* Outer, const FLinearColor& C, float Rough, float Metal)
	{
		UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Generated/Materials/M_KinFlat.M_KinFlat"), nullptr, LOAD_NoWarn | LOAD_Quiet);
		if (!Base)
		{
			return nullptr;
		}
		UMaterialInstanceDynamic* M = UMaterialInstanceDynamic::Create(Base, Outer);
		M->SetVectorParameterValue(TEXT("Color"), C);
		M->SetScalarParameterValue(TEXT("Roughness"), Rough);
		M->SetScalarParameterValue(TEXT("Metallic"), Metal);
		return M;
	}
}

AKineticSmartGrenade::AKineticSmartGrenade()
{
	PrimaryActorTick.bCanEverTick = true;

	Collision = CreateDefaultSubobject<USphereComponent>(TEXT("Collision"));
	Collision->InitSphereRadius(5.f);
	Collision->SetCollisionProfileName(UCollisionProfile::BlockAllDynamic_ProfileName);
	// Don't bounce off the thrower's own capsule on the way out.
	Collision->SetCollisionResponseToChannel(ECC_Pawn, ECR_Ignore);
	Collision->SetCanEverAffectNavigation(false);
	SetRootComponent(Collision);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> Cyl(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> Sph(TEXT("/Engine/BasicShapes/Sphere.Sphere"));

	// A squat cylinder body (6.4 cm across, 9 cm long) with a sensor band.
	Body = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Body"));
	Body->SetupAttachment(Collision);
	Body->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Body->SetRelativeScale3D(FVector(0.064f, 0.064f, 0.09f));
	Body->SetRelativeRotation(FRotator(90.f, 0.f, 0.f));
	if (Cyl.Succeeded()) { Body->SetStaticMesh(Cyl.Object); }

	Band = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Band"));
	Band->SetupAttachment(Collision);
	Band->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Band->SetRelativeScale3D(FVector(0.068f, 0.068f, 0.018f));
	Band->SetRelativeRotation(FRotator(90.f, 0.f, 0.f));
	if (Cyl.Succeeded()) { Band->SetStaticMesh(Cyl.Object); }

	Blink = CreateDefaultSubobject<UPointLightComponent>(TEXT("Blink"));
	Blink->SetupAttachment(Collision);
	Blink->SetIntensityUnits(ELightUnits::Candelas);
	Blink->SetIntensity(0.f);
	Blink->SetAttenuationRadius(120.f);
	Blink->SetCastShadows(false);

	Move = CreateDefaultSubobject<UProjectileMovementComponent>(TEXT("Move"));
	Move->UpdatedComponent = Collision;
	Move->bShouldBounce = true;
	Move->Bounciness = 0.35f;
	Move->Friction = 0.4f;
	Move->ProjectileGravityScale = 1.f;
	Move->bRotationFollowsVelocity = false;
	Move->InitialSpeed = 0.f;
	Move->MaxSpeed = 4000.f;
	Move->bAutoActivate = false;
}

void AKineticSmartGrenade::Launch(const FVector& Velocity, AActor* InTarget, AController* InInstigator)
{
	Target = InTarget;
	Thrower = InInstigator;
	if (UMaterialInstanceDynamic* M = FlatMat(this, FLinearColor(0.06f, 0.065f, 0.06f), 0.45f, 0.6f)) { Body->SetMaterial(0, M); }
	if (UMaterialInstanceDynamic* M = FlatMat(this, FLinearColor(0.55f, 0.42f, 0.25f), 0.6f, 0.f)) { Band->SetMaterial(0, M); }
	Move->Velocity = Velocity;
	Move->OnProjectileBounce.AddDynamic(this, &AKineticSmartGrenade::OnBounce);
	Move->Activate(true);
	// A spinning throw.
	SetActorRotation(Velocity.Rotation());
	UE_LOG(LogTemp, Log, TEXT("KINETIC: smart grenade thrown%s"), InTarget ? *FString::Printf(TEXT(", locked on %s"), *InTarget->GetName()) : TEXT(", no lock"));
}

FVector AKineticSmartGrenade::AimPoint() const
{
	const AActor* T = Target.Get();
	if (!T)
	{
		return GetActorLocation();
	}
	// Aim at the chest, not the feet: the actor origin of a character is its capsule centre (hips).
	return T->GetActorLocation() + FVector(0.f, 0.f, 30.f);
}

void AKineticSmartGrenade::OnBounce(const FHitResult& Hit, const FVector& ImpactVelocity)
{
	if (FuseLeft < 0.f && !Target.IsValid())
	{
		FuseLeft = BounceFuse;
	}
}

void AKineticSmartGrenade::Tick(float Dt)
{
	Super::Tick(Dt);
	if (bExploded)
	{
		TickFx(Dt);
		return;
	}
	Age += Dt;

	// A dead or vanished target ends the lock; the grenade falls back to a fuse.
	if (const AKineticSoldier* S = Cast<AKineticSoldier>(Target.Get()))
	{
		if (S->IsDead())
		{
			Target = nullptr;
			FuseLeft = FMath::Max(FuseLeft, 0.8f);
		}
	}

	const bool bLocked = Target.IsValid();
	if (bLocked && Age > ArmDelay)
	{
		// Steer: thrust toward the target, with gravity partly cancelled so it can climb a little.
		const FVector To = AimPoint() - GetActorLocation();
		const FVector Want = To.GetSafeNormal() * HomingMaxSpeed;
		const FVector Steer = (Want - Move->Velocity).GetClampedToMaxSize(HomingAccel * Dt);
		Move->Velocity += Steer + FVector(0.f, 0.f, -GetWorld()->GetGravityZ() * 0.6f * Dt);
		Move->Velocity = Move->Velocity.GetClampedToMaxSize(HomingMaxSpeed);
		if (To.Size() < ProximityRadius)
		{
			Explode();
			return;
		}
	}

	// Spin while flying.
	AddActorLocalRotation(FRotator(0.f, 0.f, 900.f * Dt));

	// Blink: fast red when locked, slow amber otherwise.
	const float Rate = bLocked ? 9.f : 2.5f;
	const bool bOn = FMath::Frac(Age * Rate) < 0.35f;
	Blink->SetLightColor(bLocked ? FLinearColor(1.f, 0.12f, 0.06f) : FLinearColor(1.f, 0.6f, 0.15f));
	Blink->SetIntensity(bOn ? 4.f : 0.f);

	if (FuseLeft >= 0.f)
	{
		FuseLeft -= Dt;
		if (FuseLeft <= 0.f)
		{
			Explode();
			return;
		}
	}
	if (Age > MaxLife)
	{
		Explode();
	}
}

void AKineticSmartGrenade::Explode()
{
	if (bExploded)
	{
		return;
	}
	bExploded = true;
	Move->StopMovementImmediately();
	Move->Deactivate();
	Collision->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Body->SetVisibility(false);
	Band->SetVisibility(false);
	Blink->SetIntensity(0.f);

	const FVector At = GetActorLocation();
	UE_LOG(LogTemp, Log, TEXT("KINETIC: smart grenade burst at %s after %.2f s"), *At.ToString(), Age);

	TArray<AActor*> Ignore;
	UGameplayStatics::ApplyRadialDamageWithFalloff(this, Damage, MinDamage, At, InnerRadius, OuterRadius, 1.f,
		UDamageType::StaticClass(), Ignore, this, Thrower.Get(), ECC_Visibility);

	// Push loose physics bodies (ragdolls, including the ones this blast just made).
	TArray<FOverlapResult> Hits;
	FCollisionObjectQueryParams Objects(FCollisionObjectQueryParams::AllDynamicObjects);
	GetWorld()->OverlapMultiByObjectType(Hits, At, FQuat::Identity, Objects, FCollisionShape::MakeSphere(OuterRadius));
	for (const FOverlapResult& O : Hits)
	{
		UPrimitiveComponent* P = O.GetComponent();
		if (P && P->IsSimulatingPhysics())
		{
			P->AddRadialImpulse(At, OuterRadius, BlastImpulse, ERadialImpulseFalloff::RIF_Linear, true);
		}
	}

	SpawnFx();
	SetLifeSpan(3.5f);
}

void AKineticSmartGrenade::SpawnFx()
{
	UStaticMesh* Sphere = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Sphere.Sphere"));
	UMaterialInterface* Fx = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Generated/Materials/M_KinFx.M_KinFx"), nullptr, LOAD_NoWarn | LOAD_Quiet);

	Flash = NewObject<UPointLightComponent>(this);
	Flash->SetupAttachment(GetRootComponent());
	Flash->SetIntensityUnits(ELightUnits::Candelas);
	Flash->SetLightColor(FLinearColor(1.f, 0.6f, 0.3f));
	Flash->SetAttenuationRadius(1800.f);
	Flash->SetIntensity(9000.f);
	Flash->SetCastShadows(false);
	Flash->RegisterComponent();

	if (!Sphere || !Fx)
	{
		return;
	}
	FRandomStream R(FMath::Rand());
	auto Add = [&](bool bFire, const FVector& Vel, float S0, float S1, float Life, float Delay, float Opacity, const FLinearColor& C, float Glow)
	{
		UStaticMeshComponent* M = NewObject<UStaticMeshComponent>(this);
		M->SetStaticMesh(Sphere);
		M->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		M->SetCastShadow(false);
		M->SetupAttachment(GetRootComponent());
		M->SetRelativeScale3D(FVector(0.01f));
		M->SetUsingAbsoluteRotation(true);
		M->SetUsingAbsoluteScale(true);
		UMaterialInstanceDynamic* Mat = UMaterialInstanceDynamic::Create(Fx, this);
		Mat->SetVectorParameterValue(TEXT("Color"), C);
		Mat->SetScalarParameterValue(TEXT("Glow"), Glow);
		Mat->SetScalarParameterValue(TEXT("Opacity"), 0.f);
		M->SetMaterial(0, Mat);
		M->RegisterComponent();
		PuffMeshes.Add(M);
		Puffs.Add({M, Mat, Vel, S0, S1, Life, Delay, Opacity, bFire});
	};
	// Fireball: a hot core and a few lobes.
	Add(true, FVector::ZeroVector, 0.3f, 2.f, 0.26f, 0.f, 0.8f, FLinearColor(1.f, 0.6f, 0.25f), 6.f);
	for (int32 i = 0; i < 7; ++i)
	{
		const FVector D = R.VRand() * FVector(1.f, 1.f, 0.6f) + FVector(0.f, 0.f, 0.35f);
		Add(true, D * R.FRandRange(500.f, 900.f), 0.2f, R.FRandRange(0.9f, 1.5f), R.FRandRange(0.3f, 0.45f), 0.015f * i, 0.75f, FLinearColor(1.f, 0.42f, 0.1f), 3.5f);
	}
	// Smoke: dusty grey puffs that rise and spread.
	for (int32 i = 0; i < 9; ++i)
	{
		const FVector D = R.VRand() * FVector(1.f, 1.f, 0.3f) * R.FRandRange(150.f, 380.f) + FVector(0.f, 0.f, R.FRandRange(60.f, 160.f));
		const float G = R.FRandRange(0.16f, 0.3f);
		Add(false, D, 0.8f, R.FRandRange(2.6f, 4.2f), R.FRandRange(2.2f, 3.2f), 0.05f + 0.02f * i, 0.55f, FLinearColor(G, G * 0.95f, G * 0.9f), 0.7f);
	}
}

void AKineticSmartGrenade::TickFx(float Dt)
{
	FxT += Dt;
	if (Flash)
	{
		Flash->SetIntensity(9000.f * FMath::Exp(-FxT * 14.f));
	}
	for (FPuff& P : Puffs)
	{
		const float T = (FxT - P.Delay) / P.Life;
		if (!P.Mesh || T < 0.f)
		{
			continue;
		}
		if (T >= 1.f)
		{
			P.Mesh->SetVisibility(false);
			continue;
		}
		// Grow fast then slow, drift with drag, fade in fast and out slowly.
		const float Grow = 1.f - FMath::Pow(1.f - T, 3.f);
		const float Size = FMath::Lerp(P.Size0, P.Size1, Grow);
		P.Velocity *= FMath::Exp(-Dt * (P.bFire ? 5.f : 1.8f));
		if (!P.bFire)
		{
			P.Velocity.Z += 40.f * Dt;  // smoke rises
		}
		P.Mesh->SetWorldLocation(P.Mesh->GetComponentLocation() + P.Velocity * Dt);
		P.Mesh->SetWorldScale3D(FVector(Size));
		const float Alpha = FMath::Clamp(T / 0.08f, 0.f, 1.f) * (P.bFire ? (1.f - T) : FMath::Square(1.f - T));
		P.Mat->SetScalarParameterValue(TEXT("Opacity"), P.Opacity * Alpha);
		if (P.bFire)
		{
			// Fire cools from white-yellow to deep orange.
			P.Mat->SetVectorParameterValue(TEXT("Color"), FMath::Lerp(FLinearColor(1.f, 0.7f, 0.35f), FLinearColor(0.7f, 0.16f, 0.03f), T));
		}
	}
}
