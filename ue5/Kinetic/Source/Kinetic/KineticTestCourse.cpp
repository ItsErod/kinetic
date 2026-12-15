#include "KineticTestCourse.h"

#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	struct FCourseBlock
	{
		const TCHAR* Name;
		FVector CenterM;  // meters
		FVector SizeM;    // meters
		FRotator Rotation;
		bool bTarget;
	};

	// X is forward from the spawn, Y is right, Z is up. The engine cube is 1 m, so size = scale.
	const FCourseBlock CourseBlocks[] = {
		{ TEXT("Floor"),          FVector(0.f, 0.f, -0.5f),   FVector(120.f, 120.f, 1.f), FRotator::ZeroRotator, false },

		// Wall run corridor, 6 m wide, 24 m long: run in, jump, hold Space, kick wall to wall.
		{ TEXT("CorridorLeft"),   FVector(26.f, -3.2f, 2.5f), FVector(24.f, 0.4f, 5.f),   FRotator::ZeroRotator, false },
		{ TEXT("CorridorRight"),  FVector(26.f, 3.2f, 2.5f),  FVector(24.f, 0.4f, 5.f),   FRotator::ZeroRotator, false },

		// One long wall to test the camera lean on both sides (run it facing each way).
		{ TEXT("LongWall"),       FVector(20.f, -16.f, 3.f),  FVector(36.f, 0.4f, 6.f),   FRotator::ZeroRotator, false },

		// Vault boxes, 0.9 and 1.0 m tall, thin.
		{ TEXT("VaultLow"),       FVector(10.f, 10.f, 0.45f), FVector(0.6f, 3.f, 0.9f),   FRotator::ZeroRotator, false },
		{ TEXT("VaultHigh"),      FVector(18.f, 10.f, 0.5f),  FVector(0.6f, 3.f, 1.0f),   FRotator::ZeroRotator, false },

		// Mantle ledges: 1.1 m climbs on its own, 2.0 m needs Space held.
		{ TEXT("MantleLow"),      FVector(10.f, 16.f, 0.55f), FVector(3.f, 3.f, 1.1f),    FRotator::ZeroRotator, false },
		{ TEXT("MantleHigh"),     FVector(18.f, 16.f, 1.f),   FVector(3.f, 3.f, 2.f),     FRotator::ZeroRotator, false },

		// Slide ramp going down toward the spawn, plus a platform at the top.
		{ TEXT("RampTopDeck"),    FVector(-24.f, 10.f, 1.4f), FVector(6.f, 4.f, 0.4f),    FRotator::ZeroRotator, false },
		{ TEXT("SlideRamp"),      FVector(-14.3f, 10.f, 0.7f),FVector(14.f, 4.f, 0.4f),   FRotator(-6.f, 0.f, 0.f), false },

		// Range: a backstop and six targets at 15 and 30 m behind the spawn.
		{ TEXT("RangeBackstop"),  FVector(-45.f, -12.f, 2.f), FVector(1.f, 20.f, 4.f),    FRotator::ZeroRotator, false },
		{ TEXT("Target1"),        FVector(-15.f, -16.f, 1.4f),FVector(0.5f, 0.5f, 0.5f),  FRotator::ZeroRotator, true },
		{ TEXT("Target2"),        FVector(-15.f, -12.f, 1.4f),FVector(0.5f, 0.5f, 0.5f),  FRotator::ZeroRotator, true },
		{ TEXT("Target3"),        FVector(-15.f, -8.f, 1.4f), FVector(0.5f, 0.5f, 0.5f),  FRotator::ZeroRotator, true },
		{ TEXT("Target4"),        FVector(-30.f, -16.f, 1.4f),FVector(0.5f, 0.5f, 0.5f),  FRotator::ZeroRotator, true },
		{ TEXT("Target5"),        FVector(-30.f, -12.f, 1.4f),FVector(0.5f, 0.5f, 0.5f),  FRotator::ZeroRotator, true },
		{ TEXT("Target6"),        FVector(-30.f, -8.f, 1.4f), FVector(0.5f, 0.5f, 0.5f),  FRotator::ZeroRotator, true },
	};
}

AKineticTestCourse::AKineticTestCourse()
{
	PrimaryActorTick.bCanEverTick = false;

	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	Root->SetMobility(EComponentMobility::Movable);
	SetRootComponent(Root);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));

	for (const FCourseBlock& B : CourseBlocks)
	{
		UStaticMeshComponent* Mesh = CreateDefaultSubobject<UStaticMeshComponent>(B.Name);
		Mesh->SetMobility(EComponentMobility::Movable);
		Mesh->SetupAttachment(Root);
		if (CubeMesh.Succeeded())
		{
			Mesh->SetStaticMesh(CubeMesh.Object);
		}
		Mesh->SetRelativeLocation(B.CenterM * 100.f);
		Mesh->SetRelativeRotation(B.Rotation);
		Mesh->SetRelativeScale3D(B.SizeM);
		if (B.bTarget)
		{
			Mesh->ComponentTags.Add(TEXT("kinetic_target"));
		}
		Blocks.Add(Mesh);
	}
}
