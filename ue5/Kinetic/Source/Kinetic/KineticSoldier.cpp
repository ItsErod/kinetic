#include "KineticSoldier.h"

#include "KineticTablet.h"

#include "Animation/AnimSequenceBase.h"
#include "Components/CapsuleComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/DamageEvents.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Materials/MaterialInstanceDynamic.h"

namespace
{
	template <typename T>
	T* LoadQuiet(const TCHAR* Path)
	{
		return LoadObject<T>(nullptr, Path, nullptr, LOAD_NoWarn | LOAD_Quiet);
	}

	FLinearColor TeamColor(EKineticTeam Team)
	{
		// Saturated, matte bands that read at range (no glow, design decision 3).
		return Team == EKineticTeam::Kestrel ? FLinearColor(0.62f, 0.025f, 0.02f) : FLinearColor(0.025f, 0.11f, 0.62f);
	}
}

AKineticSoldier::AKineticSoldier()
{
	PrimaryActorTick.bCanEverTick = true;
	GetCapsuleComponent()->InitCapsuleSize(34.f, 90.f);
	// Shots go through the capsule and hit the physics bodies, so we know which limb was struck.
	GetCapsuleComponent()->SetCollisionResponseToChannel(ECC_Visibility, ECR_Ignore);
	GetCapsuleComponent()->SetCollisionResponseToChannel(ECC_Camera, ECR_Ignore);

	USkeletalMeshComponent* M = GetMesh();
	M->SetRelativeLocationAndRotation(FVector(0.f, 0.f, -90.f), FRotator(0.f, -90.f, 0.f));
	M->SetCollisionObjectType(ECC_PhysicsBody);
	M->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
	M->SetCollisionResponseToAllChannels(ECR_Ignore);
	M->SetCollisionResponseToChannel(ECC_Visibility, ECR_Block);
	M->SetCollisionResponseToChannel(ECC_WorldStatic, ECR_Block);
	M->SetCollisionResponseToChannel(ECC_WorldDynamic, ECR_Block);
	M->SetGenerateOverlapEvents(false);
	M->VisibilityBasedAnimTickOption = EVisibilityBasedAnimTickOption::AlwaysTickPoseAndRefreshBones;

	bUseControllerRotationYaw = false;
	GetCharacterMovement()->bOrientRotationToMovement = false;
	GetCharacterMovement()->MaxWalkSpeed = PatrolSpeed;
	AutoPossessAI = EAutoPossessAI::Disabled;
}

void AKineticSoldier::BeginPlay()
{
	Super::BeginPlay();
	Health = MaxHealth;
	SpawnLocation = GetActorLocation();
	SpawnRotation = GetActorRotation();
	PatrolPhase = FMath::FRand() * 2.f * UE_PI;
	LoadArt();
	MeshRelative = GetMesh()->GetRelativeTransform();
	ApplyTeamColor();
	UpdateAnimation();
}

void AKineticSoldier::LoadArt()
{
	USkeletalMeshComponent* M = GetMesh();
	USkeletalMesh* Body = LoadQuiet<USkeletalMesh>(TEXT("/Game/Generated/Characters/Soldier/SKM_Soldier.SKM_Soldier"));
	if (!Body)
	{
		Body = LoadQuiet<USkeletalMesh>(TEXT("/Game/Characters/Mannequins/Meshes/SKM_Manny_Simple.SKM_Manny_Simple"));
		UE_LOG(LogTemp, Warning, TEXT("KINETIC: soldier kit not built, using the plain mannequin. Run Tools/build-art.ps1."));
	}
	if (Body)
	{
		M->SetSkeletalMesh(Body);
	}
	IdleAnim = LoadQuiet<UAnimSequenceBase>(TEXT("/Game/Characters/Mannequins/Anims/Rifle/MF_Rifle_Idle_ADS.MF_Rifle_Idle_ADS"));
	JogAnim = LoadQuiet<UAnimSequenceBase>(TEXT("/Game/Characters/Mannequins/Anims/Rifle/Jog/MF_Rifle_Jog_Fwd.MF_Rifle_Jog_Fwd"));

	// K7 in the right hand. The parts share one origin (bore at the magwell).
	static const TCHAR* Parts[] = {
		TEXT("k7_upper"), TEXT("k7_lower"), TEXT("k7_grip"), TEXT("k7_stock"), TEXT("k7_handguard"), TEXT("k7_rail"),
		TEXT("k7_barrel"), TEXT("k7_magazine"), TEXT("k7_sight"), TEXT("k7_charging"),
	};
	for (const TCHAR* Name : Parts)
	{
		const FString Path = FString::Printf(TEXT("/Game/Generated/Weapons/K7/k7_carbine/StaticMeshes/%s.%s"), Name, Name);
		UStaticMesh* PartMesh = LoadQuiet<UStaticMesh>(*Path);
		if (!PartMesh)
		{
			continue;
		}
		UStaticMeshComponent* C = NewObject<UStaticMeshComponent>(this);
		C->SetStaticMesh(PartMesh);
		C->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		C->SetupAttachment(M, TEXT("hand_r"));
		C->RegisterComponent();
		C->SetVisibility(false);   // shown once AlignGun has placed it in the hand
		GunParts.Add(C);
	}
}

