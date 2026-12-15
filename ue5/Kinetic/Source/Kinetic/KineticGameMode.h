#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "KineticGameMode.generated.h"

/**
 * Spawns the KINETIC test character and HUD. Set as the project default in DefaultEngine.ini.
 *
 * So the demo plays on any map with no editor setup, it also:
 *  - spawns the grey box test course if the level has none,
 *  - spawns a sun, sky atmosphere, real time sky light and height fog if the level has no sun,
 *  - spawns the player at DemoSpawn when the level has no PlayerStart.
 */
UCLASS()
class KINETIC_API AKineticGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AKineticGameMode();

	virtual void StartPlay() override;
	virtual void RestartPlayer(AController* NewPlayer) override;

	UPROPERTY(EditAnywhere, Category = "Kinetic|Demo")
	bool bSpawnDemoCourse = true;

	/** Three Kestrel and three Bastion contractors on the test course. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic")
	bool bSpawnDemoSoldiers = true;

	UPROPERTY(EditAnywhere, Category = "Kinetic|Demo")
	bool bSpawnDemoLighting = true;

	/** Used only when the level has no PlayerStart. 1 m above the course floor, facing the corridor. */
	UPROPERTY(EditAnywhere, Category = "Kinetic|Demo")
	FVector DemoSpawnLocation = FVector(0.f, 0.f, 100.f);

	UPROPERTY(EditAnywhere, Category = "Kinetic|Demo")
	FRotator DemoSpawnRotation = FRotator::ZeroRotator;

	/** Sun angle for the spawned sun. Low pitch gives long shadows and more visible bounce light. */
	UPROPERTY(EditAnywhere, Category = "Kinetic|Demo")
	FRotator SunRotation = FRotator(-35.f, 40.f, 0.f);

	/** Golden hour sun for the rooftops (decision 5): low, warm, behind the skyline to the east. */
	UPROPERTY(EditAnywhere, Category = "Kinetic|Demo")
	FRotator SunsetRotation = FRotator(-4.5f, 200.f, 0.f);

	/** True when this match runs on the megacity rooftops (-KineticMap=Rooftops or ?Map=Rooftops). */
	bool IsRooftops() const { return bRooftops; }

private:
	void SpawnDemoWorld();
	void SpawnSoldiers(UWorld* World);
	void SpawnLighting(UWorld* World, const FActorSpawnParameters& Params);
	bool bRooftops = false;
};
