#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "KineticCarbineComponent.generated.h"

class UCameraComponent;
class UPointLightComponent;
class UPrimitiveComponent;
class USceneComponent;

/** What the owner tells the viewmodel about its body each frame. Velocity is in camera space (X forward, Y right). */
struct FKineticViewmodelMotion
{
	FVector LocalVelocity = FVector::ZeroVector;
	bool bGround = true;
	bool bSliding = false;
	bool bWallRun = false;
	/** +1 when the wall is on the right, -1 on the left. */
	float WallSide = 0.f;
	bool bMantle = false;
	/** Full run speed, used to scale bob and lag. */
	float RunSpeed = 900.f;
};

/** Spring-damper on a 3D value, substepped so long frames stay stable. */
struct FKineticSpring
{
	FVector X = FVector::ZeroVector;
	FVector V = FVector::ZeroVector;

	void Step(const FVector& Target, float Stiffness, float Damping, float Dt);
	void Heal(double Limit);
};

/**
 * Hitscan K7 carbine ported from the Godot gun (tuning.gd carbine values, meters x 100), with a physics driven viewmodel.
 *
 * Full auto at 800 RPM, a 30 round mag, a fixed recoil pattern that kicks the camera, hip spread with bloom, a perfect
 * first shot after a short pause.
 *
 * The viewmodel is moved by two spring-dampers (position and rotation). Shots, landings and jumps add velocity to the
 * springs; look rate, strafe speed, wall runs and slides move the springs' targets; a figure eight bob is locked to
 * distance travelled; ADS lines the sight eye point up with the camera; reloads follow keyframed gun, magazine and
 * charging handle tracks with spring impulses at the mag out, mag seat and rack. Every kick gets a little random
 * variation so no two shots or landings look the same.
 *
 * Tuning: every value below is a Config property. Change them live in a Blueprint child, or for the whole game in
 * Config/DefaultGame.ini under [/Script/Kinetic.KineticCarbineComponent] (no rebuild needed, restart the game).
 */
