#pragma once

#include "CoreMinimal.h"
#include "Animation/AnimInstance.h"
#include "Animation/AnimInstanceProxy.h"
#include "KineticSoldierAnim.generated.h"

class UAnimSequenceBase;

/** Everything the worker thread needs to build one soldier pose. */
struct FKineticSoldierPose
{
	float IdleTime = 0.f;
	float JogTime = 0.f;
	float JogWeight = 0.f;
	/** Body roll (deg, + leans to the soldier's right) and pitch (deg, + leans forward). */
	float Roll = 0.f;
	float Pitch = 0.f;
	float WallRun = 0.f;
	float Slide = 0.f;
	/** Spine flinch from hits (deg): X pitch back, Y roll right, Z twist right. */
	FVector Flinch = FVector::ZeroVector;
	/** Pelvis drop from landings (cm). */
	float Dip = 0.f;
};

USTRUCT()
struct FKineticSoldierAnimProxy : public FAnimInstanceProxy
{
	GENERATED_BODY()

	FKineticSoldierAnimProxy() {}
	FKineticSoldierAnimProxy(UAnimInstance* InAnimInstance) : FAnimInstanceProxy(InAnimInstance) {}

	virtual void PreUpdate(UAnimInstance* InAnimInstance, float DeltaSeconds) override;
	virtual bool Evaluate(FPoseContext& Output) override;

	UAnimSequenceBase* Idle = nullptr;
	UAnimSequenceBase* Jog = nullptr;
	FKineticSoldierPose Pose;
	float SlideDrop = 62.f;
};

/**
 * Native animation for the KINETIC contractors (no Animation Blueprint). The mannequin rifle idle and jog are blended
 * by real ground speed, then procedural layers driven by springs go on top: the wall run lean (body tilted away from the
 * wall, faster stride), the slide (lead leg out, trail leg folded under, torso back, hips dropped), leaning into turns,
 * a landing dip and spine flinches from hits. Small random variation per soldier keeps a squad from moving in lockstep.
 */
UCLASS(Transient, NotBlueprintable)
class KINETIC_API UKineticSoldierAnim : public UAnimInstance
{
	GENERATED_BODY()

public:
	UPROPERTY(Transient)
	TObjectPtr<UAnimSequenceBase> Idle;

	UPROPERTY(Transient)
	TObjectPtr<UAnimSequenceBase> Jog;

	// Inputs, set by the soldier every tick.
	float Speed = 0.f;          // cm/s over the ground
	float YawRate = 0.f;        // deg/s
	float WallRunTarget = 0.f;  // 0 or 1
	float WallSide = 1.f;       // +1 wall on the soldier's right, -1 on the left
	float SlideTarget = 0.f;    // 0 or 1

	/** A hit from a direction in the soldier's space (X forward, Y right). */
	void AddFlinch(const FVector& LocalShotDir, float Strength);
	void AddLanding(float FallSpeed);

	// Tuning (copied from the soldier's config values).
	float JogClipSpeed = 400.f;
	float WallRunRollDeg = 22.f;
	float WallRunStrideRate = 1.35f;
	float TurnLeanPerDegPerSec = 0.012f;
	float SlideDrop = 62.f;
	float FlinchDeg = 14.f;
	float Variation = 0.15f;

	/** Advances clips and springs; called on the game thread by the proxy. */
	void StepPose(float Dt);
	const FKineticSoldierPose& GetPose() const { return Pose; }

protected:
	virtual FAnimInstanceProxy* CreateAnimInstanceProxy() override;
	virtual void NativeInitializeAnimation() override;

private:
	FKineticSoldierPose Pose;
	float Personal = 1.f;
	float WallRunA = 0.f, SlideA = 0.f;
	float RollX = 0.f, RollV = 0.f;
	float PitchX = 0.f, PitchV = 0.f;
	float DipX = 0.f, DipV = 0.f;
	FVector FlinchX = FVector::ZeroVector, FlinchV = FVector::ZeroVector;
};
