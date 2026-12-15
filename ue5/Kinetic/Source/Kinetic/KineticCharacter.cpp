#include "KineticCharacter.h"

#include "KineticCarbineComponent.h"
#include "KineticMovementComponent.h"
#include "KineticSmartGrenade.h"
#include "KineticSoldier.h"
#include "KineticTablet.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/LocalPlayer.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "GameFramework/PlayerController.h"
#include "InputAction.h"
#include "InputActionValue.h"
#include "InputMappingContext.h"
#include "InputModifiers.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	FVector Flat(const FVector& V)
	{
		return FVector(V.X, V.Y, 0.f);
	}

	FVector FlatDir(const FVector& V)
	{
		return FVector(V.X, V.Y, 0.f).GetSafeNormal();
	}

	// Godot GRAVITY 32 m/s2.
	constexpr float KineticGravity = 3200.f;
	constexpr float StandHalfHeight = 85.f;
	constexpr float CapsuleRadius = 35.f;
}

AKineticCharacter::AKineticCharacter(const FObjectInitializer& ObjectInitializer)
	: Super(ObjectInitializer.SetDefaultSubobjectClass<UKineticMovementComponent>(ACharacter::CharacterMovementComponentName))
{
	PrimaryActorTick.bCanEverTick = true;

	// Godot STAND_HEIGHT 1.7 m and RADIUS 0.35 m.
	GetCapsuleComponent()->InitCapsuleSize(CapsuleRadius, StandHalfHeight);

	bUseControllerRotationYaw = true;
	bUseControllerRotationPitch = false;
	bUseControllerRotationRoll = false;

	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(GetCapsuleComponent());
	Camera->SetRelativeLocation(FVector(0.f, 0.f, EyeHeightStand - StandHalfHeight));
	Camera->bUsePawnControlRotation = false;
	Camera->SetFieldOfView(BaseFOV);

	ViewmodelRoot = CreateDefaultSubobject<USceneComponent>(TEXT("ViewmodelRoot"));
	ViewmodelRoot->SetupAttachment(Camera);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));

	// Placeholder carbine: a 60 cm grey box with a small sight block on top.
	GunBody = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("GunBody"));
	GunBody->SetupAttachment(ViewmodelRoot);
	GunBody->SetRelativeScale3D(FVector(0.6f, 0.06f, 0.1f));
	GunBody->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	GunBody->SetCastShadow(false);

	GunSight = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("GunSight"));
	GunSight->SetupAttachment(ViewmodelRoot);
	GunSight->SetRelativeLocation(FVector(-5.f, 0.f, 7.5f));
	GunSight->SetRelativeScale3D(FVector(0.08f, 0.035f, 0.05f));
	GunSight->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	GunSight->SetCastShadow(false);

	if (CubeMesh.Succeeded())
	{
		GunBody->SetStaticMesh(CubeMesh.Object);
		GunSight->SetStaticMesh(CubeMesh.Object);
	}

	MuzzleLight = CreateDefaultSubobject<UPointLightComponent>(TEXT("MuzzleLight"));
	MuzzleLight->SetupAttachment(ViewmodelRoot);
	MuzzleLight->SetRelativeLocation(FVector(35.f, 0.f, 0.f));
	MuzzleLight->SetLightColor(FLinearColor(1.f, 0.55f, 0.15f));
	MuzzleLight->SetIntensity(20000.f);
	MuzzleLight->SetAttenuationRadius(500.f);
	MuzzleLight->SetCastShadows(false);
	MuzzleLight->SetVisibility(false);

	Carbine = CreateDefaultSubobject<UKineticCarbineComponent>(TEXT("Carbine"));

	Tablet = CreateDefaultSubobject<UKineticTabletComponent>(TEXT("Tablet"));
	Tablet->SetupAttachment(Camera);

	EyeOffset = EyeHeightStand - StandHalfHeight;
	CurrentFOV = BaseFOV;
}

void AKineticCharacter::BeginPlay()
{
	Super::BeginPlay();
	SavedGravityScale = KMove()->GravityScale;
	CurrentFOV = BaseFOV;
	EyeOffset = EyeHeightStand - StandHalfHeight;
	LoadGunModel();
	if (Carbine)
	{
		Carbine->Setup(Camera, ViewmodelRoot, MuzzleLight);
	}
}

void AKineticCharacter::LoadGunModel()
{
	// The K7 is built by Tools/Blender/build_k7_carbine.py and imported by Tools/Unreal/import_art.py into Content/Generated,
	// which is not in git. Without it the grey placeholder box stays.
	static const TCHAR* Parts[] = {
		TEXT("k7_upper"), TEXT("k7_lower"), TEXT("k7_grip"), TEXT("k7_stock"), TEXT("k7_handguard"), TEXT("k7_rail"),
		TEXT("k7_charging"), TEXT("k7_barrel"), TEXT("k7_magazine"), TEXT("k7_sight"), TEXT("k7_glass"), TEXT("k7_reticle"),
		TEXT("k7_counter"), TEXT("k7_counter_digits"),
	};
	UStaticMeshComponent* Mag = nullptr;
	UStaticMeshComponent* Charging = nullptr;
	for (const TCHAR* Name : Parts)
	{
		const FString Path = FString::Printf(TEXT("/Game/Generated/Weapons/K7/k7_carbine/StaticMeshes/%s.%s"), Name, Name);
		UStaticMesh* PartMesh = LoadObject<UStaticMesh>(nullptr, *Path, nullptr, LOAD_NoWarn | LOAD_Quiet);
		if (!PartMesh)
		{
			continue;
		}
		UStaticMeshComponent* Comp = NewObject<UStaticMeshComponent>(this, FName(Name));
		Comp->SetStaticMesh(PartMesh);
		Comp->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		Comp->SetCastShadow(false);
		Comp->bOnlyOwnerSee = true;
		Comp->SetupAttachment(ViewmodelRoot);
		// The glTF import keeps Blender's axes: muzzle along -Y. A quarter turn puts it along +X (forward).
		Comp->SetRelativeRotation(FRotator(0.f, 90.f, 0.f));
		Comp->RegisterComponent();
		GunParts.Add(Comp);
		if (FCString::Strcmp(Name, TEXT("k7_magazine")) == 0) { Mag = Comp; }
		if (FCString::Strcmp(Name, TEXT("k7_charging")) == 0) { Charging = Comp; }
	}
	if (GunParts.Num() > 0)
	{
		GunBody->SetVisibility(false);
		GunSight->SetVisibility(false);
		if (Carbine)
		{
			Carbine->SetParts(Mag, Charging);
		}
		UE_LOG(LogTemp, Log, TEXT("KINETIC: K7 model loaded (%d parts)."), GunParts.Num());
	}
	else
	{
		UE_LOG(LogTemp, Warning, TEXT("KINETIC: K7 model not found, using the placeholder gun. Run Tools/build-art.bat."));
	}
}

