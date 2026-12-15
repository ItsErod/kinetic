#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "KineticTestCourse.generated.h"

class UStaticMeshComponent;

/**
 * Drop this in an empty level to get a grey box test course built from engine cubes:
 * a floor, a wall run corridor, a single long wall for left and right runs, vault boxes,
 * a low and a high mantle ledge, a slide ramp, and a small range with pop up targets.
 * You spawn at the origin facing +X. It is only for feel testing, not for the look.
 */
UCLASS()
class KINETIC_API AKineticTestCourse : public AActor
{
	GENERATED_BODY()

public:
	AKineticTestCourse();

	UPROPERTY(VisibleAnywhere, Category = "Kinetic")
	TObjectPtr<USceneComponent> Root;

	UPROPERTY(VisibleAnywhere, Category = "Kinetic")
	TArray<TObjectPtr<UStaticMeshComponent>> Blocks;
};
