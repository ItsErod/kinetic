#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "KineticGameMode.generated.h"

/** Spawns the KINETIC test character and HUD. Set as the project default in DefaultEngine.ini. */
UCLASS()
class KINETIC_API AKineticGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AKineticGameMode();
};