void AKineticCharacter::FeedViewmodel(float Dt)
{
	UKineticMovementComponent* Move = KMove();
	const FVector Vel = Move->Velocity;
	const bool bGround = Move->IsMovingOnGround();

	if (Carbine)
	{
		FKineticViewmodelMotion M;
		const FTransform CamT = Camera->GetComponentTransform();
		const FVector FlatFwd = FlatDir(CamT.GetUnitAxis(EAxis::X));
		const FVector FlatRight = FlatDir(CamT.GetUnitAxis(EAxis::Y));
		M.LocalVelocity = FVector(FVector::DotProduct(Vel, FlatFwd), FVector::DotProduct(Vel, FlatRight), Vel.Z);
		M.bGround = bGround;
		M.bSliding = MoveState == EKineticMoveState::Slide;
		M.bWallRun = MoveState == EKineticMoveState::WallRun;
		M.WallSide = M.bWallRun ? (FVector::DotProduct(FlatRight, -WallNormal) >= 0.f ? 1.f : -1.f) : 0.f;
		M.bMantle = MoveState == EKineticMoveState::Mantle || MoveState == EKineticMoveState::Vault;
		M.RunSpeed = RunSpeed;
		Carbine->SetMotion(M);

		const float RightSpeed = static_cast<float>(M.LocalVelocity.Y);
		const float TargetRoll = bGround ? FMath::Clamp(RightSpeed / FMath::Max(RunSpeed, 1.f), -1.f, 1.f) * StrafeCameraRollDeg : 0.f;
		StrafeRoll = FMath::Lerp(StrafeRoll, TargetRoll, 1.f - FMath::Exp(-8.f * Dt));
	}

	// Camera landing dip: a spring kicked down by the fall speed, with a little random variation.
	if (bGround && !bPrevGroundCam)
	{
		const float Fall = FMath::Max(0.f, -PrevVelZ);
		CamDipV -= FMath::Min(Fall * LandingCameraDip, LandingCameraDipMax) * FMath::FRandRange(0.85f, 1.15f);
	}
	bPrevGroundCam = bGround;
	PrevVelZ = Vel.Z;
	{
		constexpr float MaxStep = 1.f / 240.f;
		const int32 Steps = FMath::Clamp(FMath::CeilToInt(Dt / MaxStep), 1, 96);
		const float H = FMath::Min(Dt, MaxStep * 96) / Steps;
		for (int32 I = 0; I < Steps; ++I)
		{
			CamDipV += (-CameraDipStiffness * CamDip - CameraDipDamping * CamDipV) * H;
			CamDip += CamDipV * H;
		}
	}
	if (!FMath::IsFinite(CamDip) || !FMath::IsFinite(CamDipV) || FMath::Abs(CamDip) > 60.f)
	{
		CamDip = 0.f;
		CamDipV = 0.f;
	}
	if (!FMath::IsFinite(StrafeRoll)) { StrafeRoll = 0.f; }
}

void AKineticCharacter::TestSetMove(const FVector2D& In)
{
	MoveInput = In;
	if (MoveState == EKineticMoveState::Normal && !In.IsNearlyZero())
	{
		const float Scale = Tablet ? Tablet->GetMoveScale() : 1.f;
		AddMovementInput(GetActorForwardVector(), In.Y * Scale);
		AddMovementInput(GetActorRightVector(), In.X * Scale);
	}
}

void AKineticCharacter::TestSetJump(bool bDown)
{
	if (bDown && !bJumpHeld) { OnJumpDown(); }
	else if (!bDown && bJumpHeld) { OnJumpUp(); }
}

void AKineticCharacter::TestSetCrouch(bool bDown)
{
	if (bDown && !bCrouchHeld) { OnCrouchDown(); }
	else if (!bDown && bCrouchHeld) { OnCrouchUp(); }
}

void AKineticCharacter::TestSetFire(bool bDown) { if (Carbine) { Carbine->SetTrigger(bDown); } }
void AKineticCharacter::TestSetAim(bool bDown) { if (Carbine) { Carbine->SetAiming(bDown); } }
void AKineticCharacter::TestReload() { OnReload(); }

void AKineticCharacter::TestLook(const FVector2D& Degrees)
{
	const float S = FMath::Max(LookSensitivity, 1e-4f);
	ApplyLook(FVector2D(Degrees.X / S, (bInvertMouseY ? -Degrees.Y : Degrees.Y) / S));
}

UKineticMovementComponent* AKineticCharacter::KMove() const
{
	return CastChecked<UKineticMovementComponent>(GetCharacterMovement());
}

float AKineticCharacter::GetHorizontalSpeed() const
{
	return GetCharacterMovement()->Velocity.Size2D();
}

FString AKineticCharacter::GetMoveStateName() const
{
	switch (MoveState)
	{
	case EKineticMoveState::Slide: return TEXT("Slide");
	case EKineticMoveState::WallRun: return TEXT("Wall run");
	case EKineticMoveState::Mantle: return TEXT("Mantle");
	case EKineticMoveState::Vault: return TEXT("Vault");
	default: break;
	}
	if (GetCharacterMovement()->IsFalling())
	{
		return TEXT("Air");
	}
	return bIsCrouched ? TEXT("Crouch") : TEXT("Ground");
}

// Input --------------------------------------------------------------------------------------

