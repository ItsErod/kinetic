#include "KineticCarbineComponent.h"

#include "Camera/CameraComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/PrimitiveComponent.h"
#include "DrawDebugHelpers.h"
#include "Engine/World.h"
#include "GameFramework/Controller.h"
#include "GameFramework/DamageType.h"
#include "GameFramework/Pawn.h"
#include "Kismet/GameplayStatics.h"
#include "TimerManager.h"

UKineticCarbineComponent::UKineticCarbineComponent()
{
	PrimaryComponentTick.bCanEverTick = true;

	// Godot RECOIL_PATTERN (degrees).
	RecoilPattern = {
		FVector2D(0.f, 1.1f), FVector2D(0.05f, 1.05f), FVector2D(-0.05f, 1.f), FVector2D(0.1f, 0.95f),
		FVector2D(0.2f, 0.85f), FVector2D(0.3f, 0.75f), FVector2D(0.35f, 0.65f), FVector2D(0.25f, 0.55f),
		FVector2D(-0.1f, 0.5f), FVector2D(-0.3f, 0.5f), FVector2D(-0.4f, 0.45f), FVector2D(-0.3f, 0.45f),
		FVector2D(0.1f, 0.4f), FVector2D(0.3f, 0.4f), FVector2D(0.35f, 0.4f), FVector2D(0.1f, 0.4f),
	};
}

void UKineticCarbineComponent::Setup(UCameraComponent* InCamera, USceneComponent* InViewmodel, UPointLightComponent* InMuzzleLight)
{
	Camera = InCamera;
	Viewmodel = InViewmodel;
	MuzzleLight = InMuzzleLight;
	Ammo = MagSize;
	if (Viewmodel.IsValid())
	{
		Viewmodel->SetRelativeLocation(HipPosition);
	}
}

void UKineticCarbineComponent::StartReload()
{
	if (ReloadT > 0.f || Ammo >= MagSize)
	{
		return;
	}
	ReloadDuration = Ammo == 0 ? ReloadEmptyTime : ReloadTime;
	ReloadT = ReloadDuration;
}

void UKineticCarbineComponent::AddLookDelta(const FVector2D& Delta)
{
	const float Mult = FMath::Lerp(1.f, AdsSwayMult, AdsAlpha);
	// The gun lags behind the turn: turning right pushes it left, looking up pushes it down.
	SwayOffset.Y -= Delta.X * SwayPerLook * Mult;
	SwayOffset.Z -= Delta.Y * SwayPerLook * Mult;
	SwayOffset.Y = FMath::Clamp<double>(SwayOffset.Y, -SwayMax, SwayMax);
	SwayOffset.Z = FMath::Clamp<double>(SwayOffset.Z, -SwayMax, SwayMax);
}

float UKineticCarbineComponent::GetCurrentSpreadDeg() const
{
	if (TimeSinceShot >= FirstShotIdle)
	{
		return 0.f;
	}
	return FMath::Lerp(HipSpreadDeg + BloomDeg, AdsSpreadDeg, AdsAlpha);
}

void UKineticCarbineComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);
	const float Dt = DeltaTime;

	TimeSinceShot += Dt;
	if (TimeSinceShot > RecoilResetTime)
	{
		ShotIndex = 0;
	}
	if (TimeSinceShot > 0.05f)
	{
		BloomDeg = FMath::Max(0.f, BloomDeg - (HipBloomMaxDeg / FMath::Max(HipBloomRecover, 0.01f)) * Dt);
	}
	FovPunch = FMath::Max(0.f, FovPunch - (ShotFovPunchDeg / FMath::Max(ShotFovReturn, 0.01f)) * Dt);
	HitMarkerT = FMath::Max(0.f, HitMarkerT - Dt);

	// Reload
	if (ReloadT > 0.f)
	{
		ReloadT -= Dt;
		if (ReloadT <= 0.f)
		{
			ReloadT = 0.f;
			Ammo = MagSize;
		}
	}

	// ADS
	const bool bWantAds = bAimHeld && ReloadT <= 0.f && !bBlocked;
	AdsAlpha = FMath::Clamp(AdsAlpha + (bWantAds ? 1.f : -1.f) * Dt / FMath::Max(AdsTime, 0.01f), 0.f, 1.f);

	// Fire
	ShotCooldown -= Dt;
	if (bTriggerHeld && Ammo <= 0 && ReloadT <= 0.f)
	{
		StartReload();
	}
	const float Interval = 60.f / FMath::Max(RoundsPerMinute, 1.f);
	while (bTriggerHeld && !bBlocked && ShotCooldown <= 0.f && Ammo > 0 && ReloadT <= 0.f)
	{
		FireOnce();
		ShotCooldown += Interval;
	}
	if (ShotCooldown < 0.f)
	{
		ShotCooldown = 0.f;
	}

	// Muzzle flash
	MuzzleT = FMath::Max(0.f, MuzzleT - Dt);
	if (MuzzleLight.IsValid())
	{
		MuzzleLight->SetVisibility(MuzzleT > 0.f);
	}

	// Spring kick. A single explicit step is unstable once Dt is long for this stiffness
	// (a 0.4 s hitch multiplies the offset about 50 times per frame), so substep it.
	{
		constexpr float MaxStep = 1.f / 120.f;
		constexpr int32 MaxSteps = 48;
		const int32 Steps = FMath::Clamp(FMath::CeilToInt(Dt / MaxStep), 1, MaxSteps);
		const float H = FMath::Min(Dt, MaxStep * MaxSteps) / Steps;
		for (int32 I = 0; I < Steps; ++I)
		{
			const FVector Accel = -KickStiffness * KickOffset - KickDamping * KickVelocity;
			KickVelocity += Accel * H;
			KickOffset += KickVelocity * H;
		}
	}

	// Sway returns to rest
	SwayOffset = FMath::Lerp(SwayOffset, FVector::ZeroVector, 1.f - FMath::Exp(-SwayReturn * Dt));

	// Self heal: never feed a non-finite offset to the viewmodel transform.
	if (KickOffset.ContainsNaN() || KickVelocity.ContainsNaN() || KickOffset.GetAbsMax() > 1000.0)
	{
		KickOffset = FVector::ZeroVector;
		KickVelocity = FVector::ZeroVector;
	}
	if (SwayOffset.ContainsNaN())
	{
		SwayOffset = FVector::ZeroVector;
	}

	// Pose
	if (Viewmodel.IsValid())
	{
		const float AdsEase = FMath::SmoothStep(0.f, 1.f, AdsAlpha);
		FVector Pos = FMath::Lerp(HipPosition, AdsPosition, AdsEase) + SwayOffset + KickOffset;
		FRotator Rot = FRotator::ZeroRotator;
		if (ReloadT > 0.f)
		{
			const float Phase = 1.f - ReloadT / FMath::Max(ReloadDuration, 0.01f);
			const float Dip = FMath::Sin(Phase * UE_PI);
			Pos += ReloadDip * Dip;
			Rot = ReloadTilt * Dip;
		}
		Viewmodel->SetRelativeLocationAndRotation(Pos, Rot);
	}
}

