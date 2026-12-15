#include "KineticGameMode.h"

#include "KineticAutoTest.h"
#include "KineticCharacter.h"
#include "KineticHUD.h"
#include "KineticExtractionRound.h"
#include "KineticRooftopMap.h"
#include "KineticSoldier.h"
#include "KineticTestCourse.h"

#include "Components/DirectionalLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/ExponentialHeightFog.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Engine/SkyLight.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/Controller.h"
#include "GameFramework/PlayerStart.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "Kismet/GameplayStatics.h"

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

	// Which map: the grey box test course (default) or the megacity rooftops.
	FString MapName = UGameplayStatics::ParseOption(OptionsString, TEXT("Map"));
	FParse::Value(FCommandLine::Get(), TEXT("KineticMap="), MapName);
	bRooftops = MapName.Equals(TEXT("Rooftops"), ESearchCase::IgnoreCase);

	if (bRooftops)
	{
		if (AKineticRooftopMap* Map = World->SpawnActor<AKineticRooftopMap>(AKineticRooftopMap::StaticClass(), FTransform::Identity, Params))
		{
			Map->Build();
			if (AKineticExtractionRound* Round = World->SpawnActor<AKineticExtractionRound>(AKineticExtractionRound::StaticClass(), FTransform::Identity, Params))
			{
				Round->Init(Map);
			}
			DemoSpawnLocation = Map->GetPlayerSpawn().GetLocation();
			DemoSpawnRotation = Map->GetPlayerSpawn().Rotator();
		}
		SunRotation = SunsetRotation;
	}
	else if (bSpawnDemoCourse && !TActorIterator<AKineticTestCourse>(World))
	{
		World->SpawnActor<AKineticTestCourse>(AKineticTestCourse::StaticClass(), FTransform::Identity, Params);
	}

	if (bSpawnDemoSoldiers && !TActorIterator<AKineticSoldier>(World))
	{
		SpawnSoldiers(World);
	}

	if (FParse::Param(FCommandLine::Get(), TEXT("KineticAutoTest")))
	{
		World->SpawnActor<AKineticAutoTest>(AKineticAutoTest::StaticClass(), FTransform::Identity, Params);
		UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: auto test spawned"));
	}

	SpawnLighting(World, Params);
}

void AKineticGameMode::SpawnSoldiers(UWorld* World)
{
	{
		struct FSoldierSpot { const TCHAR* Callsign; EKineticTeam Team; FVector Loc; float Yaw; FVector Patrol; EKineticSoldierStyle Style = EKineticSoldierStyle::Patrol; };
		// Rooftops: Kestrel on their roof (R5) and the helipad tower, Bastion on R1 and R2. Rook takes the billboard
		// gap as a wall run, Kite slides along the Kestrel roof.
		const FSoldierSpot RoofSpots[] = {
			{ TEXT("Vex"),    EKineticTeam::Kestrel, FVector(-3800.f, -200.f, 10.f),  0.f,   FVector::ZeroVector },
			{ TEXT("Harrow"), EKineticTeam::Kestrel, FVector(-400.f, -3300.f, 700.f), 90.f,  FVector::ZeroVector },
			{ TEXT("Kite"),   EKineticTeam::Kestrel, FVector(-4300.f, -1400.f, 10.f), 0.f,   FVector(0.f, 2000.f, 0.f), EKineticSoldierStyle::Slider },
			{ TEXT("Anvil"),  EKineticTeam::Bastion, FVector(3000.f, -600.f, -190.f), 180.f, FVector(0.f, 1200.f, 0.f) },
			{ TEXT("Moss"),   EKineticTeam::Bastion, FVector(800.f, -600.f, 110.f),   180.f, FVector::ZeroVector },
			{ TEXT("Rook"),   EKineticTeam::Bastion, FVector(200.f, 1180.f, 110.f),   0.f,   FVector(3200.f, 0.f, 0.f), EKineticSoldierStyle::WallRunner },
		};
		// Test course: Kestrel downrange behind the targets, Bastion around the vault boxes and in the wall run corridor.
		const FSoldierSpot CourseSpots[] = {
			{ TEXT("Vex"),    EKineticTeam::Kestrel, FVector(-2300.f, -1450.f, 100.f), 0.f,   FVector::ZeroVector },
			{ TEXT("Harrow"), EKineticTeam::Kestrel, FVector(-2300.f, -1000.f, 100.f), 0.f,   FVector::ZeroVector },
			{ TEXT("Kite"),   EKineticTeam::Kestrel, FVector(-2600.f, -400.f, 100.f),  0.f,   FVector(0.f, -1500.f, 0.f), EKineticSoldierStyle::Slider },
			{ TEXT("Anvil"),  EKineticTeam::Bastion, FVector(600.f, 400.f, 100.f),     180.f, FVector(0.f, 900.f, 0.f) },
			{ TEXT("Moss"),   EKineticTeam::Bastion, FVector(1300.f, -700.f, 100.f),   180.f, FVector::ZeroVector },
			// Rook runs the long wall's north face (y -15.8 m) from x 6 m to 34 m and back.
			{ TEXT("Rook"),   EKineticTeam::Bastion, FVector(600.f, -1300.f, 100.f),   0.f,   FVector(2800.f, 0.f, 0.f), EKineticSoldierStyle::WallRunner },
		};
		for (const FSoldierSpot& S : (bRooftops ? TArrayView<const FSoldierSpot>(RoofSpots) : TArrayView<const FSoldierSpot>(CourseSpots)))
		{
			const FTransform T(FRotator(0.f, S.Yaw, 0.f), S.Loc);
			if (AKineticSoldier* Sol = World->SpawnActorDeferred<AKineticSoldier>(AKineticSoldier::StaticClass(), T, nullptr, nullptr, ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn))
			{
				Sol->Callsign = S.Callsign;
				Sol->Team = S.Team;
				Sol->PatrolOffset = S.Patrol;
				Sol->Style = S.Style;
				Sol->FinishSpawning(T);
			}
		}
	}

}

void AKineticGameMode::SpawnLighting(UWorld* World, const FActorSpawnParameters& Params)
{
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
			if (bRooftops)
			{
				// Golden hour: the atmosphere reddens the low sun; a warm tint and a bit more strength keep it gold.
				SunComp->SetLightColor(FLinearColor(1.f, 0.62f, 0.34f));
				SunComp->SetIntensity(7.f);
			}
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
		// On the rooftops the fog sits at street level so the city below fades into haze.
		const FTransform FogAt(FVector(0.f, 0.f, bRooftops ? -6000.f : 0.f));
		if (AExponentialHeightFog* Fog = World->SpawnActor<AExponentialHeightFog>(AExponentialHeightFog::StaticClass(), FogAt, Params))
		{
			if (bRooftops)
			{
				UExponentialHeightFogComponent* F = Fog->GetComponent();
				F->SetFogDensity(0.02f);
				F->SetFogHeightFalloff(0.35f);
				F->SetFogInscatteringColor(FLinearColor(0.55f, 0.32f, 0.18f));
				F->SetStartDistance(8000.f);
			}
		}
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