void AKineticCharacter::BuildInput()
{
	if (InputContext)
	{
		return;
	}

	auto MakeAction = [this](EInputActionValueType Type) -> UInputAction*
	{
		UInputAction* Action = NewObject<UInputAction>(this);
		Action->ValueType = Type;
		return Action;
	};

	InputContext = NewObject<UInputMappingContext>(this);
	MoveAction = MakeAction(EInputActionValueType::Axis2D);
	LookAction = MakeAction(EInputActionValueType::Axis2D);
	JumpAction = MakeAction(EInputActionValueType::Boolean);
	CrouchAction = MakeAction(EInputActionValueType::Boolean);
	WalkAction = MakeAction(EInputActionValueType::Boolean);
	FireAction = MakeAction(EInputActionValueType::Boolean);
	AimAction = MakeAction(EInputActionValueType::Boolean);
	ReloadAction = MakeAction(EInputActionValueType::Boolean);
	TabletAction = MakeAction(EInputActionValueType::Boolean);
	TabPrevAction = MakeAction(EInputActionValueType::Boolean);
	TabNextAction = MakeAction(EInputActionValueType::Boolean);
	NavUpAction = MakeAction(EInputActionValueType::Boolean);
	NavDownAction = MakeAction(EInputActionValueType::Boolean);
	NavLeftAction = MakeAction(EInputActionValueType::Boolean);
	NavRightAction = MakeAction(EInputActionValueType::Boolean);
	NavAcceptAction = MakeAction(EInputActionValueType::Boolean);
	NavBackAction = MakeAction(EInputActionValueType::Boolean);
	GrenadeAction = MakeAction(EInputActionValueType::Boolean);

	// WASD into one 2D axis: X is right, Y is forward.
	{
		FEnhancedActionKeyMapping& W = InputContext->MapKey(MoveAction, EKeys::W);
		W.Modifiers.Add(NewObject<UInputModifierSwizzleAxis>(InputContext));

		FEnhancedActionKeyMapping& S = InputContext->MapKey(MoveAction, EKeys::S);
		S.Modifiers.Add(NewObject<UInputModifierSwizzleAxis>(InputContext));
		S.Modifiers.Add(NewObject<UInputModifierNegate>(InputContext));

		FEnhancedActionKeyMapping& A = InputContext->MapKey(MoveAction, EKeys::A);
		A.Modifiers.Add(NewObject<UInputModifierNegate>(InputContext));

		InputContext->MapKey(MoveAction, EKeys::D);
	}

	InputContext->MapKey(LookAction, EKeys::Mouse2D);
	InputContext->MapKey(JumpAction, EKeys::SpaceBar);
	InputContext->MapKey(CrouchAction, EKeys::LeftControl);
	InputContext->MapKey(CrouchAction, EKeys::C);
	InputContext->MapKey(WalkAction, EKeys::LeftAlt);
	InputContext->MapKey(FireAction, EKeys::LeftMouseButton);
	InputContext->MapKey(AimAction, EKeys::RightMouseButton);
	InputContext->MapKey(ReloadAction, EKeys::R);

	// Wrist tablet: Tab (gamepad Y or View) raises and lowers it; these only act while it is up.
	InputContext->MapKey(TabletAction, EKeys::Tab);
	InputContext->MapKey(TabletAction, EKeys::Gamepad_FaceButton_Top);
	InputContext->MapKey(TabletAction, EKeys::Gamepad_Special_Left);
	InputContext->MapKey(TabPrevAction, EKeys::Q);
	InputContext->MapKey(TabPrevAction, EKeys::Gamepad_LeftShoulder);
	InputContext->MapKey(TabNextAction, EKeys::E);
	InputContext->MapKey(TabNextAction, EKeys::Gamepad_RightShoulder);
	InputContext->MapKey(NavUpAction, EKeys::Up);
	InputContext->MapKey(NavUpAction, EKeys::MouseScrollUp);
	InputContext->MapKey(NavUpAction, EKeys::Gamepad_DPad_Up);
	InputContext->MapKey(NavDownAction, EKeys::Down);
	InputContext->MapKey(NavDownAction, EKeys::MouseScrollDown);
	InputContext->MapKey(NavDownAction, EKeys::Gamepad_DPad_Down);
	InputContext->MapKey(NavLeftAction, EKeys::Left);
	InputContext->MapKey(NavLeftAction, EKeys::Gamepad_DPad_Left);
	InputContext->MapKey(NavRightAction, EKeys::Right);
	InputContext->MapKey(NavRightAction, EKeys::Gamepad_DPad_Right);
	InputContext->MapKey(NavAcceptAction, EKeys::Enter);
	InputContext->MapKey(NavBackAction, EKeys::Escape);
	InputContext->MapKey(NavBackAction, EKeys::BackSpace);
	InputContext->MapKey(NavBackAction, EKeys::Gamepad_FaceButton_Right);
	InputContext->MapKey(GrenadeAction, EKeys::G);
}

void AKineticCharacter::PawnClientRestart()
{
	Super::PawnClientRestart();
	BuildInput();
	if (APlayerController* PC = Cast<APlayerController>(GetController()))
	{
		if (ULocalPlayer* LP = PC->GetLocalPlayer())
		{
			if (UEnhancedInputLocalPlayerSubsystem* Sub = LP->GetSubsystem<UEnhancedInputLocalPlayerSubsystem>())
			{
				Sub->AddMappingContext(InputContext, 0);
			}
		}
		// Lock the mouse to the game so it plays without clicking into the window first.
		PC->SetInputMode(FInputModeGameOnly());
		PC->SetShowMouseCursor(false);
	}
}

void AKineticCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);
	BuildInput();

	UEnhancedInputComponent* EIC = Cast<UEnhancedInputComponent>(PlayerInputComponent);
	if (!EIC)
	{
		UE_LOG(LogTemp, Error, TEXT("KINETIC: no Enhanced Input component. Check Config/DefaultInput.ini."));
		return;
	}

	EIC->BindAction(MoveAction, ETriggerEvent::Triggered, this, &AKineticCharacter::OnMove);
	EIC->BindAction(MoveAction, ETriggerEvent::Completed, this, &AKineticCharacter::OnMoveStop);
	EIC->BindAction(LookAction, ETriggerEvent::Triggered, this, &AKineticCharacter::OnLook);
	EIC->BindAction(JumpAction, ETriggerEvent::Started, this, &AKineticCharacter::OnJumpDown);
	EIC->BindAction(JumpAction, ETriggerEvent::Completed, this, &AKineticCharacter::OnJumpUp);
	EIC->BindAction(CrouchAction, ETriggerEvent::Started, this, &AKineticCharacter::OnCrouchDown);
	EIC->BindAction(CrouchAction, ETriggerEvent::Completed, this, &AKineticCharacter::OnCrouchUp);
	EIC->BindAction(WalkAction, ETriggerEvent::Started, this, &AKineticCharacter::OnWalkDown);
	EIC->BindAction(WalkAction, ETriggerEvent::Completed, this, &AKineticCharacter::OnWalkUp);
	EIC->BindAction(FireAction, ETriggerEvent::Started, this, &AKineticCharacter::OnFireDown);
	EIC->BindAction(FireAction, ETriggerEvent::Completed, this, &AKineticCharacter::OnFireUp);
	EIC->BindAction(AimAction, ETriggerEvent::Started, this, &AKineticCharacter::OnAimDown);
	EIC->BindAction(AimAction, ETriggerEvent::Completed, this, &AKineticCharacter::OnAimUp);
	EIC->BindAction(ReloadAction, ETriggerEvent::Started, this, &AKineticCharacter::OnReload);
	EIC->BindAction(TabletAction, ETriggerEvent::Started, this, &AKineticCharacter::OnTablet);
	EIC->BindAction(TabPrevAction, ETriggerEvent::Started, this, &AKineticCharacter::OnTabPrev);
	EIC->BindAction(TabNextAction, ETriggerEvent::Started, this, &AKineticCharacter::OnTabNext);
	EIC->BindAction(NavUpAction, ETriggerEvent::Started, this, &AKineticCharacter::OnNavUp);
	EIC->BindAction(NavDownAction, ETriggerEvent::Started, this, &AKineticCharacter::OnNavDown);
	EIC->BindAction(NavLeftAction, ETriggerEvent::Started, this, &AKineticCharacter::OnNavLeft);
	EIC->BindAction(NavRightAction, ETriggerEvent::Started, this, &AKineticCharacter::OnNavRight);
	EIC->BindAction(NavAcceptAction, ETriggerEvent::Started, this, &AKineticCharacter::OnNavAccept);
	EIC->BindAction(NavBackAction, ETriggerEvent::Started, this, &AKineticCharacter::OnNavBack);
	EIC->BindAction(GrenadeAction, ETriggerEvent::Started, this, &AKineticCharacter::OnGrenade);
}