void AKineticSoldier::AlignGun()
{
	// Put the grip between the wrist and the knuckles, muzzle along where the soldier faces, then keep it on the hand.
	// Done on a live frame of the rifle pose so it fits whatever axes the hand bone has.
	USkeletalMeshComponent* M = GetMesh();
	if (M->GetBoneIndex(TEXT("hand_r")) == INDEX_NONE)
	{
		return;
	}
	bGunAligned = true;
	const FVector Wrist = M->GetBoneLocation(TEXT("hand_r"));
	const FVector Knuckle = M->GetBoneIndex(TEXT("middle_01_r")) != INDEX_NONE ? M->GetBoneLocation(TEXT("middle_01_r")) : Wrist;
	const FVector Palm = FMath::Lerp(Wrist, Knuckle, 0.55f);
	const FRotator GunRot(GunPitch, GetActorRotation().Yaw, 0.f);
	// Grip point in gun space (forward, right, up): just behind and below the magwell.
	const FVector Origin = Palm - GunRot.RotateVector(GripPoint);
	const FRotator MeshRot = (FRotationMatrix(FRotator(0.f, 90.f, 0.f)) * FRotationMatrix(GunRot)).Rotator();
	for (UStaticMeshComponent* C : GunParts)
	{
		C->SetWorldLocationAndRotation(Origin, MeshRot);
		C->SetVisibility(true);
	}
}

void AKineticSoldier::SetTeam(EKineticTeam InTeam)
{
	Team = InTeam;
	ApplyTeamColor();
}

void AKineticSoldier::ApplyTeamColor()
{
	USkeletalMeshComponent* M = GetMesh();
	const int32 Slot = M->GetMaterialIndex(TEXT("M_Team"));
	if (Slot == INDEX_NONE)
	{
		return;
	}
	if (!TeamMaterial)
	{
		TeamMaterial = M->CreateDynamicMaterialInstance(Slot);
	}
	if (TeamMaterial)
	{
		TeamMaterial->SetVectorParameterValue(TEXT("Color"), TeamColor(Team));
	}
}

void AKineticSoldier::UpdateAnimation()
{
	if (bDead)
	{
		return;
	}
	const float Speed = GetVelocity().Size2D();
	UAnimSequenceBase* Want = (Speed > 60.f && JogAnim) ? JogAnim.Get() : IdleAnim.Get();
	USkeletalMeshComponent* M = GetMesh();
	if (Want && Want != PlayingAnim)
	{
		M->PlayAnimation(Want, true);
		// Start each soldier at a different point so a squad does not move in lockstep.
		M->SetPosition(FMath::FRand() * Want->GetPlayLength(), false);
		PlayingAnim = Want;
	}
	if (Want == JogAnim)
	{
		// The jog clip covers about 400 cm/s; match the playback to the real speed so feet do not slide much.
		M->SetPlayRate(FMath::Clamp(Speed / 400.f, 0.6f, 1.5f));
	}
	else
	{
		M->SetPlayRate(1.f);
	}
}

