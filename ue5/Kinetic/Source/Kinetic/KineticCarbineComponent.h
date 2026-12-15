#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "KineticCarbineComponent.generated.h"

class UCameraComponent;
class UPointLightComponent;
class UPrimitiveComponent;
class USceneComponent;

/**
 * Hitscan carbine ported from the Godot gun (tuning.gd carbine values, meters x 100).
 * Full auto at 800 RPM, a 30 round mag, a fixed recoil pattern that kicks the camera (you pull
 * down to control it, like the CoD M4), hip spread with bloom, a perfect first shot after a
 * short pause, ADS that moves the gun and zooms, sway behind mouse turns, a spring kick per shot
 * and a simple dip for reloads.
 *
 * Hits draw a short tracer and a dark dot. Anything with the component tag "kinetic_target"
 * pops for a moment so the range feels alive. All visuals are debug draws until real assets land.
 */
UCLASS(ClassGroup = (Kinetic), meta = (BlueprintSpawnableComponent))
class KINETIC_API UKineticCarbineComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UKineticCarbineComponent();

	void Setup(UCameraComponent* InCamera, USceneComponent* InViewmodel, UPointLightComponent* InMuzzleLight);

	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	void SetTrigger(bool bDown) { bTriggerHeld = bDown; }
	void SetAiming(bool bDown) { bAimHeld = bDown; }
	void SetBlocked(bool bInBlocked) { bBlocked = bInBlocked; }
	void StartReload();
	void AddLookDelta(const FVector2D& Delta);

	float GetAdsAlpha() const { return AdsAlpha; }
	float GetFovPunch() const { return FovPunch; }
	int32 GetAmmo() const { return Ammo; }
	bool IsReloading() const { return ReloadT > 0.f; }
	float GetHitMarkerAlpha() const { return FMath::Clamp(HitMarkerT / 0.15f, 0.f, 1.f); }
	float GetCurrentSpreadDeg() const;

	// Damage and handling

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float RoundsPerMinute = 800.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float Damage = 25.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float Range = 20000.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	int32 MagSize = 30;

	/** Tactical reload, rounds still in the mag. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float ReloadTime = 2.f;

	/** Empty reload, ends with a bolt release. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float ReloadEmptyTime = 2.5f;

	/** Push applied to physics objects you shoot. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Carbine")
	float HitImpulse = 8000.f;

	// Aim down sights

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsTime = 0.16f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsFovMult = 0.8f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsRecoilMult = 0.55f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	float AdsSwayMult = 0.3f;

	/** Gun position relative to the camera at the hip (forward, right, up, cm). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	FVector HipPosition = FVector(42.f, 14.f, -16.f);

	/** Gun position when aiming. Godot ADS_VIEW_POS was 36 cm forward, 11.5 cm down; pushed out a little
	 *  so the 60 cm placeholder box clears the camera near plane. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|ADS")
	FVector AdsPosition = FVector(45.f, 0.f, -11.5f);

	// Spread

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipSpreadDeg = 1.2f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float AdsSpreadDeg = 0.1f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipBloomPerShotDeg = 0.35f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipBloomMaxDeg = 3.f;

	/** Seconds for full bloom to fall back to zero. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float HipBloomRecover = 0.25f;

	/** After this long without shooting, the next shot goes dead centre. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Spread")
	float FirstShotIdle = 0.3f;

	// Recoil

	/** Per shot camera kick in degrees: X is yaw (positive right), Y is pitch (positive up). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	TArray<FVector2D> RecoilPattern;

	/** After the pattern runs out it loops from this shot. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	int32 RecoilPatternLoopFrom = 8;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float RecoilResetTime = 0.3f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float RecoilJitterDeg = 0.05f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float ShotFovPunchDeg = 0.6f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Recoil")
	float ShotFovReturn = 0.08f;

	// Viewmodel motion

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float KickStiffness = 300.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float KickDamping = 25.f;

	/** Backward kick velocity per shot (cm/s). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float KickBack = 120.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float KickSide = 20.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float KickUp = 15.f;

	/** Gun drift in cm per unit of mouse movement. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float SwayPerLook = 0.06f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float SwayMax = 4.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float SwayReturn = 8.f;

	/** How far the gun drops during a reload (cm). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	FVector ReloadDip = FVector(4.f, 2.f, -12.f);

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	FRotator ReloadTilt = FRotator(-18.f, 10.f, 32.f);

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Viewmodel")
	float MuzzleFlashTime = 0.045f;

private:
	void FireOnce();
	void ApplyRecoil();
	void PopTarget(UPrimitiveComponent* Comp);

	TWeakObjectPtr<UCameraComponent> Camera;
	TWeakObjectPtr<USceneComponent> Viewmodel;
	TWeakObjectPtr<UPointLightComponent> MuzzleLight;

	bool bTriggerHeld = false;
	bool bAimHeld = false;
	bool bBlocked = false;

	int32 Ammo = 30;
	float ShotCooldown = 0.f;
	float ReloadT = 0.f;
	float ReloadDuration = 2.f;
	float AdsAlpha = 0.f;
	int32 ShotIndex = 0;
	float TimeSinceShot = 10.f;
	float BloomDeg = 0.f;
	float FovPunch = 0.f;
	float MuzzleT = 0.f;
	float HitMarkerT = 0.f;

	FVector SwayOffset = FVector::ZeroVector;
	FVector KickOffset = FVector::ZeroVector;
	FVector KickVelocity = FVector::ZeroVector;
};