void AKineticCharacter::OnMove(const FInputActionValue& Value)
{
	MoveInput = Value.Get<FVector2D>();
	// Abilities drive velocity themselves, so input only steers in the normal state.
	if (MoveState == EKineticMoveState::Normal)
	{
		// Half speed while the wrist tablet is up (the game never pauses).
		const float Scale = Tablet ? Tablet->GetMoveScale() : 1.f;
		AddMovementInput(GetActorForwardVector(), MoveInput.Y * Scale);
		AddMovementInput(GetActorRightVector(), MoveInput.X * Scale);
	}
}

void AKineticCharacter::OnMoveStop(const FInputActionValue& Value)
{
	MoveInput = FVector2D::ZeroVector;
}

void AKineticCharacter::OnLook(const FInputActionValue& Value)
{
	ApplyLook(Value.Get<FVector2D>());
}

void AKineticCharacter::ApplyLook(const FVector2D& Delta)
{
	AController* C = GetController();
	if (!C)
	{
		return;
	}
	// One bad mouse sample (seen after the PC woke from sleep) used to make the yaw NaN for good,
	// which broke the view matrix and left only sky on screen. Drop non-finite samples.
	if (!FMath::IsFinite(Delta.X) || !FMath::IsFinite(Delta.Y))
	{
		return;
	}
	FRotator R = C->GetControlRotation();
	// Keep yaw in -180..180 so it never grows without bound.
	R.Yaw = FRotator::NormalizeAxis(R.Yaw + Delta.X * LookSensitivity);
	const float PitchDelta = (bInvertMouseY ? -Delta.Y : Delta.Y) * LookSensitivity;
	R.Pitch = FMath::Clamp<double>(FRotator::NormalizeAxis(R.Pitch) + PitchDelta, -89.f, 89.f);
	R.Roll = 0.f;
	C->SetControlRotation(R);
	if (Carbine)
	{
		// Degrees, so the gun sway does not depend on mouse sensitivity.
		Carbine->AddLookDelta(FVector2D(Delta.X, bInvertMouseY ? -Delta.Y : Delta.Y) * LookSensitivity);
	}
}

void AKineticCharacter::OnJumpDown()
{
	bJumpHeld = true;
	JumpBufferT = JumpBuffer;
}

void AKineticCharacter::OnJumpUp() { bJumpHeld = false; }
void AKineticCharacter::OnCrouchDown() { bCrouchHeld = true; bCrouchPressed = true; }
void AKineticCharacter::OnCrouchUp() { bCrouchHeld = false; }
void AKineticCharacter::OnWalkDown() { bWalkHeld = true; }
void AKineticCharacter::OnWalkUp() { bWalkHeld = false; }
bool AKineticCharacter::TabletUp() const { return Tablet && Tablet->IsUp(); }

void AKineticCharacter::OnFireDown()
{
	// With the tablet up the trigger finger confirms on the screen instead.
	if (TabletUp()) { Tablet->Accept(); return; }
	if (Carbine) { Carbine->SetTrigger(true); }
}
void AKineticCharacter::OnFireUp() { if (Carbine) { Carbine->SetTrigger(false); } }
void AKineticCharacter::OnAimDown() { if (Carbine && !TabletUp()) { Carbine->SetAiming(true); } }
void AKineticCharacter::OnAimUp() { if (Carbine) { Carbine->SetAiming(false); } }
void AKineticCharacter::OnReload() { if (Carbine && !TabletUp()) { Carbine->StartReload(); } }
void AKineticCharacter::OnTablet() { if (Tablet) { Tablet->Toggle(); } }
void AKineticCharacter::OnTabPrev() { if (TabletUp()) { Tablet->NextTab(-1); } }
void AKineticCharacter::OnTabNext()
{
	if (TabletUp())
	{
		Tablet->NextTab(1);
	}
	else
	{
		ThrowGrenade();  // the right shoulder throws when the tablet is down
	}
}
void AKineticCharacter::OnGrenade() { if (!TabletUp()) { ThrowGrenade(); } }

AActor* AKineticCharacter::GetGrenadeLock() const
{
	AKineticSoldier* S = Carbine ? Cast<AKineticSoldier>(Carbine->GetLastHitEnemy()) : nullptr;
	if (!S || S->IsDead() || FVector::Dist(S->GetActorLocation(), GetActorLocation()) > GrenadeLockRange)
	{
		return nullptr;
	}
	return S;
}

float AKineticCharacter::GetGrenadeRecharge01() const
{
	return Grenades >= MaxGrenades ? 1.f : FMath::Clamp(GrenadeT / FMath::Max(GrenadeRechargeTime, 0.1f), 0.f, 1.f);
}

bool AKineticCharacter::ThrowGrenade()
{
	if (Grenades <= 0 || ThrowT > 0.f)
	{
		return false;
	}
	--Grenades;
	ThrowT = ThrowDuration;
	// Out of the left hand, just below and in front of the eye, along the look direction with some lift.
	const FRotator View = GetControlRotation();
	const FVector Eye = Camera->GetComponentLocation();
	const FVector Start = Eye + View.RotateVector(FVector(45.f, -18.f, -14.f));
	const FVector Vel = View.Vector() * ThrowSpeed + FVector(0.f, 0.f, ThrowLift) + GetVelocity() * 0.5f;
	FActorSpawnParameters P;
	P.Owner = this;
	P.Instigator = this;
	P.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
	if (AKineticSmartGrenade* G = GetWorld()->SpawnActor<AKineticSmartGrenade>(AKineticSmartGrenade::StaticClass(), FTransform(View, Start), P))
	{
		AActor* Lock = GetGrenadeLock();
		G->Launch(Vel, Lock, GetController());
		const AKineticSoldier* S = Cast<AKineticSoldier>(Lock);
		UKineticTabletComponent::AddLog(this, S ? FString::Printf(TEXT("Smart grenade out, locked on %s"), *S->Callsign.ToUpper()) : FString(TEXT("Smart grenade out, no lock")));
	}
	return true;
}
void AKineticCharacter::OnNavUp() { if (TabletUp()) { Tablet->NavRow(-1); } }
void AKineticCharacter::OnNavDown() { if (TabletUp()) { Tablet->NavRow(1); } }
void AKineticCharacter::OnNavLeft() { if (TabletUp()) { Tablet->NavValue(-1); } }
void AKineticCharacter::OnNavRight() { if (TabletUp()) { Tablet->NavValue(1); } }
void AKineticCharacter::OnNavAccept() { if (TabletUp()) { Tablet->Accept(); } }
void AKineticCharacter::OnNavBack() { if (TabletUp()) { Tablet->Back(); } }

// Helpers ------------------------------------------------------------------------------------

FVector AKineticCharacter::GetFeet() const
{
	return GetActorLocation() - FVector(0.f, 0.f, GetCapsuleComponent()->GetScaledCapsuleHalfHeight());
}

FVector AKineticCharacter::GetWishDir() const
{
	const FVector Wish = GetActorForwardVector() * MoveInput.Y + GetActorRightVector() * MoveInput.X;
	return FlatDir(Wish);
}