void AKineticSoldier::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	const float Dt = DeltaSeconds;

	if (bDead)
	{
		DeadT += Dt;
		if (DeadT >= RespawnDelay)
		{
			Respawn();
		}
		return;
	}

	// Patrol: ease back and forth between the spawn point and the offset, facing the way it walks.
	if (!PatrolOffset.IsNearlyZero())
	{
		const float Len = PatrolOffset.Size();
		PatrolPhase += Dt * PatrolSpeed / FMath::Max(Len, 1.f) * 0.5f * UE_PI;
		const float Alpha = 0.5f - 0.5f * FMath::Cos(PatrolPhase);
		const FVector Target = SpawnLocation + PatrolOffset * Alpha;
		const FVector To = Target - GetActorLocation();
		const FVector Flat(To.X, To.Y, 0.f);
		if (Flat.Size() > 2.f)
		{
			AddMovementInput(Flat.GetSafeNormal(), FMath::Clamp(Flat.Size() / 40.f, 0.f, 1.f));
			const FRotator Face = Flat.Rotation();
			SetActorRotation(FMath::RInterpTo(GetActorRotation(), FRotator(0.f, Face.Yaw, 0.f), Dt, 6.f));
		}
	}

	// Hit reaction: physics blend on the struck limb decays back to the animation.
	if (HitT > 0.f)
	{
		HitT = FMath::Max(0.f, HitT - Dt);
		USkeletalMeshComponent* M = GetMesh();
		const float W = HitBlendPeak * FMath::Square(HitT / FMath::Max(HitRecoverTime, 0.01f));
		M->SetAllBodiesBelowPhysicsBlendWeight(HitBone, W);
		if (HitT <= 0.f)
		{
			M->SetAllBodiesBelowSimulatePhysics(HitBone, false, true);
			M->SetAllBodiesBelowPhysicsBlendWeight(HitBone, 0.f);
		}
	}

	UpdateAnimation();

	if (!bGunAligned && GetGameTimeSinceCreation() > 0.25f)
	{
		AlignGun();
	}

	// One diagnostic line per soldier a second after spawning: where the key bones really are.
	static const FName Bones[] = { TEXT("root"), TEXT("pelvis"), TEXT("head"), TEXT("hand_r") };
	if (!bLoggedPose && GetGameTimeSinceCreation() > 1.f)
	{
		bLoggedPose = true;
		FString Msg;
		for (const FName& B : Bones)
		{
			Msg += FString::Printf(TEXT(" %s=%s"), *B.ToString(), *(GetMesh()->GetBoneLocation(B) - GetActorLocation()).ToCompactString());
		}
		UE_LOG(LogTemp, Log, TEXT("KINETIC: %s pose%s scale=%s anim=%s mesh=%s"), *Callsign, *Msg,
			*GetMesh()->GetComponentScale().ToCompactString(), PlayingAnim ? *PlayingAnim->GetName() : TEXT("none"),
			GetMesh()->GetSkeletalMeshAsset() ? *GetMesh()->GetSkeletalMeshAsset()->GetName() : TEXT("none"));
	}
}

