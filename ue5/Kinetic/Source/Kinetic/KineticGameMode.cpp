#include "KineticGameMode.h"

#include "KineticCharacter.h"
#include "KineticHUD.h"

AKineticGameMode::AKineticGameMode()
{
	DefaultPawnClass = AKineticCharacter::StaticClass();
	HUDClass = AKineticHUD::StaticClass();
}