void AKineticCharacter::DoJump()
{
	UKineticMovementComponent* Move = KMove();
	Move->Velocity.Z = Move->JumpZVelocity;
	Move->SetMovementMode(MOVE_Falling);
	JumpBufferT = 0.f;
	CoyoteT = 0.f;
}

// Tick ---------------------------------------------------------------------------------------

void AKineticCharacter::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	const float Dt = DeltaSeconds;
	UKineticMovementComponent* Move = KMove();

	// Grenades come back one at a time; the gun dips out of the way during a throw.
	if (Grenades < MaxGrenades)
	{
		GrenadeT += Dt;
		if (GrenadeT >= GrenadeRechargeTime)
		{
			GrenadeT = 0.f;
			++Grenades;
		}
	}
	else
	{
		GrenadeT = 0.f;
	}
	if (ThrowT > 0.f)
	{
		ThrowT = FMath::Max(ThrowT - Dt, 0.f);
		if (Carbine)
		{
			Carbine->SetThrowLower(FMath::Sin(UE_PI * (1.f - ThrowT / FMath::Max(ThrowDuration, 0.01f))) * 0.7f);
		}
	}

	const bool bGround = Move->IsMovingOnGround();
	const bool bJustLanded = bGround && !bWasOnGround;

	JumpBufferT = FMath::Max(JumpBufferT - Dt, 0.f);
	CoyoteT = bGround ? CoyoteTime : FMath::Max(CoyoteT - Dt, 0.f);
	LockoutT = FMath::Max(LockoutT - Dt, 0.f);
	if (LockoutT <= 0.f)
	{
		LockoutWall.Reset();
	}
	GraceT = FMath::Max(GraceT - Dt, 0.f);
	if (bGround)
	{
		GraceT = 0.f;
		bKickAvailable = false;
		SpentWall.Reset();
	}

	Move->bJumpQueued = JumpBufferT > 0.f;
	Move->MaxWalkSpeed = bWalkHeld ? WalkSpeed : RunSpeed;
	Move->MaxWalkSpeedCrouched = WalkSpeed;

	switch (MoveState)
	{
	case EKineticMoveState::Mantle:
	case EKineticMoveState::Vault:
		TickTraversal(Dt);
		break;

	case EKineticMoveState::Slide:
		TickSlide(Dt, bGround);
		break;

	case EKineticMoveState::WallRun:
		TickWallRun(Dt);
		break;

	default:
	{
		if (TryStartTraversal())
		{
			break;
		}

		if (!bGround)
		{
			// Late wall jump: just let go of a wall and still have this touch's kick.
			if (GraceT > 0.f && bKickAvailable && JumpBufferT > 0.f)
			{
				WallKick();
				break;
			}
			if (bJumpHeld && GetHorizontalSpeed() >= WallRunMinSpeed)
			{
				FVector N;
				UPrimitiveComponent* Wall = nullptr;
				if (WallCheck(true, N, Wall))
				{
					LatchWall(N, Wall);
					break;
				}
			}
		}

		const bool bSlideTrigger = bCrouchPressed || (bJustLanded && bCrouchHeld);
		if (bGround && bSlideTrigger && GetHorizontalSpeed() >= SlideMinEnter)
		{
			StartSlide();
			break;
		}

		if ((bGround || CoyoteT > 0.f) && JumpBufferT > 0.f)
		{
			DoJump();
		}
		else if (bGround)
		{
			if (bCrouchHeld && !bIsCrouched)
			{
				Crouch();
			}
			else if (!bCrouchHeld && bIsCrouched)
			{
				UnCrouch();
			}
		}
		break;
	}
	}

	if (Carbine)
	{
		const bool bClimbing = MoveState == EKineticMoveState::Mantle;
		Carbine->SetBlocked(bClimbing);
	}

	bCrouchPressed = false;
	bWasOnGround = Move->IsMovingOnGround();
	FeedViewmodel(Dt);
	UpdateCamera(Dt);
}

// Slide --------------------------------------------------------------------------------------

void AKineticCharacter::StartSlide()
{
	UKineticMovementComponent* Move = KMove();
	const FVector H = Flat(Move->Velocity);
	if (!H.IsNearlyZero())
	{
		Move->Velocity += H.GetSafeNormal() * SlideBurst;
	}
	Crouch();
	MoveState = EKineticMoveState::Slide;
	SlideT = 0.f;
	Move->bExternalVelocity = true;
}

void AKineticCharacter::TickSlide(float Dt, bool bGround)
{
	UKineticMovementComponent* Move = KMove();
	SlideT += Dt;

	FVector V = Move->Velocity;
	FVector H = Flat(V);
	H -= H * SlideFriction * Dt;
	V.X = H.X;
	V.Y = H.Y;

	if (bGround)
	{
		const FVector N = Move->CurrentFloor.HitResult.ImpactNormal;
		if (N.Z < 0.999f && N.Z > 0.f)
		{
			const FVector G(0.f, 0.f, -1.f);
			FVector Downhill = G - N * FVector::DotProduct(G, N);
			if (Downhill.Normalize())
			{
				V += Downhill * SlideSlopeAccel * Dt * (1.f - N.Z) * 4.f;
			}
		}
	}
	Move->Velocity = V;

	// Slide hop: jump from the ground keeps speed plus a small boost.
	if ((bGround || CoyoteT > 0.f) && JumpBufferT > 0.f)
	{
		FVector Hop = Flat(Move->Velocity);
		const float Speed = Hop.Size();
		if (Speed > UE_KINDA_SMALL_NUMBER)
		{
			const float HopSpeed = FMath::Max(Speed, FMath::Min(Speed + SlideHopBoost, SlideHopMaxSpeed));
			Hop = Hop / Speed * HopSpeed;
			Move->Velocity.X = Hop.X;
			Move->Velocity.Y = Hop.Y;
		}
		EndSlide();
		DoJump();
		return;
	}

	if (GetHorizontalSpeed() < SlideMinKeep || SlideT > SlideMaxTime || !bCrouchHeld)
	{
		EndSlide();
	}
}

void AKineticCharacter::EndSlide()
{
	MoveState = EKineticMoveState::Normal;
	KMove()->bExternalVelocity = false;
	if (!bCrouchHeld)
	{
		UnCrouch();
	}
}

// Wall run -----------------------------------------------------------------------------------

bool AKineticCharacter::IsSameWall(const UPrimitiveComponent* A, const FVector& NA, const UPrimitiveComponent* B, const FVector& NB) const
{
	if (!A || !B || A != B)
	{
		return false;
	}
	return FVector::DotProduct(NA, NB) > 0.7f;
}

bool AKineticCharacter::IsBlockedWall(const UPrimitiveComponent* Comp, const FVector& N) const
{
	if (LockoutT > 0.f && IsSameWall(Comp, N, LockoutWall.Get(), LockoutNormal))
	{
		return true;
	}
	return IsSameWall(Comp, N, SpentWall.Get(), SpentNormal);
}

