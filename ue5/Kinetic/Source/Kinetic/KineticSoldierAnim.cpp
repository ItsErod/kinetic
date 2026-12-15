#include "KineticSoldierAnim.h"

#include "Animation/AnimSequenceBase.h"
#include "Animation/AnimationPoseData.h"
#include "BonePose.h"

namespace
{
	// Mannequin mesh space: +Y forward, +X the soldier's left, +Z up.
	const FVector MeshLeft(1.f, 0.f, 0.f);
	const FVector MeshForward(0.f, 1.f, 0.f);
	const FVector MeshUp(0.f, 0.f, 1.f);

	template <typename T>
	void Spring(T& X, T& V, float Target, float K, float D, float Dt)
	{
		V += ((Target - X) * K - V * D) * Dt;
		X += V * Dt;
	}

	FCompactPoseBoneIndex FindBone(const FCompactPose& P, FName Name)
	{
		const FBoneContainer& BC = P.GetBoneContainer();
		const int32 MeshIndex = BC.GetPoseBoneIndexForBoneName(Name);
		if (MeshIndex == INDEX_NONE)
		{
			return FCompactPoseBoneIndex(INDEX_NONE);
		}
		return BC.MakeCompactPoseIndex(FMeshPoseBoneIndex(MeshIndex));
	}

	/** Rotates a bone by R given in mesh space, keeping its parent where it is. */
	void RotateMesh(FCompactPose& P, FName Name, const FQuat& R)
	{
		const FCompactPoseBoneIndex I = FindBone(P, Name);
		if (!I.IsValid() || R.Equals(FQuat::Identity, 1e-5f))
		{
			return;
		}
		FQuat ParentQ = FQuat::Identity;
		for (FCompactPoseBoneIndex Par = P.GetParentBoneIndex(I); Par.IsValid(); Par = P.GetParentBoneIndex(Par))
		{
			ParentQ = P[Par].GetRotation() * ParentQ;
		}
		P[I].SetRotation((ParentQ.Inverse() * R * ParentQ * P[I].GetRotation()).GetNormalized());
	}

	FQuat AxisDeg(const FVector& Axis, float Deg)
	{
		return FQuat(Axis, FMath::DegreesToRadians(Deg));
	}

	// Leaning: + pitch leans forward (rotation about the left axis, negative tips the head forward), + roll to the right.
	FQuat Lean(float PitchDeg, float RollDeg, float YawDeg = 0.f)
	{
		return AxisDeg(MeshUp, -YawDeg) * AxisDeg(MeshForward, -RollDeg) * AxisDeg(MeshLeft, -PitchDeg);
	}
}

// Game thread ---------------------------------------------------------------------------------------

FAnimInstanceProxy* UKineticSoldierAnim::CreateAnimInstanceProxy()
{
	return new FKineticSoldierAnimProxy(this);
}

void UKineticSoldierAnim::NativeInitializeAnimation()
{
	Super::NativeInitializeAnimation();
	Personal = 1.f + FMath::FRandRange(-Variation, Variation);
	Pose.IdleTime = FMath::FRand() * 3.f;
	Pose.JogTime = FMath::FRand() * 3.f;
}

void UKineticSoldierAnim::AddFlinch(const FVector& LocalShotDir, float Strength)
{
	// A shot from the front snaps the chest back, from the side rolls it away, with a little twist.
	const FVector D = LocalShotDir.GetSafeNormal();
	const float S = FlinchDeg * Strength * (1.f + FMath::FRandRange(-Variation, Variation));
	FlinchV += FVector(D.X * 1.f, D.Y * 0.8f, FMath::FRandRange(-0.4f, 0.4f)) * S * 14.f;
}

void UKineticSoldierAnim::AddLanding(float FallSpeed)
{
	DipV += FMath::Min(FallSpeed * 0.06f, 60.f);
}

void UKineticSoldierAnim::StepPose(float Dt)
{
	if (Dt <= 0.f)
	{
		return;
	}
	// Smooth the state switches a touch; the springs below do the rest.
	WallRunA = FMath::FInterpTo(WallRunA, WallRunTarget, Dt, 10.f);
	SlideA = FMath::FInterpTo(SlideA, SlideTarget, Dt, SlideTarget > SlideA ? 14.f : 6.f);

	// Clip clocks: the jog plays at the real speed (faster on the wall), the idle at a personal pace.
	const float Rate = FMath::Clamp(Speed / FMath::Max(JogClipSpeed, 1.f), 0.6f, 1.6f) * FMath::Lerp(1.f, WallRunStrideRate, WallRunA);
	Pose.JogTime += Dt * Rate * (1.f - SlideA * 0.9f);
	Pose.IdleTime += Dt * Personal;
	if (Jog && Jog->GetPlayLength() > 0.f) { Pose.JogTime = FMath::Fmod(Pose.JogTime, Jog->GetPlayLength()); }
	if (Idle && Idle->GetPlayLength() > 0.f) { Pose.IdleTime = FMath::Fmod(Pose.IdleTime, Idle->GetPlayLength()); }
	const float JogTarget = FMath::Clamp((Speed - 40.f) / 160.f, 0.f, 1.f);
	Pose.JogWeight = FMath::FInterpTo(Pose.JogWeight, FMath::Max(JogTarget, WallRunA), Dt, 8.f);

	// Lean: into turns while moving, away from the wall on a wall run, forward when fast.
	const float TurnRoll = FMath::Clamp(YawRate * TurnLeanPerDegPerSec * FMath::Clamp(Speed / 400.f, 0.f, 1.5f), -14.f, 14.f);
	const float RollTarget = TurnRoll * (1.f - WallRunA) - WallSide * WallRunRollDeg * WallRunA * Personal;
	const float PitchTarget = FMath::Clamp(Speed / 600.f, 0.f, 1.f) * 6.f * (1.f - SlideA) + WallRunA * 6.f;
	Spring(RollX, RollV, RollTarget, 90.f, 13.f, Dt);
	Spring(PitchX, PitchV, PitchTarget, 90.f, 13.f, Dt);
	Spring(DipX, DipV, 0.f, 160.f, 15.f, Dt);
	Spring(FlinchX.X, FlinchV.X, 0.f, 170.f, 11.f, Dt);
	Spring(FlinchX.Y, FlinchV.Y, 0.f, 170.f, 11.f, Dt);
	Spring(FlinchX.Z, FlinchV.Z, 0.f, 170.f, 11.f, Dt);

	Pose.Roll = RollX;
	Pose.Pitch = PitchX;
	Pose.WallRun = WallRunA;
	Pose.Slide = SlideA;
	Pose.Flinch = FlinchX;
	Pose.Dip = FMath::Max(DipX, 0.f);
}

