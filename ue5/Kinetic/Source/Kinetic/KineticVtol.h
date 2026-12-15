#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "KineticVtol.generated.h"

class UMaterialInstanceDynamic;
class UPointLightComponent;
class UStaticMeshComponent;

/**
 * The escape VTOL (design decision 18): an original near-future tilt-rotor in Bastion colours. A boxy fuselage with
 * a glazed nose and rear ramp, a high straight wing, a V tail, and two wingtip engine pods that tilt from straight up
 * (hover) to straight forward (cruise). Built from engine primitives, so it needs no imported art.
 *
 * It has no flight logic of its own: the extraction round flies it (SetActorLocation/Rotation) and sets the pod tilt.
 * The VTOL spins its rotors, blinks its nav lights and lowers its gear by itself.
 * The actor origin is where the gear touches the ground.
 */
UCLASS()
class KINETIC_API AKineticVtol : public AActor
{
	GENERATED_BODY()

public:
	AKineticVtol();
	virtual void BeginPlay() override;
	virtual void Tick(float DeltaSeconds) override;

	/** Pod tilt: 0 straight up (hover), 1 straight forward (cruise). */
	void SetTilt(float InTilt) { Tilt = FMath::Clamp(InTilt, 0.f, 1.f); }
	void SetGear(bool bDown) { bGearDown = bDown; }

	/** Rotor speed in revolutions per second. */
	UPROPERTY(EditAnywhere, Category = "Kinetic|VTOL")
	float RotorRps = 4.5f;

private:
	UStaticMeshComponent* Part(USceneComponent* Parent, const TCHAR* Name, bool bCyl, const FVector& CenterM, const FVector& SizeM,
		const FRotator& Rot, int32 MatSlot);

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<USceneComponent> Root;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<USceneComponent> PodL;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<USceneComponent> PodR;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<USceneComponent> RotorL;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<USceneComponent> RotorR;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<USceneComponent> Gear;

	UPROPERTY(Transient)
	TArray<TObjectPtr<UStaticMeshComponent>> Parts;

	/** Material slot per part: 0 body, 1 dark, 2 glass, 3 team blue, 4 rotor blur, 5 red light, 6 green light, 7 white light, 8 blade. */
	TArray<int32> PartSlots;

	UPROPERTY(Transient)
	TArray<TObjectPtr<UMaterialInstanceDynamic>> Mats;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UPointLightComponent> Strobe;

	float Tilt = 1.f;
	float ShownTilt = 1.f;
	bool bGearDown = false;
	float GearT = 0.f;
	float Spin = 0.f;
	float Age = 0.f;
};
