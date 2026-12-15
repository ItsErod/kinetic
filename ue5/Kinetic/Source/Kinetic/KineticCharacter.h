#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "KineticCharacter.generated.h"

class UCameraComponent;
class UStaticMeshComponent;
class UPointLightComponent;
class UPrimitiveComponent;
class UInputAction;
class UInputMappingContext;
class UKineticCarbineComponent;
class UKineticTabletComponent;
class UKineticMovementComponent;
struct FInputActionValue;

UENUM(BlueprintType)
enum class EKineticMoveState : uint8
{
	Normal,
	Slide,
	WallRun,
	Mantle,
	Vault
};

/**
 * First person KINETIC test character. A port of the Godot player.gd plus the slide, wall run,
 * mantle and vault abilities, using the numbers from godot/scripts/tuning.gd (meters x 100).
 *
 * Tune it: make a Blueprint child of this class and change the values in the Details panel
 * under the Kinetic categories. Everything is in cm, cm/s and seconds.
 *
 * Input is built in code (no input assets): WASD move, mouse look, Space jump (hold near a wall
 * in the air to wall run, press again to kick off), Ctrl or C crouch and slide, Alt walk,
 * left mouse fire, right mouse aim, R reload.
 */
UCLASS()
class KINETIC_API AKineticCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	AKineticCharacter(const FObjectInitializer& ObjectInitializer);

	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;
	virtual void PawnClientRestart() override;
	virtual void OnStartCrouch(float HalfHeightAdjust, float ScaledHalfHeightAdjust) override;
	virtual void OnEndCrouch(float HalfHeightAdjust, float ScaledHalfHeightAdjust) override;

	UFUNCTION(BlueprintPure, Category = "Kinetic")
	float GetHorizontalSpeed() const;

	UFUNCTION(BlueprintPure, Category = "Kinetic")
	EKineticMoveState GetMoveState() const { return MoveState; }

	UFUNCTION(BlueprintPure, Category = "Kinetic")
	FString GetMoveStateName() const;

	UCameraComponent* GetCamera() const { return Camera; }
	UKineticCarbineComponent* GetCarbine() const { return Carbine; }
	UKineticTabletComponent* GetTablet() const { return Tablet; }

	// Smart grenade (G, or the right shoulder with the tablet down)

	/** Throws a smart grenade if one is left. It locks on the last enemy your shots hit, if alive and in range. */
	bool ThrowGrenade();
	int32 GetGrenades() const { return Grenades; }
	/** 0..1 progress of the next grenade recharge (1 when full). */
	float GetGrenadeRecharge01() const;
	/** The enemy a grenade thrown now would lock on, or null. */
	AActor* GetGrenadeLock() const;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Grenade")
	int32 MaxGrenades = 2;

	/** Seconds to get one grenade back. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Grenade")
	float GrenadeRechargeTime = 12.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Grenade")
	float ThrowSpeed = 1500.f;

	/** Extra upward speed so the throw arcs (cm/s). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Grenade")
	float ThrowLift = 280.f;

	/** Grenades only lock on targets within this range (cm). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Grenade")
	float GrenadeLockRange = 6000.f;

	/** Length of the throw motion (the gun dips out of the way), s. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Grenade")
	float ThrowDuration = 0.45f;

	// Components

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Kinetic")
	TObjectPtr<UCameraComponent> Camera;

	/** Parent of the placeholder gun. The carbine moves this for ADS, sway, kick and reload. */
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Kinetic")
	TObjectPtr<USceneComponent> ViewmodelRoot;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Kinetic")
	TObjectPtr<UStaticMeshComponent> GunBody;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Kinetic")
	TObjectPtr<UStaticMeshComponent> GunSight;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Kinetic")
	TObjectPtr<UPointLightComponent> MuzzleLight;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Kinetic")
	TObjectPtr<UKineticCarbineComponent> Carbine;

	/** Wrist tablet on the left forearm (Tab). */
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Kinetic")
	TObjectPtr<UKineticTabletComponent> Tablet;

	/** The K7 model parts (Tools/Unreal/import_art.py puts them in /Game/Generated/Weapons/K7). Empty when the art is not built. */
	UPROPERTY(Transient, VisibleInstanceOnly, Category = "Kinetic")
	TArray<TObjectPtr<UStaticMeshComponent>> GunParts;

	// Automated test driver (KineticAutoTest). Same effect as the player's input.
	/** Call every tick while held, like the input action does. */
	void TestSetMove(const FVector2D& In);
	void TestSetJump(bool bDown);
	void TestSetCrouch(bool bDown);
	void TestSetFire(bool bDown);
	void TestSetAim(bool bDown);
	void TestReload();
	/** Turn by this many degrees (X yaw, Y pitch). */
	void TestLook(const FVector2D& Degrees);

	// Camera and look

	/** Horizontal FOV in degrees. Godot's 95 was VERTICAL (about 125 horizontal at 16:9). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float BaseFOV = 100.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float SprintFOVKick = 8.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float FOVSmooth = 6.f;

	/** Degrees of turn per unit of mouse movement. Godot used 0.0022 rad per pixel. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float LookSensitivity = 0.126f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	bool bInvertMouseY = false;

	/** Eye height above the feet when standing (Godot EYE_STAND). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float EyeHeightStand = 160.f;

	/** Eye height above the feet when crouched or sliding (Godot EYE_SLIDE). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float EyeHeightLow = 62.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float EyeLerpRate = 10.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float CameraRollRate = 10.f;

	/** Camera dip on landing, cm/s of dip velocity per cm/s of fall speed. Springs back up. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float LandingCameraDip = 0.12f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float LandingCameraDipMax = 160.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float CameraDipStiffness = 140.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float CameraDipDamping = 16.f;

	/** Camera roll at full strafe speed (deg). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Camera")
	float StrafeCameraRollDeg = 1.2f;

	// Ground and jump

	/** Default speed, you always run (Godot SPRINT_SPEED 9.4 m/s, the vision doc wants 10.8). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Ground")
	float RunSpeed = 940.f;

	/** Speed while holding Alt (Godot WALK_SPEED). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Ground")
	float WalkSpeed = 460.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Ground")
	float JumpBuffer = 0.1f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Ground")
	float CoyoteTime = 0.1f;

	// Slide

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideBurst = 580.f;

	/** Fraction of horizontal speed lost per second while sliding. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideFriction = 1.15f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideSlopeAccel = 2200.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideMinEnter = 620.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideMinKeep = 340.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideMaxTime = 1.7f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideHopBoost = 120.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideHopMaxSpeed = 1400.f;

	/** Camera roll while sliding, degrees. Flip the sign to lean the other way. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Slide")
	float SlideCameraRollDeg = 4.f;

	// Wall run

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunMinSpeed = 640.f;

	/** How far from the capsule edge a wall can be and still latch. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunDetect = 85.f;

	/** Seconds the run holds altitude before it dips off. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunHold = 0.62f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunMax = 1.7f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallKickForward = 950.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallKickOut = 740.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallKickUp = 650.f;

	/** Seconds before you can latch the wall you just kicked from. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRelatch = 0.45f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunCameraRollDeg = 12.f;

	/** Off: the camera leans away from the wall (vision doc). On: it leans toward the wall (old Godot). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	bool bWallRunRollTowardWall = false;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunMaxEntryAngleDeg = 70.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunEntryBoost = 60.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunSpeedDecay = 70.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunMinRunSpeed = 400.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunStick = 150.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunVerticalEase = 7.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunDipGravityScale = 0.35f;

	/** Height of the wall probe above the feet. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunRayHeight = 100.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunRollInTime = 0.12f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunRollOutTime = 0.2f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunFOVKick = 3.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallKickLookBlend = 0.25f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallKickMinOutDot = 0.25f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunDropPush = 100.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallRunLetGoDot = 0.5f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	float WallJumpGrace = 0.12f;

	/** On: only walls with the actor or component tag "wallrun" can be run on. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|WallRun")
	bool bWallRunNeedsTag = false;

	// Mantle and vault

	/** Ledges up to this height are climbed automatically. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Mantle")
	float MantleLow = 115.f;

	/** Ledges up to this height are climbed while holding Space. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Mantle")
	float MantleHigh = 220.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Mantle")
	float MantleDuration = 0.36f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Mantle")
	float MantleSpeedMin = 500.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Mantle")
	float MantleExitSpeedKeep = 0.5f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Vault")
	float VaultMinSpeed = 500.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Vault")
	float VaultMinHeight = 50.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Vault")
	float VaultMaxHeight = 115.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Vault")
	float VaultTime = 0.3f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Vault")
	float VaultMaxDepth = 140.f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Vault")
	float VaultSpeedKeep = 0.8f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|Vault")
	float VaultClearance = 12.f;

private:
	UKineticMovementComponent* KMove() const;

	// Input
	void BuildInput();
	void OnMove(const FInputActionValue& Value);
	void OnMoveStop(const FInputActionValue& Value);
	void OnLook(const FInputActionValue& Value);
	void ApplyLook(const FVector2D& Delta);
	void LoadGunModel();
	void FeedViewmodel(float Dt);
	void OnJumpDown();
	void OnJumpUp();
	void OnCrouchDown();
	void OnCrouchUp();
	void OnWalkDown();
	void OnWalkUp();
	void OnFireDown();
	void OnFireUp();
	void OnAimDown();
	void OnAimUp();
	void OnReload();
	void OnTablet();
	bool TabletUp() const;
	void OnTabPrev();
	void OnTabNext();
	void OnNavUp();
	void OnNavDown();
	void OnNavLeft();
	void OnNavRight();
	void OnNavAccept();
	void OnNavBack();
	void OnGrenade();
	int32 Grenades = 2;
	float GrenadeT = 0.f;
	float ThrowT = 0.f;

	UPROPERTY(Transient) TObjectPtr<UInputMappingContext> InputContext;
	UPROPERTY(Transient) TObjectPtr<UInputAction> MoveAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> LookAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> JumpAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> CrouchAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> WalkAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> FireAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> AimAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> ReloadAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> TabletAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> TabPrevAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> TabNextAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> NavUpAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> NavDownAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> NavLeftAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> NavRightAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> NavAcceptAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> NavBackAction;
	UPROPERTY(Transient) TObjectPtr<UInputAction> GrenadeAction;

	// Helpers
	FVector GetFeet() const;
	FVector GetWishDir() const;
	void DoJump();

	// Slide
	void StartSlide();
	void TickSlide(float Dt, bool bGround);
	void EndSlide();

	// Wall run
	bool WallCheck(bool bLatching, FVector& OutNormal, UPrimitiveComponent*& OutWall) const;
	bool IsSameWall(const UPrimitiveComponent* A, const FVector& NA, const UPrimitiveComponent* B, const FVector& NB) const;
	bool IsBlockedWall(const UPrimitiveComponent* Comp, const FVector& N) const;
	void LatchWall(const FVector& Normal, UPrimitiveComponent* Wall);
	void TickWallRun(float Dt);
	void EndWallRun();
	void WallKick();
	void SetWallRunPhysics(bool bOn);

	// Mantle and vault
	bool TryStartTraversal();
	void TickTraversal(float Dt);

	void UpdateCamera(float Dt);

	EKineticMoveState MoveState = EKineticMoveState::Normal;

	FVector2D MoveInput = FVector2D::ZeroVector;
	bool bJumpHeld = false;
	bool bCrouchHeld = false;
	bool bCrouchPressed = false;
	bool bWalkHeld = false;
	float JumpBufferT = 0.f;
	float CoyoteT = 0.f;
	bool bWasOnGround = true;

	float SlideT = 0.f;

	FVector WallNormal = FVector::ZeroVector;
	FVector RunDir = FVector::ZeroVector;
	float RunSpeedOnWall = 0.f;
	float WallT = 0.f;
	TWeakObjectPtr<UPrimitiveComponent> CurrentWall;
	TWeakObjectPtr<UPrimitiveComponent> LockoutWall;
	FVector LockoutNormal = FVector::ZeroVector;
	float LockoutT = 0.f;
	TWeakObjectPtr<UPrimitiveComponent> SpentWall;
	FVector SpentNormal = FVector::ZeroVector;
	bool bKickAvailable = false;
	float GraceT = 0.f;
	float WallRollAmount = 0.f;
	float SavedGravityScale = 1.f;

	FVector TravStart = FVector::ZeroVector;
	FVector TravTarget = FVector::ZeroVector;
	FVector TravForward = FVector::ZeroVector;
	float TravAlpha = 0.f;
	float TravDuration = 0.3f;
	float TravExitSpeed = 0.f;
	float TravPeakZ = 0.f;

	float EyeOffset = 75.f;
	float CamDip = 0.f;
	float CamDipV = 0.f;
	float PrevVelZ = 0.f;
	bool bPrevGroundCam = true;
	float StrafeRoll = 0.f;
	float BaseRoll = 0.f;
	float CurrentFOV = 100.f;
};
