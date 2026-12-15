#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "KineticSoldier.generated.h"

class UAnimSequenceBase;
class UKineticSoldierAnim;
class UMaterialInstanceDynamic;
class UStaticMeshComponent;

UENUM(BlueprintType)
enum class EKineticTeam : uint8
{
	Kestrel UMETA(DisplayName = "Kestrel Tactical (red)"),
	Bastion UMETA(DisplayName = "Bastion Security (blue)")
};

/** How a contractor moves on the course. */
UENUM(BlueprintType)
enum class EKineticSoldierStyle : uint8
{
	/** Stands its ground (patrols if PatrolOffset is set). */
	Patrol,
	/** Runs from the spawn to PatrolOffset and back, taking the wall beside the path as a wall run. */
	WallRunner,
	/** Sprints from the spawn to PatrolOffset and back with a slide in the middle of each leg. */
	Slider
};

/**
 * A KINETIC contractor: the camo soldier kit from Tools/Blender/build_soldier.py on the UE mannequin skeleton, holding a
 * K7. Team shows on the armbands and helmet band. Plays the mannequin rifle animations (idle, jog) in single node mode,
 * so it needs no Animation Blueprint.
 *
 * Physics: a hit pushes the struck limb through the physics asset (partial ragdoll blended over the animation) and it
 * springs back; at zero health the whole body goes ragdoll with the shot's impulse, then the soldier respawns.
 * The values below are tunable per instance and through Config (DefaultGame.ini, [/Script/Kinetic.KineticSoldier]).
 */
UCLASS(Config = Game)
class KINETIC_API AKineticSoldier : public ACharacter
{
	GENERATED_BODY()

public:
	AKineticSoldier();

	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual float TakeDamage(float DamageAmount, const FDamageEvent& DamageEvent, AController* EventInstigator, AActor* DamageCauser) override;

	UFUNCTION(BlueprintCallable, Category = "Kinetic")
	void SetTeam(EKineticTeam InTeam);

	bool IsDead() const { return bDead; }

	/** Where this soldier stands (and respawns). The extraction round moves downed Kestrel to their team roof. */
	FVector GetHome() const { return SpawnLocation; }
	void SetHome(const FVector& Location, const FRotator& Rotation) { SpawnLocation = Location; SpawnRotation = Rotation; }

	/** Times this soldier went down, and how many of those were by the local player. */
	int32 Downs = 0;
	int32 DownsByPlayer = 0;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	EKineticTeam Team = EKineticTeam::Kestrel;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	FString Callsign = TEXT("Contractor");

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	float MaxHealth = 100.f;

	/** Walk back and forth between the spawn point and this offset (world space, cm). Zero = stand still. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	FVector PatrolOffset = FVector::ZeroVector;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	float PatrolSpeed = 320.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	EKineticSoldierStyle Style = EKineticSoldierStyle::Patrol;

	/** Run speed of the wall runner and slider (cm/s), and the wall run's peak height (cm). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Moves")
	float RunSpeed = 620.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Moves")
	float WallRunRise = 70.f;

	/** Slide length (s) and its start and end speed as a share of RunSpeed. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Moves")
	float SlideTime = 0.95f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Moves")
	float SlideStartSpeed = 1.3f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Moves")
	float SlideEndSpeed = 0.35f;

	/** Pose tuning passed to the animation (see KineticSoldierAnim.h). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Moves")
	float WallRunRollDeg = 22.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Moves")
	float SlideHipDrop = 62.f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Physics")
	float FlinchDeg = 14.f;

	/** Test hook: 1 holds the slide pose, 2 the wall run pose (wall on the right), 0 normal. */
	int32 DebugPose = 0;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	float RespawnDelay = 4.f;

	/** Where the right hand holds the K7, in gun space (forward, right, up, cm from the magwell on the bore). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	FVector GripPoint = FVector(-7.f, 0.f, -9.f);

	/** Muzzle pitch of the held rifle in the idle pose (deg). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	float GunPitch = 0.f;

	// Physical hit reactions

	/** Impulse on the struck body (cm/s * kg). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Physics")
	float HitImpulse = 9000.f;

	/** How much physics takes over the struck limb at the moment of the hit (0..1). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Physics")
	float HitBlendPeak = 0.75f;

	/** Seconds for the limb to settle back into the animation. */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Physics")
	float HitRecoverTime = 0.45f;

	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Physics")
	float DeathImpulse = 22000.f;

	/** Random spread on impulses (0.2 = plus or minus 20 percent). */
	UPROPERTY(Config, EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Physics")
	float RandomVariation = 0.2f;

private:
	void LoadArt();
	void UpdateAnimation();
	void Die(const FVector& Dir, const FVector& At, FName Bone);
	void Respawn();
	void ApplyTeamColor();
	void AlignGun();
	void TickPatrol(float Dt);
	void TickWallRunner(float Dt);
	void TickSlider(float Dt);
	void FeedAnim(float Dt);
	void FindWall();

	UPROPERTY(Transient) TObjectPtr<UAnimSequenceBase> IdleAnim;
	UPROPERTY(Transient) TObjectPtr<UAnimSequenceBase> JogAnim;
	UPROPERTY(Transient) TObjectPtr<UMaterialInstanceDynamic> TeamMaterial;
	UPROPERTY(Transient) TArray<TObjectPtr<UStaticMeshComponent>> GunParts;
	UPROPERTY(Transient) TObjectPtr<UKineticSoldierAnim> Anim;

	TObjectPtr<UAnimSequenceBase> PlayingAnim;
	float Health = 100.f;
	bool bDead = false;
	float DeadT = 0.f;
	FVector SpawnLocation = FVector::ZeroVector;
	FRotator SpawnRotation = FRotator::ZeroRotator;
	FTransform MeshRelative;
	float PatrolPhase = 0.f;

	FName HitBone = NAME_None;
	float HitT = 0.f;
	bool bGunAligned = false;

	// Moves
	float GroundZ = 90.f;
	float LegDist = 0.f;      // progress along the current leg (cm)
	bool bLegForward = true;  // spawn to offset, or back
	float PauseT = 0.f;       // turn around pause at the end of a leg
	float SlideT = -1.f;      // time into the slide, -1 when not sliding
	bool bSlidThisLeg = false;
	float WallLateral = 0.f;  // signed distance from the path to the wall (cm, + to the right of spawn->offset)
	bool bHasWall = false;
	float WallRunW = 0.f;
	bool bWasOnWall = false;
	float SlideW = 0.f;
	FVector PrevLocation = FVector::ZeroVector;
	float PrevYaw = 0.f;
	float SmoothSpeed = 0.f;
	float SmoothYawRate = 0.f;
	bool bWasFalling = false;
};
