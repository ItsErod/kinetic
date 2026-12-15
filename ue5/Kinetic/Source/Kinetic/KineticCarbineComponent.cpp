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

// Spring ------------------------------------------------------------------------------------------

void FKineticSpring::Step(const FVector& Target, float Stiffness, float Damping, float Dt)
{
	// Explicit integration is unstable once Dt is long for this stiffness, so substep at 240 Hz.
	constexpr float MaxStep = 1.f / 240.f;
	constexpr int32 MaxSteps = 96;
	const int32 Steps = FMath::Clamp(FMath::CeilToInt(Dt / MaxStep), 1, MaxSteps);
	const float H = FMath::Min(Dt, MaxStep * MaxSteps) / Steps;
	for (int32 I = 0; I < Steps; ++I)
	{
		const FVector Accel = -Stiffness * (X - Target) - Damping * V;
		V += Accel * H;
		X += V * H;
	}
}

void FKineticSpring::Heal(double Limit)
{
	if (X.ContainsNaN() || V.ContainsNaN() || X.GetAbsMax() > Limit || V.GetAbsMax() > Limit * 100.0)
	{
		X = FVector::ZeroVector;
		V = FVector::ZeroVector;
	}
}

namespace
{
	float Smooth01(float A, float B, float T)
	{
		return FMath::SmoothStep(A, B, T);
	}

	FVector RotToVec(const FRotator& R) { return FVector(R.Pitch, R.Yaw, R.Roll); }
}

// Carbine -----------------------------------------------------------------------------------------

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
		Viewmodel->SetRelativeLocationAndRotation(HipPosition, HipRotation);
	}
	if (MuzzleLight.IsValid())
	{
		MuzzleLight->SetRelativeLocation(MuzzlePoint + FVector(14.f, 0.f, 0.f));
		MuzzleLight->SetAttenuationRadius(450.f);
	}
}

void UKineticCarbineComponent::SetParts(USceneComponent* InMagazine, USceneComponent* InChargingHandle)
{
	Magazine = InMagazine;
	ChargingHandle = InChargingHandle;
	MagRest = InMagazine ? InMagazine->GetRelativeLocation() : FVector::ZeroVector;
	ChargingRest = InChargingHandle ? InChargingHandle->GetRelativeLocation() : FVector::ZeroVector;
}

float UKineticCarbineComponent::Vary() const
{
	return 1.f + FMath::FRandRange(-RandomVariation, RandomVariation);
}

void UKineticCarbineComponent::StartReload()
{
	if (ReloadT > 0.f || Ammo >= MagSize)
	{
		return;
	}
	bReloadEmpty = Ammo == 0;
	ReloadDuration = bReloadEmpty ? ReloadEmptyTime : ReloadTime;
	ReloadT = ReloadDuration;
	ReloadEventsFired = 0;
}

void UKineticCarbineComponent::AddLookDelta(const FVector2D& Delta)
{
	if (FMath::IsFinite(Delta.X) && FMath::IsFinite(Delta.Y))
	{
		LookAccum += Delta;
	}
}

float UKineticCarbineComponent::GetCurrentSpreadDeg() const
{
	if (TimeSinceShot >= FirstShotIdle)
	{
		return 0.f;
	}
	return FMath::Lerp(HipSpreadDeg + BloomDeg, AdsSpreadDeg, AdsAlpha);
}

