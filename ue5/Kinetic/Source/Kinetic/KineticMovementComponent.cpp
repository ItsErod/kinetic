#include "KineticMovementComponent.h"

UKineticMovementComponent::UKineticMovementComponent()
{
	// Godot GRAVITY is 32 m/s2. Unreal's default gravity is 980 cm/s2, so scale it.
	GravityScale = 3200.f / 980.f;
	// Godot JUMP_SPEED 7.8 m/s.
	JumpZVelocity = 780.f;
	// Godot runs by default (SPRINT_SPEED 9.4 m/s) and walks while Alt is held (WALK_SPEED 4.6 m/s).
	MaxWalkSpeed = 940.f;
	MaxWalkSpeedCrouched = 460.f;
	MaxAcceleration = 10000.f;
	// Air control and braking are handled by CalcVelocity below.
	AirControl = 1.f;
	BrakingDecelerationFalling = 0.f;
	FallingLateralFriction = 0.f;
	GetNavAgentPropertiesRef().bCanCrouch = true;
	bCanWalkOffLedgesWhenCrouching = true;
	// Godot CROUCH_HEIGHT 0.84 m, so half height 42 cm.
	SetCrouchedHalfHeight(42.f);
	MaxStepHeight = 35.f;
	SetWalkableFloorAngle(46.f);
}

void UKineticMovementComponent::Accelerate(FVector& Horizontal, const FVector& WishDir, float WishSpeed, float Accel, float DeltaTime)
{
	if (WishDir.IsNearlyZero())
	{
		return;
	}
	const float Current = FVector::DotProduct(Horizontal, WishDir);
	const float Add = WishSpeed - Current;
	if (Add <= 0.f)
	{
		return;
	}
	const float AccelSpeed = FMath::Min(Accel * DeltaTime * WishSpeed, Add);
	Horizontal += WishDir * AccelSpeed;
}

void UKineticMovementComponent::CalcVelocity(float DeltaTime, float Friction, bool bFluid, float BrakingDeceleration)
{
	if (!HasValidData() || HasAnimRootMotion() || DeltaTime < MIN_TICK_TIME)
	{
		return;
	}
	if (bExternalVelocity)
	{
		return;
	}
	if (bFluid)
	{
		Super::CalcVelocity(DeltaTime, Friction, bFluid, BrakingDeceleration);
		return;
	}

	FVector Horizontal(Velocity.X, Velocity.Y, 0.f);
	const FVector WishDir = Acceleration.GetSafeNormal2D();
	const float InputScale = FMath::Clamp<float>(Acceleration.Size2D() / FMath::Max(GetMaxAcceleration(), 1.f), 0.f, 1.f);
	const float WishSpeed = GetMaxSpeed() * InputScale;

	if (IsMovingOnGround())
	{
		const float Speed = Horizontal.Size();
		if (Speed > UE_KINDA_SMALL_NUMBER)
		{
			const float FrictionNow = QuakeGroundFriction * (bJumpQueued ? BhopFrictionScale : 1.f);
			const float Drop = Speed * FrictionNow * DeltaTime;
			Horizontal *= FMath::Max(Speed - Drop, 0.f) / Speed;
		}
		Accelerate(Horizontal, WishDir, WishSpeed, QuakeGroundAccel, DeltaTime);
	}
	else
	{
		Accelerate(Horizontal, WishDir, FMath::Min(WishSpeed, AirWishSpeedCap), QuakeAirAccel, DeltaTime);
	}

	Velocity.X = Horizontal.X;
	Velocity.Y = Horizontal.Y;
}