float AKineticSoldier::TakeDamage(float DamageAmount, const FDamageEvent& DamageEvent, AController* EventInstigator, AActor* DamageCauser)
{
	if (bDead)
	{
		// Shots still push the ragdoll around.
		if (DamageEvent.IsOfType(FPointDamageEvent::ClassID))
		{
			const FPointDamageEvent& P = static_cast<const FPointDamageEvent&>(DamageEvent);
			GetMesh()->AddImpulseAtLocation(P.ShotDirection * HitImpulse * 0.5f, P.HitInfo.ImpactPoint, P.HitInfo.BoneName);
		}
		return 0.f;
	}
	const float Applied = Super::TakeDamage(DamageAmount, DamageEvent, EventInstigator, DamageCauser);
	Health -= DamageAmount;
	UE_LOG(LogTemp, Verbose, TEXT("KINETIC: %s hit for %.0f, %.0f left"), *Callsign, DamageAmount, Health);

	FVector Dir = GetActorForwardVector() * -1.f;
	FVector At = GetActorLocation();
	FName Bone = NAME_None;
	if (DamageEvent.IsOfType(FPointDamageEvent::ClassID))
	{
		const FPointDamageEvent& P = static_cast<const FPointDamageEvent&>(DamageEvent);
		Dir = P.ShotDirection.GetSafeNormal();
		At = P.HitInfo.ImpactPoint;
		Bone = P.HitInfo.BoneName;
	}
	const float Vary = 1.f + FMath::FRandRange(-RandomVariation, RandomVariation);

	if (Health <= 0.f)
	{
		++Downs;
		const bool bByPlayer = EventInstigator && EventInstigator->IsLocalPlayerController();
		DownsByPlayer += bByPlayer ? 1 : 0;
		UKineticTabletComponent::AddLog(this, FString::Printf(TEXT("%s (%s) down%s"), *Callsign.ToUpper(),
			Team == EKineticTeam::Kestrel ? TEXT("Kestrel") : TEXT("Bastion"), bByPlayer ? TEXT(", your kill") : TEXT("")));
		Die(Dir, At, Bone);
		return Applied;
	}

	// Partial ragdoll on the struck limb. Hits on the pelvis would float the whole body, so use the spine instead.
	USkeletalMeshComponent* M = GetMesh();
	FName React = Bone;
	if (React == NAME_None || React == TEXT("pelvis") || React == TEXT("root"))
	{
		React = TEXT("spine_03");
	}
	if (HitT > 0.f && HitBone != React)
	{
		M->SetAllBodiesBelowSimulatePhysics(HitBone, false, true);
		M->SetAllBodiesBelowPhysicsBlendWeight(HitBone, 0.f);
	}
	HitBone = React;
	HitT = HitRecoverTime;
	M->SetAllBodiesBelowSimulatePhysics(HitBone, true, true);
	M->SetAllBodiesBelowPhysicsBlendWeight(HitBone, HitBlendPeak);
	M->AddImpulseAtLocation(Dir * HitImpulse * Vary, At, Bone != NAME_None ? Bone : HitBone);
	return Applied;
}

void AKineticSoldier::Die(const FVector& Dir, const FVector& At, FName Bone)
{
	bDead = true;
	DeadT = 0.f;
	HitT = 0.f;
	UE_LOG(LogTemp, Log, TEXT("KINETIC: %s down"), *Callsign);
	GetCharacterMovement()->DisableMovement();
	GetCapsuleComponent()->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	USkeletalMeshComponent* M = GetMesh();
	M->Stop();
	M->SetCollisionProfileName(TEXT("Ragdoll"));
	M->SetAllBodiesSimulatePhysics(true);
	M->SetAllBodiesPhysicsBlendWeight(1.f);
	M->WakeAllRigidBodies();
	const float Vary = 1.f + FMath::FRandRange(-RandomVariation, RandomVariation);
	M->AddImpulseAtLocation((Dir + FVector(0.f, 0.f, 0.15f)).GetSafeNormal() * DeathImpulse * Vary, At, Bone);
	// The rifle drops with the body; keep it attached to the hand so it reads as held.
}

void AKineticSoldier::Respawn()
{
	USkeletalMeshComponent* M = GetMesh();
	M->SetAllBodiesSimulatePhysics(false);
	M->SetAllBodiesPhysicsBlendWeight(0.f);
	M->SetCollisionObjectType(ECC_PhysicsBody);
	M->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
	M->SetCollisionResponseToAllChannels(ECR_Ignore);
	M->SetCollisionResponseToChannel(ECC_Visibility, ECR_Block);
	M->SetCollisionResponseToChannel(ECC_WorldStatic, ECR_Block);
	M->SetCollisionResponseToChannel(ECC_WorldDynamic, ECR_Block);
	M->AttachToComponent(GetCapsuleComponent(), FAttachmentTransformRules::KeepRelativeTransform);
	M->SetRelativeTransform(MeshRelative);
	SetActorLocationAndRotation(SpawnLocation, SpawnRotation, false, nullptr, ETeleportType::ResetPhysics);
	GetCapsuleComponent()->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
	GetCharacterMovement()->SetMovementMode(MOVE_Walking);
	Health = MaxHealth;
	bDead = false;
	PlayingAnim = nullptr;
	UKineticTabletComponent::AddLog(this, FString::Printf(TEXT("%s back at the team spawn"), *Callsign.ToUpper()));
	UpdateAnimation();
}