void UKineticCarbineComponent::FireOnce()
{
	UWorld* World = GetWorld();
	if (!World || !Camera.IsValid())
	{
		return;
	}

	--Ammo;
	const float SpreadDeg = GetCurrentSpreadDeg();
	BloomDeg = FMath::Min(HipBloomMaxDeg, BloomDeg + HipBloomPerShotDeg);
	TimeSinceShot = 0.f;

	const FVector Start = Camera->GetComponentLocation();
	FVector Dir = Camera->GetForwardVector();
	if (SpreadDeg > 0.f)
	{
		Dir = FMath::VRandCone(Dir, FMath::DegreesToRadians(SpreadDeg));
	}
	const FVector End = Start + Dir * Range;

	FCollisionQueryParams Params(SCENE_QUERY_STAT(KineticCarbine), true, GetOwner());
	FHitResult Hit;
	const bool bHit = World->LineTraceSingleByChannel(Hit, Start, End, ECC_Visibility, Params);
	const FVector Impact = bHit ? Hit.ImpactPoint : End;

	const FVector Muzzle = Viewmodel.IsValid()
		? Viewmodel->GetComponentTransform().TransformPosition(FVector(35.f, 0.f, 0.f))
		: Start;
	DrawDebugLine(World, Muzzle, Impact, FColor(255, 190, 90), false, 0.05f, 0, 0.6f);

	if (bHit)
	{
		DrawDebugPoint(World, Impact + Hit.ImpactNormal * 0.5f, 6.f, FColor(10, 10, 10), false, 8.f);

		AActor* HitActor = Hit.GetActor();
		APawn* OwnerPawn = Cast<APawn>(GetOwner());
		if (HitActor)
		{
			UGameplayStatics::ApplyPointDamage(HitActor, Damage, Dir, Hit, OwnerPawn ? OwnerPawn->GetController() : nullptr, GetOwner(), UDamageType::StaticClass());
		}
		UPrimitiveComponent* Comp = Hit.GetComponent();
		if (Comp)
		{
			if (Comp->IsSimulatingPhysics())
			{
				Comp->AddImpulseAtLocation(Dir * HitImpulse, Impact);
			}
			if (Comp->ComponentHasTag(TEXT("kinetic_target")))
			{
				HitMarkerT = 0.15f;
				PopTarget(Comp);
			}
		}
	}

	ApplyRecoil();

	FovPunch += ShotFovPunchDeg;
	MuzzleT = MuzzleFlashTime;
	KickVelocity += FVector(-KickBack, FMath::FRandRange(-KickSide, KickSide), KickUp);
}

void UKineticCarbineComponent::ApplyRecoil()
{
	APawn* OwnerPawn = Cast<APawn>(GetOwner());
	AController* C = OwnerPawn ? OwnerPawn->GetController() : nullptr;
	if (!C || RecoilPattern.Num() == 0)
	{
		return;
	}

	int32 Index = ShotIndex;
	if (Index >= RecoilPattern.Num())
	{
		const int32 From = FMath::Clamp(RecoilPatternLoopFrom, 0, RecoilPattern.Num() - 1);
		const int32 Span = RecoilPattern.Num() - From;
		Index = From + (Index - From) % FMath::Max(Span, 1);
	}
	++ShotIndex;

	const float Mult = FMath::Lerp(1.f, AdsRecoilMult, AdsAlpha);
	const FVector2D Kick = RecoilPattern[Index] * Mult;
	const float Jitter = RecoilJitterDeg;

	FRotator R = C->GetControlRotation();
	R.Pitch = FMath::Clamp<double>(FRotator::NormalizeAxis(R.Pitch) + Kick.Y + FMath::FRandRange(-Jitter, Jitter), -89.f, 89.f);
	R.Yaw += Kick.X + FMath::FRandRange(-Jitter, Jitter);
	C->SetControlRotation(R);
}

void UKineticCarbineComponent::PopTarget(UPrimitiveComponent* Comp)
{
	UWorld* World = GetWorld();
	if (!World || !Comp)
	{
		return;
	}
	Comp->SetVisibility(false);
	Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision);

	TWeakObjectPtr<UPrimitiveComponent> Weak(Comp);
	FTimerHandle Handle;
	World->GetTimerManager().SetTimer(Handle, FTimerDelegate::CreateLambda([Weak]()
	{
		if (UPrimitiveComponent* Target = Weak.Get())
		{
			Target->SetVisibility(true);
			Target->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
		}
	}), 1.5f, false);
}