// Proxy -------------------------------------------------------------------------------------------------

void FKineticSoldierAnimProxy::PreUpdate(UAnimInstance* InAnimInstance, float DeltaSeconds)
{
	FAnimInstanceProxy::PreUpdate(InAnimInstance, DeltaSeconds);
	if (UKineticSoldierAnim* A = Cast<UKineticSoldierAnim>(InAnimInstance))
	{
		A->StepPose(DeltaSeconds);
		Pose = A->GetPose();
		Idle = A->Idle;
		Jog = A->Jog;
		SlideDrop = A->SlideDrop;
	}
}

bool FKineticSoldierAnimProxy::Evaluate(FPoseContext& Output)
{
	if (!Idle)
	{
		Output.ResetToRefPose();
		return true;
	}
	{
		FAnimationPoseData Data(Output);
		Idle->GetAnimationPose(Data, FAnimExtractContext((double)Pose.IdleTime, false));
	}
	if (Jog && Pose.JogWeight > 0.001f)
	{
		FPoseContext J(Output);
		FAnimationPoseData Data(J);
		Jog->GetAnimationPose(Data, FAnimExtractContext((double)Pose.JogTime, false));
		for (const FCompactPoseBoneIndex I : Output.Pose.ForEachBoneIndex())
		{
			Output.Pose[I].BlendWith(J.Pose[I], Pose.JogWeight);
		}
	}
	Output.Pose.NormalizeRotations();
	FCompactPose& P = Output.Pose;

	const float S = Pose.Slide;
	const float D = Pose.Dip;

	// Whole body: lean from the springs, the slide's lay back, the landing dip.
	const FCompactPoseBoneIndex Pelvis = FindBone(P, TEXT("pelvis"));
	if (Pelvis.IsValid())
	{
		P[Pelvis].AddToTranslation(FVector(0.f, 0.f, -(SlideDrop * S + D)));
	}
	RotateMesh(P, TEXT("pelvis"), Lean(Pose.Pitch - 28.f * S, Pose.Roll));

	// Slide legs: lead leg (left) out in front, trail leg (right) folded under with the shin flat.
	if (S > 0.001f)
	{
		RotateMesh(P, TEXT("thigh_l"), AxisDeg(MeshLeft, 62.f * S));
		RotateMesh(P, TEXT("calf_l"), AxisDeg(MeshLeft, -12.f * S));
		RotateMesh(P, TEXT("foot_l"), AxisDeg(MeshLeft, 25.f * S));
		RotateMesh(P, TEXT("thigh_r"), AxisDeg(MeshLeft, 40.f * S) * AxisDeg(MeshForward, -10.f * S));
		RotateMesh(P, TEXT("calf_r"), AxisDeg(MeshLeft, -115.f * S));
		// Torso comes back up toward vertical so the rifle stays on target.
		RotateMesh(P, TEXT("spine_01"), Lean(12.f * S, 0.f));
		RotateMesh(P, TEXT("spine_03"), Lean(8.f * S, 0.f));
	}
	// Landing: knees take it.
	if (D > 0.1f)
	{
		const float K = FMath::Min(D * 0.9f, 35.f);
		RotateMesh(P, TEXT("thigh_l"), AxisDeg(MeshLeft, K));
		RotateMesh(P, TEXT("thigh_r"), AxisDeg(MeshLeft, K));
		RotateMesh(P, TEXT("calf_l"), AxisDeg(MeshLeft, -2.f * K));
		RotateMesh(P, TEXT("calf_r"), AxisDeg(MeshLeft, -2.f * K));
	}
	// Wall run: legs reach toward the wall, the head stays level-ish.
	if (Pose.WallRun > 0.001f)
	{
		const float Side = Pose.Roll < 0.f ? 1.f : -1.f;  // wall on the right when leaning left
		RotateMesh(P, TEXT("thigh_l"), AxisDeg(MeshForward, -Side * 10.f * Pose.WallRun));
		RotateMesh(P, TEXT("thigh_r"), AxisDeg(MeshForward, -Side * 10.f * Pose.WallRun));
		RotateMesh(P, TEXT("neck_01"), Lean(0.f, -Pose.Roll * 0.6f));
	}
	// Hit flinch through the spine, more at the top.
	if (!Pose.Flinch.IsNearlyZero(0.05f))
	{
		const FVector F = Pose.Flinch;
		RotateMesh(P, TEXT("spine_02"), Lean(-F.X * 0.4f, F.Y * 0.4f, F.Z * 0.4f));
		RotateMesh(P, TEXT("spine_04"), Lean(-F.X * 0.6f, F.Y * 0.6f, F.Z * 0.6f));
		RotateMesh(P, TEXT("head"), Lean(-F.X * 0.5f, F.Y * 0.3f, 0.f));
	}
	return true;
}