bool AKineticCharacter::WallCheck(bool bLatching, FVector& OutNormal, UPrimitiveComponent*& OutWall) const
{
	UWorld* World = GetWorld();
	if (!World)
	{
		return false;
	}

	const FVector From = GetFeet() + FVector(0.f, 0.f, WallRunRayHeight);
	const float Length = WallRunDetect + GetCapsuleComponent()->GetScaledCapsuleRadius();
	const FVector Right = FlatDir(GetActorRightVector());
	const FVector VDir = FlatDir(GetCharacterMovement()->Velocity);

	TArray<FVector, TInlineAllocator<8>> Dirs;
	if (MoveState == EKineticMoveState::WallRun && !WallNormal.IsNearlyZero())
	{
		Dirs.Add(-WallNormal);
	}
	if (!VDir.IsNearlyZero())
	{
		const FVector VRight = FVector::CrossProduct(FVector::UpVector, VDir);
		Dirs.Add(VRight);
		Dirs.Add(-VRight);
		Dirs.Add((VDir + VRight).GetSafeNormal());
		Dirs.Add((VDir - VRight).GetSafeNormal());
		Dirs.Add(VDir);
	}
	if (!Right.IsNearlyZero())
	{
		Dirs.Add(Right);
		Dirs.Add(-Right);
	}

	const float MaxDot = FMath::Sin(FMath::DegreesToRadians(WallRunMaxEntryAngleDeg));
	FCollisionQueryParams Params(SCENE_QUERY_STAT(KineticWallRun), false, this);

	float BestDist = TNumericLimits<float>::Max();
	bool bFound = false;
	for (const FVector& D : Dirs)
	{
		FHitResult Hit;
		if (!World->LineTraceSingleByChannel(Hit, From, From + D * Length, ECC_Visibility, Params))
		{
			continue;
		}
		UPrimitiveComponent* Comp = Hit.GetComponent();
		if (!Comp)
		{
			continue;
		}
		// Only near vertical surfaces count as walls.
		if (FMath::Abs(Hit.ImpactNormal.Z) > 0.3f)
		{
			continue;
		}
		if (bWallRunNeedsTag)
		{
			const AActor* HitOwner = Comp->GetOwner();
			if (!Comp->ComponentHasTag(TEXT("wallrun")) && !(HitOwner && HitOwner->ActorHasTag(TEXT("wallrun"))))
			{
				continue;
			}
		}
		const FVector N = FlatDir(Hit.ImpactNormal);
		if (N.IsNearlyZero())
		{
			continue;
		}
		const float Dist = FVector::DotProduct(From - Hit.ImpactPoint, N);
		if (Dist < 0.f || Dist > Length)
		{
			continue;
		}
		if (bLatching)
		{
			if (IsBlockedWall(Comp, N))
			{
				continue;
			}
			if (VDir.IsNearlyZero() || FMath::Abs(FVector::DotProduct(VDir, N)) > MaxDot)
			{
				continue;
			}
		}
		else if (CurrentWall.IsValid() && Comp != CurrentWall.Get() && IsBlockedWall(Comp, N))
		{
			continue;
		}
		if (Dist < BestDist)
		{
			BestDist = Dist;
			OutNormal = N;
			OutWall = Comp;
			bFound = true;
		}
	}
	return bFound;
}

void AKineticCharacter::SetWallRunPhysics(bool bOn)
{
	UKineticMovementComponent* Move = KMove();
	Move->bExternalVelocity = bOn;
	// Gravity is applied by hand during the run (hold, then dip).
	Move->GravityScale = bOn ? 0.f : SavedGravityScale;
}

void AKineticCharacter::LatchWall(const FVector& Normal, UPrimitiveComponent* Wall)
{
	UKineticMovementComponent* Move = KMove();
	MoveState = EKineticMoveState::WallRun;
	WallT = 0.f;
	bKickAvailable = true;
	GraceT = 0.f;
	CurrentWall = Wall;
	WallNormal = Normal;
	SpentWall.Reset();

	// Keep the incoming horizontal speed, turned along the wall, plus a small boost.
	const FVector H = Flat(Move->Velocity);
	const float Incoming = H.Size();
	FVector Along = H - Normal * FVector::DotProduct(H, Normal);
	Along.Z = 0.f;
	if (Along.SizeSquared() < 1.f)
	{
		const FVector Fwd = FlatDir(GetActorForwardVector());
		Along = Fwd - Normal * FVector::DotProduct(Fwd, Normal);
		Along.Z = 0.f;
	}
	RunDir = Along.GetSafeNormal();
	RunSpeedOnWall = Incoming + WallRunEntryBoost;

	// The press that started the run does not count as a kick.
	JumpBufferT = 0.f;
	SetWallRunPhysics(true);
}

void AKineticCharacter::TickWallRun(float Dt)
{
	UKineticMovementComponent* Move = KMove();

	if (JumpBufferT > 0.f && bKickAvailable)
	{
		WallKick();
		return;
	}

	bool bLetGo = bCrouchHeld;
	if (FVector::DotProduct(GetWishDir(), WallNormal) > WallRunLetGoDot)
	{
		bLetGo = true;
	}

	FVector NewNormal;
	UPrimitiveComponent* Wall = nullptr;
	const bool bHit = WallCheck(false, NewNormal, Wall);
	if (bLetGo || !bHit || Move->IsMovingOnGround() || WallT > WallRunMax)
	{
		EndWallRun();
		return;
	}

	CurrentWall = Wall;
	// Follow curved walls: re-project the run direction onto the new wall plane.
	FVector Along = RunDir - NewNormal * FVector::DotProduct(RunDir, NewNormal);
	Along.Z = 0.f;
	if (Along.SizeSquared() > UE_KINDA_SMALL_NUMBER)
	{
		RunDir = Along.GetSafeNormal();
	}
	WallNormal = NewNormal;

	WallT += Dt;

	RunSpeedOnWall = FMath::Max(RunSpeedOnWall - WallRunSpeedDecay * Dt, FMath::Min(RunSpeedOnWall, WallRunMinRunSpeed));
	const FVector H = RunDir * RunSpeedOnWall - WallNormal * WallRunStick;

	float VZ = Move->Velocity.Z;
	if (WallT < WallRunHold)
	{
		const float W = 1.f - FMath::Exp(-WallRunVerticalEase * Dt);
		VZ = FMath::Lerp(VZ, 0.f, W);
	}
	else
	{
		VZ -= KineticGravity * WallRunDipGravityScale * Dt;
	}
	Move->Velocity = FVector(H.X, H.Y, VZ);
}

void AKineticCharacter::EndWallRun()
{
	if (MoveState != EKineticMoveState::WallRun)
	{
		return;
	}
	UKineticMovementComponent* Move = KMove();
	if (bKickAvailable)
	{
		GraceT = WallJumpGrace;
	}
	SpentWall = CurrentWall;
	SpentNormal = WallNormal;
	if (!Move->IsMovingOnGround())
	{
		const FVector H = RunDir * RunSpeedOnWall + WallNormal * WallRunDropPush;
		Move->Velocity.X = H.X;
		Move->Velocity.Y = H.Y;
	}
	MoveState = EKineticMoveState::Normal;
	WallT = 0.f;
	SetWallRunPhysics(false);
}

