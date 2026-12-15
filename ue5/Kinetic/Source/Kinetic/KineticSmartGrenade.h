#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "KineticSmartGrenade.generated.h"

class UMaterialInstanceDynamic;
class UPointLightComponent;
class UProjectileMovementComponent;
class USphereComponent;
class UStaticMeshComponent;

/**
 * The smart grenade every contractor carries (design decisions 3 and 13). It is thrown on a normal arc; if the thrower
 * landed a shot on an enemy recently, it locks onto that enemy and, after a short arming delay, steers toward them with
 * limited thrust (it can be dodged around corners), then bursts on proximity. Without a lock it is a plain frag on a
 * fuse that starts at the first bounce. A blinking light shows the state: slow amber unlocked, fast red locked.
 *
 * The blast: falloff radial damage (kills within the inner radius, hurts out to the outer one), a physics push on
 * ragdolls, a light flash, a fireball and a short smoke plume built from soft translucent spheres.
 * Tunables in [/Script/Kinetic.KineticSmartGrenade] in Game.ini.
 */
UCLASS(Config = Game)
class KINETIC_API AKineticSmartGrenade : public AActor
{
	GENERATED_BODY()

public:
	AKineticSmartGrenade();

	/** Call right after spawning: sets the throw velocity and the enemy to home on (may be null). */
	void Launch(const FVector& Velocity, AActor* InTarget, AController* InInstigator);

	virtual void Tick(float DeltaSeconds) override;

	AActor* GetTarget() const { return Target.Get(); }
	bool HasExploded() const { return bExploded; }

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float ArmDelay = 0.3f;

	/** Steering thrust toward the target (cm/s^2) and the top speed while homing. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float HomingAccel = 4200.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float HomingMaxSpeed = 1900.f;

	/** Bursts when this close to the target (cm). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float ProximityRadius = 160.f;

	/** Gives up and bursts this long after the throw, locked or not (s). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float MaxLife = 4.f;

	/** Without a lock: fuse after the first bounce (s). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float BounceFuse = 1.6f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float Damage = 140.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float MinDamage = 12.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float InnerRadius = 250.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float OuterRadius = 650.f;

	/** Speed kick (cm/s at the centre, falling off to the edge) for loose physics bodies (ragdolls) in the blast. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Grenade")
	float BlastImpulse = 450.f;

private:
	UFUNCTION()
	void OnBounce(const FHitResult& Hit, const FVector& ImpactVelocity);

	void Explode();
	void SpawnFx();
	void TickFx(float Dt);
	FVector AimPoint() const;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<USphereComponent> Collision;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UStaticMeshComponent> Body;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UStaticMeshComponent> Band;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UPointLightComponent> Blink;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UProjectileMovementComponent> Move;

	TWeakObjectPtr<AActor> Target;
	TWeakObjectPtr<AController> Thrower;
	float Age = 0.f;
	float FuseLeft = -1.f;
	bool bExploded = false;

	// Blast effect
	struct FPuff
	{
		UStaticMeshComponent* Mesh = nullptr;  // kept alive by PuffMeshes
		UMaterialInstanceDynamic* Mat = nullptr;
		FVector Velocity;
		float Size0;
		float Size1;
		float Life;
		float Delay;
		float Opacity;
		bool bFire;
	};
	TArray<FPuff> Puffs;

	UPROPERTY(Transient)
	TArray<TObjectPtr<UStaticMeshComponent>> PuffMeshes;

	UPROPERTY(Transient)
	TObjectPtr<UPointLightComponent> Flash;

	float FxT = 0.f;
};
