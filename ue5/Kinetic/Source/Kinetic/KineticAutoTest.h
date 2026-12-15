#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "KineticAutoTest.generated.h"

class AKineticCharacter;

/**
 * Scripted test run for recordings. Start the game with -KineticAutoTest and the game mode spawns this. It drives the
 * player through the test course on a fixed timeline: look around, run, wall run along the long wall, aim and empty a
 * magazine at the range targets (empty reload), hip fire, tactical reload, then a run and slide. Then it quits.
 *
 * Tools/record-test.ps1 runs it with -benchmark -fps=30 -dumpmovie at 854x480 and turns the frames into a clip.
 * On the rooftops (-KineticMap=Rooftops) it runs a shorter route of its own instead.
 * Every phase is logged as "KINETIC TEST: <phase>" so a run can be checked from the log alone.
 */
UCLASS()
class KINETIC_API AKineticAutoTest : public AActor
{
	GENERATED_BODY()

public:
	AKineticAutoTest();
	virtual void Tick(float DeltaSeconds) override;

	/** Total length of the script in seconds. */
	UPROPERTY(EditAnywhere, Category = "Kinetic")
	float Duration = 29.2f;

	/** Quit the game when the script ends. */
	UPROPERTY(EditAnywhere, Category = "Kinetic")
	bool bQuitAtEnd = true;

private:
	void Phase(const TCHAR* Name);
	void Place(AKineticCharacter* C, const FVector& Location, float Yaw);
	/** The rooftop route (-KineticMap=Rooftops): billboard wall run across a gap, skyline pan, helipad, data roof, fall and respawn. */
	bool TickRooftops(AKineticCharacter* C, float Dt, FVector2D& Move, bool& bJump);
	/** The extraction round on the rooftops, after the tour. Returns false when finished. */
	bool TickExtraction(AKineticCharacter* C, float Dt, FVector2D& Move, bool& bFire, bool& bAim);
	void LookAt(AKineticCharacter* C, const FVector& Target, float Dt, float Rate);
	float ExT = 0.f;
	int32 ExStep = 0;

	float T = 0.f;
	int32 Step = 0;
	FString LastPhase;
	bool bDone = false;
};
