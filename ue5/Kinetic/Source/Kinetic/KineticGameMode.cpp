#include "KineticGameMode.h"

#include "KineticAutoTest.h"
#include "KineticCharacter.h"
#include "KineticHUD.h"
#include "KineticTestCourse.h"

#include "Components/DirectionalLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/ExponentialHeightFog.h"
#include "Engine/SkyLight.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/Controller.h"
#include "GameFramework/PlayerStart.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"

AKineticGameMode::AKineticGameMode()
{
	DefaultPawnClass = AKineticCharacter::StaticClass();
	HUDClass = AKineticHUD::StaticClass();
}

void AKineticGameMode::StartPlay()
{
	// Spawn before Super so the new actors get BeginPlay with everything else.
	SpawnDemoWorld();
	Super::StartPlay();
}

void AKineticGameMode::SpawnDemoWorld()
{
	UWorld* World = GetWorld();
	if (!World)
	{
		return;
	}

	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;

	if (bSpawnDemoCourse && !TActorIterator<AKineticTestCourse>(World))
	{
		World->SpawnActor<AKineticTestCourse>(AKineticTestCourse::StaticClass(), FTransform::Identity, Params);
	}

	if (FParse::Param(FCommandLine::Get(), TEXT("KineticAutoTest")))
	{
		World->SpawnActor<AKineticAutoTest>(AKineticAutoTest::StaticClass(), FTransform::Identity, Params);
		UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: auto test spawned"));
	}

	if (!bSpawnDemoLighting || TActorIterator<ADirectionalLight>(World))
	{
		return; // The level already has its own lighting.
	}

	if (ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(ADirectionalLight::StaticClass(), FTransform(SunRotation), Params))
	{
		if (UDirectionalLightComponent* SunComp = Cast<UDirectionalLightComponent>(Sun->GetLightComponent()))
		{
			SunComp->SetMobility(EComponentMobility::Movable);
			SunComp->SetAtmosphereSunLight(true);
		}
	}

	if (!TActorIterator<ASkyAtmosphere>(World))
	{
		World->SpawnActor<ASkyAtmosphere>(ASkyAtmosphere::StaticClass(), FTransform::Identity, Params);
	}

	if (!TActorIterator<ASkyLight>(World))
	{
		if (ASkyLight* Sky = World->SpawnActor<ASkyLight>(ASkyLight::StaticClass(), FTransform::Identity, Params))
		{
			if (USkyLightComponent* SkyComp = Sky->GetLightComponent())
			{
				SkyComp->SetMobility(EComponentMobility::Movable);
				// Real time capture picks up the sky atmosphere so Lumen gets proper sky light.
				SkyComp->bRealTimeCapture = true;
				SkyComp->MarkRenderStateDirty();
				SkyComp->RecaptureSky();
			}
		}
	}

	if (!TActorIterator<AExponentialHeightFog>(World))
	{
		World->SpawnActor<AExponentialHeightFog>(AExponentialHeightFog::StaticClass(), FTransform::Identity, Params);
	}
}

void AKineticGameMode::RestartPlayer(AController* NewPlayer)
{
	if (!IsValid(NewPlayer))
	{
		return;
	}
	// With no PlayerStart, the engine falls back to the world origin, which is inside the floor.
	AActor* Start = FindPlayerStart(NewPlayer);
	if (Start && Start->IsA<APlayerStart>())
	{
		Super::RestartPlayer(NewPlayer);
		return;
	}
	RestartPlayerAtTransform(NewPlayer, FTransform(DemoSpawnRotation, DemoSpawnLocation));
}
