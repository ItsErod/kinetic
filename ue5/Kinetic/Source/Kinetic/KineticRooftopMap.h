#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "KineticRooftopMap.generated.h"

class UInstancedStaticMeshComponent;
class UMaterialInterface;
class UStaticMesh;

/**
 * KINETIC megacity rooftops (design decisions 2 and 5): five playable roofs 60 m above the street at golden hour, built
 * at runtime from instanced boxes so it needs no level asset.
 *
 *   R1 Bastion spawn (0, 0, top 0 m)        R2 east roof (34, 2, top -2 m), across a 9 m gap with a billboard to wall run
 *   R3 data roof (36, -26, top -5 m)        with the server hut holding the data drive (decision 7), reached by a beam
 *   R4 helipad tower (0, -36, top +6 m)     helipad for the VTOL hold (decision 8), up a skybridge ramp from R1
 *   R5 Kestrel spawn (-36, -6, top -1 m)    across a 9 m gap with a shaft wall to wall run and a crane beam to balance on
 *
 * Around it, a ring of skyline towers with lit windows and a street far below. Falling past KillZ puts the player
 * straight back at the team spot (decision 11).
 */
UCLASS()
class KINETIC_API AKineticRooftopMap : public AActor
{
	GENERATED_BODY()

public:
	AKineticRooftopMap();

	/** Builds every roof, prop and skyline tower. Call once, right after spawning. */
	void Build();

	virtual void Tick(float DeltaSeconds) override;

	FTransform GetPlayerSpawn() const { return FTransform(FRotator(0.f, 0.f, 0.f), FVector(-800.f, 0.f, 110.f)); }
	/** Centre of the helipad surface. */
	FVector GetHelipad() const { return FVector(0.f, -3700.f, 614.f); }
	/** Centre of the server hut's footprint on the data roof (roof level). */
	FVector GetDataHut() const { return FVector(3600.f, -2800.f, -500.f); }

	/** Below this height (cm) the player is put back at the team spot. */
	UPROPERTY(EditAnywhere, Category = "Kinetic|Rooftops")
	float KillZ = -2500.f;

	/** Street level (cm) and skyline layout. */
	UPROPERTY(EditAnywhere, Category = "Kinetic|Rooftops")
	float StreetZ = -6000.f;

	UPROPERTY(EditAnywhere, Category = "Kinetic|Rooftops")
	int32 SkylineSeed = 2077;

	UPROPERTY(EditAnywhere, Category = "Kinetic|Rooftops")
	int32 SkylineTowers = 150;

private:
	UInstancedStaticMeshComponent* Layer(FName Key);
	/** A box by its centre and size in metres. */
	void Box(FName LayerKey, const FVector& CenterM, const FVector& SizeM, const FRotator& Rot = FRotator::ZeroRotator);
	/** A cylinder standing on its base, metres. */
	void Cyl(FName LayerKey, const FVector& BaseM, float DiameterM, float HeightM);
	/** A building from the street to a roof at TopM, with a roof slab and parapets (gaps given as edge ranges). */
	void Building(const FVector2D& CenterM, const FVector2D& SizeM, float TopM, const TArray<FVector4>& ParapetGaps = {});
	void Props();
	void Skyline();

	UPROPERTY(Transient)
	TMap<FName, TObjectPtr<UInstancedStaticMeshComponent>> MeshLayers;

	UPROPERTY(Transient)
	TObjectPtr<UStaticMesh> Cube;

	UPROPERTY(Transient)
	TObjectPtr<UStaticMesh> Cylinder;

	bool bBuilt = false;
};
