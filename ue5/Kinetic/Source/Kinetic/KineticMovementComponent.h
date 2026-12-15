#pragma once

#include "CoreMinimal.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "KineticMovementComponent.generated.h"

/**
 * Quake style ground and air acceleration, ported from the Godot player.gd.
 * Ground: friction then accelerate toward the wish speed. Air: the wish speed is capped
 * low (1.5 m/s) so air strafing works and momentum stays locked.
 * Abilities (slide, wall run, mantle, vault) set bExternalVelocity so this class leaves
 * the horizontal velocity alone while they drive it.
 * All values are in Unreal units (cm and seconds). Godot meters were multiplied by 100.
 */
UCLASS()
class KINETIC_API UKineticMovementComponent : public UCharacterMovementComponent
{
	GENERATED_BODY()

public:
	UKineticMovementComponent();

	/** Ground acceleration (1/s). Godot GROUND_ACCEL. Higher reaches top speed faster. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Ground")
	float QuakeGroundAccel = 85.f;

	/** Ground friction (1/s). Godot GROUND_FRICTION. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Ground")
	float QuakeGroundFriction = 7.2f;

	/** Friction multiplier on the frame you land with a jump queued (bunny hop). Godot BHOP_FRICTION_SCALE. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Ground")
	float BhopFrictionScale = 0.08f;

	/** Air acceleration (1/s). Godot AIR_ACCEL. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Air")
	float QuakeAirAccel = 2.2f;

	/** Air wish speed cap (cm/s). Godot used 1.5 m/s. Low cap = locked momentum plus air strafing. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Air")
	float AirWishSpeedCap = 150.f;

	/** Set by the character while an ability drives velocity directly. */
	bool bExternalVelocity = false;

	/** Set by the character when a jump is buffered, so landing friction is scaled down. */
	bool bJumpQueued = false;

	virtual void CalcVelocity(float DeltaTime, float Friction, bool bFluid, float BrakingDeceleration) override;

private:
	static void Accelerate(FVector& Horizontal, const FVector& WishDir, float WishSpeed, float Accel, float DeltaTime);
};