UCLASS(Config = Game, ClassGroup = (Kinetic), meta = (BlueprintSpawnableComponent))
class KINETIC_API UKineticCarbineComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UKineticCarbineComponent();

	void Setup(UCameraComponent* InCamera, USceneComponent* InViewmodel, UPointLightComponent* InMuzzleLight);

	/** Optional moving parts of the real gun model, children of the viewmodel. */
	void SetParts(USceneComponent* InMagazine, USceneComponent* InChargingHandle);

	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	void SetTrigger(bool bDown) { bTriggerHeld = bDown; }
	void SetAiming(bool bDown) { bAimHeld = bDown; }
	void SetBlocked(bool bInBlocked) { bBlocked = bInBlocked; }
	void SetMotion(const FKineticViewmodelMotion& InMotion) { Motion = InMotion; }
	/** 0 held, 1 dropped out of the way (wrist tablet up). */
	void SetLowered(float Alpha) { LoweredAlpha = FMath::Clamp(Alpha, 0.f, 1.f); }
	/** Drops the gun out of the way for a grenade throw (0..1), on top of SetLowered. */
	void SetThrowLower(float Alpha) { ThrowAlpha = FMath::Clamp(Alpha, 0.f, 1.f); }
	void StartReload();
	void AddLookDelta(const FVector2D& Delta);

	float GetAdsAlpha() const { return AdsAlpha; }
	float GetFovPunch() const { return FovPunch; }
	int32 GetAmmo() const { return Ammo; }
	bool IsReloading() const { return ReloadT > 0.f; }
	float GetHitMarkerAlpha() const { return FMath::Clamp(HitMarkerT / 0.15f, 0.f, 1.f); }
	float GetCurrentSpreadDeg() const;
	/** The actor this gun last hit with a shot, for the smart grenade (design decision 13). */
	AActor* GetLastHitEnemy() const { return LastHitEnemy.Get(); }

	// Damage and handling

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float RoundsPerMinute = 800.f;

	/** Medium time to kill: 25 per hit against 100 health is 4 hits (design decision 4). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float Damage = 25.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float Range = 20000.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	int32 MagSize = 30;

	/** Tactical reload, rounds still in the mag. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float ReloadTime = 2.f;

	/** Empty reload, ends with a pull on the charging handle. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float ReloadEmptyTime = 2.5f;

	/** Push applied to physics objects you shoot. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float HitImpulse = 8000.f;

	/** Muzzle tip in gun space (forward, right, up, cm). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	FVector MuzzlePoint = FVector(50.3f, 0.f, 0.f);

	// Aim down sights

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsTime = 0.18f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsFovMult = 0.8f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsRecoilMult = 0.55f;

	/** How much of the sway, bob and lag is left when fully aimed. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsSwayMult = 0.2f;

	/** Gun position relative to the camera at the hip (forward, right, up, cm). The gun origin is the magwell on the bore. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	FVector HipPosition = FVector(21.f, 10.f, -12.5f);

	/** Offset and rotation (pitch, yaw, roll deg) of the K7 when lowered for the wrist tablet. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	FVector LoweredOffset = FVector(-6.f, 9.f, -24.f);

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	FVector LoweredRotation = FVector(-38.f, 18.f, 28.f);

	/** Gun rotation at the hip: a slight cant reads better than a gun pointing dead ahead. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	FRotator HipRotation = FRotator(1.5f, -2.f, -4.f);

	/** The sight's eye point in gun space. ADS puts this point on the camera axis. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	FVector SightEyePoint = FVector(0.8f, 0.f, 7.05f);

	/** Distance from the camera to the sight eye point when aimed (cm). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float EyeRelief = 21.f;

	// Spread

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipSpreadDeg = 1.2f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float AdsSpreadDeg = 0.1f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipBloomPerShotDeg = 0.35f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipBloomMaxDeg = 3.f;

	/** Seconds for full bloom to fall back to zero. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipBloomRecover = 0.25f;

	/** After this long without shooting, the next shot goes dead centre. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float FirstShotIdle = 0.3f;

	// Recoil (camera)

	/** Per shot camera kick in degrees: X is yaw (positive right), Y is pitch (positive up). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	TArray<FVector2D> RecoilPattern;

	/** After the pattern runs out it loops from this shot. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	int32 RecoilPatternLoopFrom = 8;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float RecoilResetTime = 0.3f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float RecoilJitterDeg = 0.05f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float ShotFovPunchDeg = 0.6f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float ShotFovReturn = 0.08f;

	// Springs

	/** Position spring: higher stiffness snaps back faster, damping below 2*sqrt(stiffness) overshoots. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Springs")
	float PosStiffness = 260.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Springs")
	float PosDamping = 22.f;

	/** Rotation spring, in degrees. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Springs")
	float RotStiffness = 200.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Springs")
	float RotDamping = 18.f;

	/** Random spread on every kick, landing and bob amplitude (0.15 = plus or minus 15 percent). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Springs")
	float RandomVariation = 0.15f;

	// Shot kick (viewmodel)

	/** Backward kick velocity per shot (cm/s). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Kick")
	float KickBack = 110.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Kick")
	float KickSide = 14.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Kick")
	float KickUp = 12.f;

	/** Muzzle rise per shot (deg/s into the rotation spring). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Kick")
	float KickPitch = 90.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Kick")
	float KickYaw = 30.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Kick")
	float KickRoll = 45.f;

	// Sway, lag and bob

	/** Gun rotation lag in degrees per degree per second of turning. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Sway")
	float SwayPerLookRate = 0.03f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Sway")
	float SwayMaxDeg = 6.f;

	/** Gun roll while turning, as a fraction of the yaw sway. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Sway")
	float SwayRollFromYaw = 0.6f;

	/** Gun trails your movement: cm of offset per cm/s of velocity. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Sway")
	float MoveLag = 0.0035f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Sway")
	float MoveLagMax = 4.f;

	/** Roll in degrees at full strafe speed. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Sway")
	float StrafeRollDeg = 5.f;

	/** Distance travelled per full bob cycle (two steps, cm). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Bob")
	float BobStride = 280.f;

	/** Bob size at full run speed (cm sideways, half that up and down). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Bob")
	float BobAmount = 1.1f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Bob")
	float BobRollDeg = 1.2f;

	/** Idle breathing drift (cm), slow noise so the gun never sits dead still. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Bob")
	float BreathAmount = 0.25f;

	/** Landing dip velocity per cm/s of fall speed. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Landing")
	float LandingKick = 0.09f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Landing")
	float LandingKickMax = 140.f;

	/** Upward kick when you leave the ground with a jump (cm/s). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Landing")
	float JumpKick = 45.f;

	// Movement poses

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Poses")
	FVector SlidePoseOffset = FVector(-2.f, -2.f, -2.f);

	/** Cant while sliding; firing mid slide cants it further. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Poses")
	float SlideCantDeg = -14.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Poses")
	float SlideFireCantDeg = -30.f;

	/** Tilt away from the wall during a wall run (deg) and shift away from it (cm). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Poses")
	float WallRunTiltDeg = 12.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Poses")
	float WallRunShift = 2.5f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Poses")
	FVector MantlePoseOffset = FVector(-6.f, 2.f, -14.f);

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Poses")
	FRotator MantlePoseRotation = FRotator(-35.f, 10.f, 25.f);

	// Reload animation

	/** Gun pose at the height of the reload (cant to show the magwell). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Reload")
	FVector ReloadPoseOffset = FVector(-4.f, -7.f, 3.f);

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Reload")
	FRotator ReloadPoseRotation = FRotator(14.f, -8.f, 40.f);

	/** How far the magazine falls away before it disappears (cm). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Reload")
	float MagDropDistance = 40.f;

	/** Charging handle travel on an empty reload (cm). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel|Reload")
	float ChargingPull = 6.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float MuzzleFlashTime = 0.045f;

private:
	void FireOnce();
	void ApplyRecoil();
	void PopTarget(UPrimitiveComponent* Comp);
	float Vary() const;
	void TickReload(float Dt, FVector& OutPos, FVector& OutRot);

	TWeakObjectPtr<UCameraComponent> Camera;
	TWeakObjectPtr<USceneComponent> Viewmodel;
	TWeakObjectPtr<UPointLightComponent> MuzzleLight;
	TWeakObjectPtr<USceneComponent> Magazine;
	TWeakObjectPtr<USceneComponent> ChargingHandle;
	FVector MagRest = FVector::ZeroVector;
	FVector ChargingRest = FVector::ZeroVector;

	FKineticViewmodelMotion Motion;
	bool bWasGround = true;
	float PrevVz = 0.f;

	bool bTriggerHeld = false;
	bool bAimHeld = false;
	bool bBlocked = false;

	int32 Ammo = 30;
	float ShotCooldown = 0.f;
	float ReloadT = 0.f;
	float ReloadDuration = 2.f;
	bool bReloadEmpty = false;
	int32 ReloadEventsFired = 0;
	float LoweredAlpha = 0.f;
	float ThrowAlpha = 0.f;
	float AdsAlpha = 0.f;
	int32 ShotIndex = 0;
	float TimeSinceShot = 10.f;
	float BloomDeg = 0.f;
	float FovPunch = 0.f;
	float MuzzleT = 0.f;
	float HitMarkerT = 0.f;
	TWeakObjectPtr<AActor> LastHitEnemy;

	FVector2D LookAccum = FVector2D::ZeroVector;
	FVector2D LookRate = FVector2D::ZeroVector;
	float BobPhase = 0.f;
	float BobWeight = 0.f;
	float Clock = 0.f;
	float SlideFireT = 0.f;

	FKineticSpring PosSpring;
	FKineticSpring RotSpring;
};
