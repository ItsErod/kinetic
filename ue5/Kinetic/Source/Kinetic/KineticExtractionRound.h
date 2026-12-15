#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "KineticExtractionRound.generated.h"

class AKineticHUD;
class AKineticRooftopMap;
class AKineticSoldier;
class AKineticVtol;
class UMaterialInstanceDynamic;
class UStaticMeshComponent;

UENUM()
enum class EKineticRoundStage : uint8
{
	Retrieve,   // get to the data drive at the server hut and download it
	Carry,      // carry the drive across the rooftops to the helipad
	Hold,       // on the pad: the VTOL is inbound, then hovers until the pad is clear
	Landing,    // pad clear: the VTOL comes down
	Landed,     // board it
	Extracted,  // round won; the VTOL leaves and the round resets
};

/**
 * The data extraction round on the rooftops (design decisions 7 and 8), played as Bastion.
 *
 *  1 RETRIEVE  Download the data drive at the server hut on the data roof (stand by it for DownloadTime).
 *  2 CARRY     Take it across the roofs to the helipad tower. Falling off drops it: it goes back to the hut.
 *  3 HOLD      Reaching the pad calls the VTOL (VtolEta seconds out). It flies in on tilted rotors, converts to hover
 *              and waits over the pad while any Kestrel contractor stands on it (CONTESTED) or you are off it.
 *  4 LANDING   Pad clear and you on it: it comes down.
 *  5 BOARD     Get to the door. EXTRACTED: it lifts off and leaves; the round resets after ResetDelay.
 *
 * Kestrel contractors downed during the round come back at the Kestrel roof (decision 11), so the pad can be cleared.
 * Drives the goggle HUD (objective line, markers), the wrist tablet log and its OBJECTIVES page.
 * Tunables in [/Script/Kinetic.KineticExtractionRound] in Game.ini.
 */
UCLASS(Config = Game)
class KINETIC_API AKineticExtractionRound : public AActor
{
	GENERATED_BODY()

public:
	AKineticExtractionRound();

	void Init(AKineticRooftopMap* InMap);
	virtual void Tick(float DeltaSeconds) override;

	EKineticRoundStage GetStage() const { return Stage; }
	FString GetStageLine() const;
	float GetRoundTime() const { return RoundT; }
	int32 GetExtractions() const { return Extractions; }
	AKineticVtol* GetVtol() const { return Vtol; }
	FVector GetDrivePoint() const { return DriveHome; }
	FVector GetPadCentre() const { return PadCentre; }
	/** Names of the Kestrel contractors on the pad right now (empty when clear). */
	FString GetContestNames() const { return ContestNames; }

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float DownloadTime = 3.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float DownloadRadius = 260.f;

	/** Seconds from calling the VTOL to it hovering over the pad. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float VtolEta = 20.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float LandTime = 5.f;

	/** The pad zone (cm, around the pad centre) that you must hold and Kestrel must not stand in. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float PadRadius = 1000.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float BoardRadius = 700.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float BoardTime = 1.2f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|Round")
	float ResetDelay = 9.f;

private:
	void SetStage(EKineticRoundStage NewStage);
	void ResetRound();
	void UpdateHud(float Dt);
	void FlyVtol(float Dt);
	bool PlayerOnPad(const APawn* P) const;
	AKineticHUD* Hud() const;

	UPROPERTY(Transient)
	TObjectPtr<AKineticRooftopMap> Map;

	UPROPERTY(Transient)
	TObjectPtr<AKineticVtol> Vtol;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UStaticMeshComponent> Table;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UStaticMeshComponent> Drive;

	UPROPERTY(VisibleAnywhere)
	TObjectPtr<UStaticMeshComponent> DriveGlow;

	UPROPERTY(Transient)
	TObjectPtr<UMaterialInstanceDynamic> GlowMat;

	EKineticRoundStage Stage = EKineticRoundStage::Retrieve;
	float StageT = 0.f;
	float RoundT = 0.f;
	float Download = 0.f;
	float BoardT = 0.f;
	float FlightT = 0.f;
	float Descent = 0.f;
	int32 Extractions = 0;
	FString ContestNames;
	FString LastContest;

	FVector DriveHome = FVector::ZeroVector;
	FVector PadCentre = FVector::ZeroVector;
	FVector VtolStart = FVector::ZeroVector;
	FVector HoverPoint = FVector::ZeroVector;
	FVector DepartPoint = FVector::ZeroVector;
	FVector LiftPoint = FVector::ZeroVector;
	float ApproachYaw = 0.f;
};