void UKineticCarbineComponent::TickReload(float Dt, FVector& OutPos, FVector& OutRot)
{
	if (ReloadT <= 0.f)
	{
		if (Magazine.IsValid())
		{
			Magazine->SetRelativeLocation(MagRest);
			Magazine->SetVisibility(true, true);
		}
		if (ChargingHandle.IsValid())
		{
			ChargingHandle->SetRelativeLocation(ChargingRest);
		}
		return;
	}

	const float P = 1.f - ReloadT / FMath::Max(ReloadDuration, 0.01f);
	const float End = bReloadEmpty ? 0.90f : 0.86f;

	// Gun: cant in, hold, cant back out.
	const float W = Smooth01(0.f, 0.14f, P) * (1.f - Smooth01(End, 1.f, P));
	OutPos += ReloadPoseOffset * W;
	OutRot += RotToVec(ReloadPoseRotation) * W;

	// Magazine: drops out, gone, new one rises from below, seats with a shove.
	FVector MagOffset = FVector::ZeroVector;
	bool bMagVisible = true;
	if (P >= 0.18f && P < 0.34f)
	{
		const float T = (P - 0.18f) / 0.16f;
		MagOffset = FVector(3.f * T, 0.f, -MagDropDistance * T * T);
	}
	else if (P >= 0.34f && P < 0.42f)
	{
		bMagVisible = false;
	}
	else if (P >= 0.42f && P < 0.58f)
	{
		const float T = Smooth01(0.42f, 0.58f, P);
		MagOffset = FMath::Lerp(FVector(-4.f, -3.f, -32.f), FVector(0.f, 0.f, -4.f), T);
	}
	else if (P >= 0.58f && P < 0.62f)
	{
		MagOffset = FVector(0.f, 0.f, -4.f * (1.f - (P - 0.58f) / 0.04f));
	}
	if (Magazine.IsValid())
	{
		Magazine->SetRelativeLocation(MagRest + MagOffset);
		Magazine->SetVisibility(bMagVisible, true);
	}

	// Charging handle on an empty reload: pull, then let it fly.
	float Pull = 0.f;
	if (bReloadEmpty)
	{
		if (P >= 0.70f && P < 0.78f) { Pull = Smooth01(0.70f, 0.78f, P); }
		else if (P >= 0.78f && P < 0.80f) { Pull = 1.f - (P - 0.78f) / 0.02f; }
	}
	if (ChargingHandle.IsValid())
	{
		ChargingHandle->SetRelativeLocation(ChargingRest + FVector(-ChargingPull * Pull, 0.f, 0.f));
	}

	// Physical beats: the springs react to the hands working the gun.
	if (ReloadEventsFired == 0 && P >= 0.18f)
	{
		++ReloadEventsFired;
		PosSpring.V += FVector(0.f, 0.f, -35.f) * Vary();
		RotSpring.V += FVector(-20.f, 0.f, 40.f) * Vary();
	}
	if (ReloadEventsFired == 1 && P >= 0.62f)
	{
		++ReloadEventsFired;
		PosSpring.V += FVector(10.f, 0.f, 80.f) * Vary();
		RotSpring.V += FVector(90.f, FMath::FRandRange(-20.f, 20.f), -30.f) * Vary();
	}
	if (bReloadEmpty && ReloadEventsFired == 2 && P >= 0.79f)
	{
		++ReloadEventsFired;
		PosSpring.V += FVector(-90.f, 10.f, 15.f) * Vary();
		RotSpring.V += FVector(-35.f, 25.f, 0.f) * Vary();
	}
}

void UKineticCarbineComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);
	const float Dt = FMath::Max(DeltaTime, 1e-4f);
	Clock += Dt;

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
	SlideFireT = FMath::Max(0.f, SlideFireT - Dt);

	// Reload timer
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
	const float AdsEase = FMath::SmoothStep(0.f, 1.f, AdsAlpha);
	const float Loose = FMath::Lerp(1.f, AdsSwayMult, AdsEase);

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
		MuzzleLight->SetIntensity(5000.f * FMath::FRandRange(0.7f, 1.2f));
	}

	// Look rate (degrees of input per second), smoothed a touch so single mouse packets do not jerk the gun.
	const FVector2D InstantRate = LookAccum / Dt;
	LookAccum = FVector2D::ZeroVector;
	LookRate = FMath::Lerp(LookRate, InstantRate, 1.f - FMath::Exp(-25.f * Dt));
	if (LookRate.ContainsNaN()) { LookRate = FVector2D::ZeroVector; }

	// Landing and jump: impulses scaled by how hard you hit.
	const float Vz = Motion.LocalVelocity.Z;
	if (Motion.bGround && !bWasGround)
	{
		const float Fall = FMath::Max(0.f, -PrevVz);
		const float K = FMath::Min(Fall * LandingKick, LandingKickMax) * Vary();
		PosSpring.V += FVector(0.f, FMath::FRandRange(-0.15f, 0.15f) * K, -K);
		RotSpring.V += FVector(-K * 0.6f, 0.f, FMath::FRandRange(-0.3f, 0.3f) * K);
	}
	else if (!Motion.bGround && bWasGround && Vz > 100.f)
	{
		PosSpring.V += FVector(0.f, 0.f, JumpKick * Vary());
		RotSpring.V += FVector(JumpKick * 0.5f, 0.f, 0.f);
	}
	bWasGround = Motion.bGround;
	PrevVz = Vz;

	// Spring targets ------------------------------------------------------------------------------
	const float RunSpeed = FMath::Max(Motion.RunSpeed, 1.f);
	const FVector V = Motion.LocalVelocity;

	FVector PosTarget = FVector::ZeroVector;
	FVector RotTarget = FVector::ZeroVector;

	// Movement lag: the gun trails where you are going.
	PosTarget.X = FMath::Clamp<double>(-V.X * MoveLag, -MoveLagMax, MoveLagMax);
	PosTarget.Y = FMath::Clamp<double>(-V.Y * MoveLag, -MoveLagMax, MoveLagMax);
	PosTarget.Z = FMath::Clamp<double>(-V.Z * MoveLag * 0.6f, -MoveLagMax, MoveLagMax);
	RotTarget.Z += FMath::Clamp<double>(V.Y / RunSpeed, -1.0, 1.0) * StrafeRollDeg;

	// Look sway: turning right drags the gun left and rolls it into the turn.
	const float SwayYaw = FMath::Clamp(-LookRate.X * SwayPerLookRate, -SwayMaxDeg, SwayMaxDeg);
	const float SwayPitch = FMath::Clamp(-LookRate.Y * SwayPerLookRate, -SwayMaxDeg, SwayMaxDeg);
	RotTarget += FVector(SwayPitch, SwayYaw, SwayYaw * SwayRollFromYaw);

	// Poses for the movement states.
	if (Motion.bSliding)
	{
		PosTarget += SlidePoseOffset;
		RotTarget.Z += SlideFireT > 0.f ? SlideFireCantDeg : SlideCantDeg;
	}
	if (Motion.bWallRun)
	{
		// Lean the gun away from the wall so it never clips into it.
		RotTarget.Z += -Motion.WallSide * WallRunTiltDeg;
		PosTarget.Y += -Motion.WallSide * WallRunShift;
	}
	if (Motion.bMantle)
	{
		PosTarget += MantlePoseOffset;
		RotTarget += RotToVec(MantlePoseRotation);
	}

	PosTarget *= Loose;
	RotTarget *= Loose;

	PosSpring.Step(PosTarget, PosStiffness, PosDamping, Dt);
	RotSpring.Step(RotTarget, RotStiffness, RotDamping, Dt);
	PosSpring.Heal(200.0);
	RotSpring.Heal(180.0);

	// Bob, locked to distance travelled on the ground so feet and gun agree at any speed.
	const float GroundSpeed = (Motion.bGround && !Motion.bSliding) ? FVector(V.X, V.Y, 0.f).Size() : 0.f;
	BobPhase = FMath::Fmod(BobPhase + GroundSpeed * Dt / FMath::Max(BobStride, 1.f) * 2.f * UE_PI, 2.f * UE_PI);
	BobWeight = FMath::Lerp(BobWeight, FMath::Clamp(GroundSpeed / RunSpeed, 0.f, 1.f), 1.f - FMath::Exp(-8.f * Dt));
	const float BobA = BobAmount * BobWeight * Loose;
	const FVector Bob(0.f, FMath::Sin(BobPhase) * BobA, FMath::Sin(2.f * BobPhase) * BobA * 0.5f);
	const FVector BobRot(0.f, 0.f, FMath::Sin(BobPhase) * BobRollDeg * BobWeight * Loose);

	// Breathing: slow noise, smaller when aimed.
	const float Br = BreathAmount * FMath::Lerp(1.f, 0.35f, AdsEase);
	const FVector Breath(0.f, FMath::PerlinNoise1D(Clock * 0.35f) * Br, FMath::PerlinNoise1D(Clock * 0.45f + 17.f) * Br);
	const FVector BreathRot(FMath::PerlinNoise1D(Clock * 0.3f + 5.f) * Br * 0.8f, FMath::PerlinNoise1D(Clock * 0.25f + 9.f) * Br * 0.8f, 0.f);

	// Pose ----------------------------------------------------------------------------------------
	// ADS target: put the sight eye point on the camera axis, EyeRelief in front of the eye.
	const FVector AdsPosition(EyeRelief - SightEyePoint.X, -SightEyePoint.Y, -SightEyePoint.Z);
	FVector Pos = FMath::Lerp(HipPosition, AdsPosition, AdsEase) + PosSpring.X + Bob + Breath;
	FVector Rot = FMath::Lerp(RotToVec(HipRotation), FVector::ZeroVector, AdsEase) + RotSpring.X + BobRot + BreathRot;
	TickReload(Dt, Pos, Rot);
	const float Lower = FMath::Max(LoweredAlpha, ThrowAlpha);
	if (Lower > 0.f)
	{
		const float LE = Lower * Lower * (3.f - 2.f * Lower);
		Pos += LoweredOffset * LE;
		Rot += LoweredRotation * LE;
	}

	if (Viewmodel.IsValid() && !Pos.ContainsNaN() && !Rot.ContainsNaN())
	{
		Viewmodel->SetRelativeLocationAndRotation(Pos, FRotator(Rot.X, Rot.Y, Rot.Z));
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
	UE_LOG(LogTemp, Verbose, TEXT("KINETIC: shot hit %s / %s at %.0f m"), bHit && Hit.GetActor() ? *Hit.GetActor()->GetName() : TEXT("nothing"),
		bHit && Hit.GetComponent() ? *Hit.GetComponent()->GetName() : TEXT("-"), (Impact - Start).Size() / 100.f);

	const FVector Muzzle = Viewmodel.IsValid()
		? Viewmodel->GetComponentTransform().TransformPosition(MuzzlePoint)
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
			if (HitActor->IsA<APawn>())
			{
				LastHitEnemy = HitActor;
				HitMarkerT = 0.15f;
			}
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
	if (Motion.bSliding)
	{
		SlideFireT = 0.35f;
	}

	// Viewmodel kick into the springs, with a little variation every shot.
	const float AdsMult = FMath::Lerp(1.f, AdsRecoilMult, AdsAlpha);
	PosSpring.V += FVector(-KickBack * Vary(), FMath::FRandRange(-KickSide, KickSide), KickUp * Vary()) * AdsMult;
	RotSpring.V += FVector(KickPitch * Vary(), FMath::FRandRange(-KickYaw, KickYaw), FMath::FRandRange(-KickRoll, KickRoll)) * AdsMult;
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
	R.Yaw = FRotator::NormalizeAxis(R.Yaw + Kick.X + FMath::FRandRange(-Jitter, Jitter));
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