void AKineticCharacter::WallKick()
{
	UKineticMovementComponent* Move = KMove();
	const FVector N = WallNormal;
	FVector Tangent = RunDir;
	if (Tangent.IsNearlyZero())
	{
		const FVector H = Flat(Move->Velocity);
		Tangent = (H - N * FVector::DotProduct(H, N)).GetSafeNormal2D();
	}
	const float ForwardSpeed = FMath::Max(WallKickForward, RunSpeedOnWall);
	const FVector KickH = Tangent * ForwardSpeed + N * WallKickOut;
	const float KickLen = KickH.Size();
	FVector KickDir = KickLen > UE_KINDA_SMALL_NUMBER ? KickH / KickLen : N;

	// Bias toward where you look, but never back into the wall.
	const FVector LookH = FlatDir(Camera->GetForwardVector());
	if (!LookH.IsNearlyZero())
	{
		FVector Blended = FMath::Lerp(KickDir, LookH, WallKickLookBlend);
		Blended.Z = 0.f;
		if (Blended.Normalize())
		{
			const float Out = FVector::DotProduct(Blended, N);
			if (Out < WallKickMinOutDot)
			{
				Blended += N * (WallKickMinOutDot - Out);
				Blended.Normalize();
			}
			KickDir = Blended;
		}
	}

	const FVector V = KickDir * KickLen;
	if (CurrentWall.IsValid())
	{
		LockoutWall = CurrentWall;
		LockoutNormal = N;
		LockoutT = WallRelatch;
	}
	SpentWall.Reset();
	bKickAvailable = false;
	GraceT = 0.f;
	JumpBufferT = 0.f;
	MoveState = EKineticMoveState::Normal;
	WallT = 0.f;
	SetWallRunPhysics(false);
	Move->Velocity = FVector(V.X, V.Y, WallKickUp);
	Move->SetMovementMode(MOVE_Falling);
}

// Mantle and vault ---------------------------------------------------------------------------

bool AKineticCharacter::TryStartTraversal()
{
	UWorld* World = GetWorld();
	UKineticMovementComponent* Move = KMove();
	if (!World)
	{
		return false;
	}

	const FVector Fwd = FlatDir(GetActorForwardVector());
	if (FVector::DotProduct(GetWishDir(), Fwd) <= 0.5f)
	{
		return false;
	}

	FCollisionQueryParams Params(SCENE_QUERY_STAT(KineticTraversal), false, this);
	const FVector Feet = GetFeet();

	// Chest ray: something must be in front of us.
	const FVector ChestFrom = Feet + FVector(0.f, 0.f, 100.f);
	FHitResult ChestHit;
	if (!World->LineTraceSingleByChannel(ChestHit, ChestFrom, ChestFrom + Fwd * 80.f, ECC_Visibility, Params))
	{
		// Low obstacles (vault boxes) sit below the chest, so also probe at the knee.
		const FVector KneeFrom = Feet + FVector(0.f, 0.f, 40.f);
		if (!World->LineTraceSingleByChannel(ChestHit, KneeFrom, KneeFrom + Fwd * 130.f, ECC_Visibility, Params))
		{
			return false;
		}
	}
	// Only a near vertical face counts, so ramps and slopes never start a mantle.
	if (FMath::Abs(ChestHit.ImpactNormal.Z) > 0.3f)
	{
		return false;
	}
	const float FrontDist = FVector::DotProduct(Flat(ChestHit.ImpactPoint - Feet), Fwd);

	// Down ray: find the top of the ledge just past the front face.
	const FVector Base = Feet + Fwd * (FrontDist + 10.f);
	FHitResult TopHit;
	if (!World->LineTraceSingleByChannel(TopHit, Base + FVector(0.f, 0.f, MantleHigh + 30.f), Base + FVector(0.f, 0.f, 25.f), ECC_Visibility, Params))
	{
		return false;
	}
	const float H = TopHit.ImpactPoint.Z - Feet.Z;
	if (H <= 30.f || H > MantleHigh || TopHit.ImpactNormal.Z <= 0.7f)
	{
		return false;
	}
	if (H > MantleLow && !bJumpHeld)
	{
		return false;
	}

	const float HalfHeight = GetCapsuleComponent()->GetScaledCapsuleHalfHeight();
	const float Radius = GetCapsuleComponent()->GetScaledCapsuleRadius();
	const float Speed = GetHorizontalSpeed();
	const FCollisionShape Capsule = FCollisionShape::MakeCapsule(Radius, HalfHeight);

	// Vault: a low, thin obstacle taken at speed. Scan for the far edge and a floor behind it.
	bool bVault = false;
	FVector VaultLanding = FVector::ZeroVector;
	if (H >= VaultMinHeight && H <= VaultMaxHeight && Speed >= VaultMinSpeed)
	{
		for (float Depth = 15.f; Depth <= VaultMaxDepth; Depth += 15.f)
		{
			const FVector Probe = Feet + Fwd * (FrontDist + Depth);
			FHitResult ProbeHit;
			const bool bTop = World->LineTraceSingleByChannel(ProbeHit, Probe + FVector(0.f, 0.f, H + 30.f), Probe + FVector(0.f, 0.f, H - 20.f), ECC_Visibility, Params);
			if (bTop)
			{
				continue;
			}
			const FVector Land = Feet + Fwd * (FrontDist + Depth + Radius + 15.f);
			FHitResult FloorHit;
			if (World->LineTraceSingleByChannel(FloorHit, Land + FVector(0.f, 0.f, H + 30.f), Land - FVector(0.f, 0.f, 60.f), ECC_Visibility, Params)
				&& FMath::Abs(FloorHit.ImpactPoint.Z - Feet.Z) <= 30.f)
			{
				const FVector Target = FloorHit.ImpactPoint + FVector(0.f, 0.f, HalfHeight + 2.f);
				if (!World->OverlapBlockingTestByChannel(Target, FQuat::Identity, ECC_Pawn, Capsule, Params))
				{
					bVault = true;
					VaultLanding = Target;
				}
			}
			break;
		}
	}

	FVector Target;
	if (bVault)
	{
		Target = VaultLanding;
	}
	else
	{
		Target = TopHit.ImpactPoint + Fwd * 40.f + FVector(0.f, 0.f, HalfHeight + 5.f);
		if (World->OverlapBlockingTestByChannel(Target, FQuat::Identity, ECC_Pawn, Capsule, Params))
		{
			return false;
		}
	}

	MoveState = bVault ? EKineticMoveState::Vault : EKineticMoveState::Mantle;
	TravStart = GetActorLocation();
	TravTarget = Target;
	TravForward = Fwd;
	TravAlpha = 0.f;
	TravDuration = bVault ? VaultTime : MantleDuration;
	TravPeakZ = Feet.Z + H + VaultClearance + HalfHeight;
	if (bVault)
	{
		TravExitSpeed = Speed * VaultSpeedKeep;
	}
	else
	{
		TravExitSpeed = Speed >= MantleSpeedMin ? FMath::Max(Speed * MantleExitSpeedKeep, WalkSpeed) : 0.f;
	}

	Move->bExternalVelocity = true;
	Move->Velocity = FVector::ZeroVector;
	Move->SetMovementMode(MOVE_Flying);
	return true;
}

