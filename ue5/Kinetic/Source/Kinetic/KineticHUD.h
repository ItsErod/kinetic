#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "KineticHUD.generated.h"

/**
 * Debug HUD for the test: a dot plus four ticks with a dark outline (hidden while aiming),
 * a hit marker, ammo, and your speed and move state so you can tune movement by the numbers.
 */
UCLASS()
class KINETIC_API AKineticHUD : public AHUD
{
	GENERATED_BODY()

public:
	virtual void DrawHUD() override;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|HUD")
	bool bShowDebugText = true;

private:
	void DrawOutlinedRect(float X, float Y, float W, float H, const FLinearColor& Color);
};