void AKineticCharacter::TickTraversal(float Dt)
{
	UKineticMovementComponent* Move = KMove();
	TravAlpha = FMath::Min(TravAlpha + Dt / FMath::Max(TravDuration, 0.01f), 1.f);
	const float A = TravAlpha;

	FVector Pos;
	if (MoveState == EKineticMoveState::Vault)
	{
		Pos = FMath::Lerp(TravStart, TravTarget, A);
		const float Lift = FMath::Max(0.f, static_cast<float>(TravPeakZ - FMath::Max(TravStart.Z, TravTarget.Z)));
		Pos.Z += Lift * FMath::Sin(UE_PI * A);
	}
	else
	{
		// Mantle: rise first, then move over the top.
		const float Up = 1.f - FMath::Square(1.f - FMath::Min(A * 1.5f, 1.f));
		const float Over = FMath::SmoothStep(0.f, 1.f, FMath::Max(0.f, (A - 0.3f) / 0.7f));
		Pos.X = FMath::Lerp(TravStart.X, TravTarget.X, Over);
		Pos.Y = FMath::Lerp(TravStart.Y, TravTarget.Y, Over);
		Pos.Z = FMath::Lerp(TravStart.Z, TravTarget.Z, Up);
	}
	SetActorLocation(Pos, false, nullptr, ETeleportType::TeleportPhysics);
	Move->Velocity = FVector::ZeroVector;

	if (A >= 1.f)
	{
		MoveState = EKineticMoveState::Normal;
		Move->bExternalVelocity = false;
		Move->SetMovementMode(MOVE_Falling);
		Move->Velocity = TravForward * TravExitSpeed;
	}
}

// Camera -------------------------------------------------------------------------------------

void AKineticCharacter::OnStartCrouch(float HalfHeightAdjust, float ScaledHalfHeightAdjust)
{
	Super::OnStartCrouch(HalfHeightAdjust, ScaledHalfHeightAdjust);
	// The capsule centre dropped, so lift the camera by the same amount and ease it down.
	EyeOffset += ScaledHalfHeightAdjust;
}

void AKineticCharacter::OnEndCrouch(float HalfHeightAdjust, float ScaledHalfHeightAdjust)
{
	Super::OnEndCrouch(HalfHeightAdjust, ScaledHalfHeightAdjust);
	EyeOffset -= ScaledHalfHeightAdjust;
}

void AKineticCharacter::UpdateCamera(float Dt)
{
	// Self heal: a non-finite value here would break the view matrix every frame from then on.
	if (!FMath::IsFinite(EyeOffset)) { EyeOffset = EyeHeightStand - StandHalfHeight; }
	if (!FMath::IsFinite(BaseRoll)) { BaseRoll = 0.f; }
	if (!FMath::IsFinite(WallRollAmount)) { WallRollAmount = 0.f; }
	if (!FMath::IsFinite(CurrentFOV)) { CurrentFOV = BaseFOV; }
	if (AController* C = GetController())
	{
		const FRotator CR = C->GetControlRotation();
		if (CR.ContainsNaN() || !FMath::IsFinite(CR.Pitch) || !FMath::IsFinite(CR.Yaw) || !FMath::IsFinite(CR.Roll))
		{
			UE_LOG(LogTemp, Warning, TEXT("KINETIC: control rotation was not finite (%s), resetting it."), *CR.ToString());
			const float SafeYaw = FMath::IsFinite(GetActorRotation().Yaw) ? GetActorRotation().Yaw : 0.f;
			C->SetControlRotation(FRotator(0.f, SafeYaw, 0.f));
		}
	}

	// Eye height
	const float HalfHeight = GetCapsuleComponent()->GetScaledCapsuleHalfHeight();
	const float EyeFromFeet = bIsCrouched ? EyeHeightLow : EyeHeightStand;
	const float TargetEye = EyeFromFeet - HalfHeight;
	EyeOffset = FMath::Lerp(EyeOffset, TargetEye, 1.f - FMath::Exp(-EyeLerpRate * Dt));
	Camera->SetRelativeLocation(FVector(0.f, 0.f, EyeOffset + CamDip));

	// Roll: slide lean, then the wall run lean on top.
	const float SlideRoll = MoveState == EKineticMoveState::Slide ? SlideCameraRollDeg : 0.f;
	BaseRoll = FMath::Lerp(BaseRoll, SlideRoll, 1.f - FMath::Exp(-CameraRollRate * Dt));

	if (MoveState == EKineticMoveState::WallRun)
	{
		WallRollAmount = FMath::Min(WallRollAmount + Dt / FMath::Max(WallRunRollInTime, 0.001f), 1.f);
	}
	else
	{
		WallRollAmount = FMath::Max(WallRollAmount - Dt / FMath::Max(WallRunRollOutTime, 0.001f), 0.f);
	}
	const float Eased = FMath::SmoothStep(0.f, 1.f, WallRollAmount);

	float Roll = BaseRoll;
	if (Eased > 0.f)
	{
		// Unreal roll: positive tilts the view to the right.
		const FVector CamRight = FlatDir(Camera->GetRightVector());
		const float WallOnRight = FMath::Clamp<float>(FVector::DotProduct(CamRight, -WallNormal), -1.f, 1.f);
		const float Sign = bWallRunRollTowardWall ? 1.f : -1.f;
		const float WallRoll = Sign * WallRunCameraRollDeg * WallOnRight;
		Roll = FMath::Lerp(BaseRoll, WallRoll, Eased);
	}

	Roll += StrafeRoll;
	const FRotator Control = GetControlRotation();
	Camera->SetWorldRotation(FRotator(Control.Pitch, Control.Yaw, Roll));

	// FOV: speed kick, wall run kick, ADS zoom and the per shot punch.
	const float SpeedT = FMath::Clamp((GetHorizontalSpeed() - WalkSpeed) / FMath::Max(RunSpeed - WalkSpeed, 1.f), 0.f, 1.f);
	float Target = BaseFOV + SprintFOVKick * SpeedT + WallRunFOVKick * Eased;
	if (Carbine)
	{
		Target *= FMath::Lerp(1.f, Carbine->AdsFovMult, Carbine->GetAdsAlpha());
		Target += Carbine->GetFovPunch();
	}
	if (Tablet)
	{
		Target -= Tablet->FovPullDeg * Tablet->GetRaise();
	}
	CurrentFOV = FMath::Lerp(CurrentFOV, Target, 1.f - FMath::Exp(-FOVSmooth * Dt));
	if (!FMath::IsFinite(CurrentFOV))
	{
		CurrentFOV = BaseFOV;
	}
	CurrentFOV = FMath::Clamp(CurrentFOV, 20.f, 150.f);
	Camera->SetFieldOfView(CurrentFOV);
}
