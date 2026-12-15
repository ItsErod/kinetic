#include "KineticAutoTest.h"

#include "KineticCarbineComponent.h"
#include "KineticCharacter.h"
#include "KineticExtractionRound.h"
#include "KineticGameMode.h"
#include "KineticVtol.h"
#include "KineticSmartGrenade.h"
#include "KineticSoldier.h"
#include "KineticTablet.h"

#include "Camera/CameraComponent.h"
#include "EngineUtils.h"

#include "Engine/World.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"
#include "Kismet/GameplayStatics.h"
#include "Misc/App.h"

AKineticAutoTest::AKineticAutoTest()
{
	PrimaryActorTick.bCanEverTick = true;
	// After the character, so our input lands before its next tick reads it.
	PrimaryActorTick.TickGroup = TG_PrePhysics;
}

void AKineticAutoTest::Phase(const TCHAR* Name)
{
	if (LastPhase != Name)
	{
		LastPhase = Name;
		UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: %s at %.2f s"), Name, T);
	}
}

void AKineticAutoTest::Place(AKineticCharacter* C, const FVector& Location, float Yaw)
{
	C->SetActorLocation(Location, false, nullptr, ETeleportType::ResetPhysics);
	C->GetCharacterMovement()->Velocity = FVector::ZeroVector;
	if (AController* Ctrl = C->GetController())
	{
		Ctrl->SetControlRotation(FRotator(0.f, Yaw, 0.f));
	}
}

void AKineticAutoTest::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (bDone)
	{
		return;
	}
	AKineticCharacter* C = Cast<AKineticCharacter>(UGameplayStatics::GetPlayerPawn(this, 0));
	if (!C)
	{
		return;
	}
	const float Dt = DeltaSeconds;
	T += Dt;

	// Defaults each frame: nothing held unless the phase below says so.
	FVector2D Move = FVector2D::ZeroVector;
	bool bJump = false, bCrouch = false, bFire = false, bAim = false;

	const AKineticGameMode* GM = GetWorld()->GetAuthGameMode<AKineticGameMode>();
	if (GM && GM->IsRooftops())
	{
		const bool bGoing = T < 17.5f ? TickRooftops(C, Dt, Move, bJump) : TickExtraction(C, Dt, Move, bFire, bAim);
		if (!bGoing)
		{
			return;
		}
	}
	// Long wall face is at y = -15.8 m; start just off it, facing down its length (+X), wall on the left.
	else if (T < 1.2f)
	{
		Phase(TEXT("idle look"));
		if (Step == 0) { Place(C, FVector(150.f, -1500.f, 100.f), 0.f); ++Step; }
		C->TestLook(FVector2D(FMath::Sin(T * 4.f) * 40.f * Dt, 0.f));
	}
	else if (T < 2.3f)
	{
		Phase(TEXT("run"));
		Move = FVector2D(-0.15f, 1.f);
	}
	else if (T < 4.4f)
	{
		Phase(TEXT("wall run"));
		Move = FVector2D(-0.3f, 1.f);
		bJump = true;
	}
	else if (T < 5.4f)
	{
		Phase(TEXT("drop off the wall"));
		Move = FVector2D(0.f, 1.f);
	}
	else if (T < 6.0f)
	{
		Phase(TEXT("aim at range"));
		if (Step == 1)
		{
			Place(C, FVector(0.f, -1000.f, 100.f), 180.f);
			++Step;
			// Aim at Harrow's chest so every recording shows hit reactions and a ragdoll death.
			for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
			{
				if (It->Callsign == TEXT("Harrow") && C->GetController())
				{
					const FVector Eye = C->GetActorLocation() + FVector(0.f, 0.f, C->GetCamera()->GetRelativeLocation().Z);
					const FVector Chest = It->GetMesh()->GetBoneLocation(TEXT("spine_03"));
					const FRotator R = (Chest - Eye).Rotation();
					C->GetController()->SetControlRotation(FRotator(R.Pitch, R.Yaw, 0.f));
					UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: aiming at Harrow, pitch %.1f yaw %.1f, %.0f m"), R.Pitch, R.Yaw, (Chest - Eye).Size() / 100.f);
				}
			}
		}
		bAim = true;
	}
	else if (T < 8.6f)
	{
		Phase(TEXT("ADS full auto, empty the mag"));
		bAim = true;
		bFire = true;
		// Pull down against the recoil and sweep across the targets.
		C->TestLook(FVector2D(FMath::Sin((T - 6.f) * 2.4f) * 6.f * Dt, -5.5f * Dt));
	}
	else if (T < 11.2f)
	{
		Phase(TEXT("empty reload"));
	}
	else if (T < 11.9f)
	{
		Phase(TEXT("hip fire burst"));
		bFire = true;
		C->TestLook(FVector2D(0.f, -8.f * Dt));
	}
	else if (T < 14.0f)
	{
		Phase(TEXT("tactical reload"));
		if (Step == 2) { C->TestReload(); ++Step; }
	}
	else if (T < 14.6f)
	{
		Phase(TEXT("turn"));
		C->TestLook(FVector2D(180.f / 0.6f * Dt, 0.f));
	}
	else if (T < 16.0f)
	{
		Phase(TEXT("run and slide"));
		Move = FVector2D(0.f, 1.f);
		bCrouch = T > 15.3f;
	}
	else if (T < 18.5f)
	{
		// Close look at a Bastion contractor (Moss stands at 13 m, -7 m facing the spawn).
		Phase(TEXT("soldier close-up"));
		if (Step == 3) { Place(C, FVector(1010.f, -620.f, 100.f), -15.f); ++Step; }
		// Hold Moss in the slide pose, then the wall run pose, then let him go.
		for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
		{
			if (It->Callsign == TEXT("Moss"))
			{
				It->DebugPose = T < 16.9f ? 1 : (T < 17.8f ? 2 : 0);
			}
		}
		C->TestLook(FVector2D(FMath::Sin((T - 16.f) * 1.5f) * 10.f * Dt, -3.f * Dt));
	}
	else if (T < 24.6f)
	{
		// Wrist tablet: raise, walk every tab while strolling at half speed, change a loadout part, lower.
		UKineticTabletComponent* Tab = C->GetTablet();
		if (Step == 4) { Place(C, FVector(400.f, -1000.f, 100.f), 180.f); if (Tab) { Tab->Raise(); } ++Step; }
		const float TT = T - 18.5f;
		const int32 Want = FMath::Clamp((int32)((TT - 0.7f) / 0.6f), 0, 7);
		if (Tab && TT > 0.7f && (int32)Tab->GetTab() != Want)
		{
			Tab->SetTab((EKineticTabletTab)Want);
			if (Want == (int32)EKineticTabletTab::Settings) { Tab->NavRow(1); Tab->NavValue(1); Tab->NavValue(-1); }
		}
		if (Tab && TT > 5.6f && Tab->IsUp()) { Tab->Lower(); }
		Phase(TT < 0.7f ? TEXT("tablet raise") : (TT < 5.6f ? TEXT("tablet pages") : TEXT("tablet lower")));
		Move = FVector2D(0.f, TT > 0.7f && TT < 3.f ? 0.6f : 0.f);
	}
	else if (T < Duration)
	{
		// Smart grenade: tag Vex with one aimed shot, then throw well off to the side; the grenade must curve onto him.
		Phase(TEXT("smart grenade"));
		const float TT = T - 24.6f;
		AKineticSoldier* Vex = nullptr;
		for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
		{
			if (It->Callsign == TEXT("Vex")) { Vex = *It; }
		}
		if (Step == 5 && Vex && C->GetController())
		{
			Place(C, FVector(0.f, -1000.f, 100.f), 180.f);
			const FVector Eye = C->GetActorLocation() + FVector(0.f, 0.f, C->GetCamera()->GetRelativeLocation().Z);
			const FRotator R = (Vex->GetMesh()->GetBoneLocation(TEXT("spine_03")) - Eye).Rotation();
			C->GetController()->SetControlRotation(FRotator(R.Pitch, R.Yaw, 0.f));
			++Step;
		}
		bAim = TT < 0.9f;
		bFire = TT > 0.45f && TT < 0.52f;
		if (TT > 0.9f && TT < 1.3f)
		{
			C->TestLook(FVector2D(40.f * Dt, 8.f * Dt));  // swing off target and up before throwing
		}
		if (Step == 6 && TT > 1.35f)
		{
			const AActor* Lock = C->GetGrenadeLock();
			UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: grenade lock %s"), Lock ? *Cast<AKineticSoldier>(Lock)->Callsign : TEXT("none"));
			C->ThrowGrenade();
			++Step;
		}
		if (Step == 7)
		{
			for (TActorIterator<AKineticSmartGrenade> It(GetWorld()); It; ++It)
			{
				if (It->HasExploded() && Vex)
				{
					UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: grenade burst %.1f m from Vex, Vex %s"),
						FVector::Dist(It->GetActorLocation(), Vex->GetActorLocation()) / 100.f, Vex->IsDead() ? TEXT("down") : TEXT("standing"));
					++Step;
				}
			}
		}
	}
	else
	{
		Phase(TEXT("done"));
		bDone = true;
		C->TestSetMove(FVector2D::ZeroVector);
		C->TestSetJump(false);
		C->TestSetCrouch(false);
		C->TestSetFire(false);
		C->TestSetAim(false);
		if (UKineticCarbineComponent* Gun = C->GetCarbine())
		{
			UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: ammo at end %d"), Gun->GetAmmo());
		}
		if (bQuitAtEnd)
		{
			FPlatformMisc::RequestExit(false, TEXT("KineticAutoTest"));
		}
		return;
	}

	C->TestSetMove(Move);
	C->TestSetJump(bJump);
	C->TestSetCrouch(bCrouch);
	C->TestSetFire(bFire);
	C->TestSetAim(bAim);
}

bool AKineticAutoTest::TickRooftops(AKineticCharacter* C, float Dt, FVector2D& Move, bool& bJump)
{
	if (T < 1.5f)
	{
		Phase(TEXT("rooftop look"));
		if (Step == 0) { Place(C, FVector(-800.f, 0.f, 110.f), 0.f); ++Step; }
		C->TestLook(FVector2D(FMath::Sin(T * 2.f) * 30.f * Dt, 0.f));
	}
	else if (T < 2.4f)
	{
		// North edge of the Bastion roof, the billboard on the right, the 9 m gap to the east roof ahead.
		Phase(TEXT("roof run"));
		if (Step == 1) { Place(C, FVector(700.f, 1170.f, 110.f), 0.f); ++Step; }
		Move = FVector2D(0.1f, 1.f);
	}
	else if (T < 4.6f)
	{
		Phase(TEXT("billboard wall run"));
		Move = FVector2D(0.3f, 1.f);
		bJump = true;
	}
	else if (T < 5.6f)
	{
		Phase(TEXT("land on the east roof"));
		Move = FVector2D(0.f, 1.f);
		if (Step == 2 && T > 5.5f)
		{
			UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: after the gap at %s"), *C->GetActorLocation().ToString());
			++Step;
		}
	}
	else if (T < 9.6f)
	{
		Phase(TEXT("skyline pan"));
		if (Step == 3) { Place(C, FVector(300.f, 300.f, 110.f), 90.f); ++Step; }
		C->TestLook(FVector2D(90.f * Dt, FMath::Sin((T - 5.6f) * 1.6f) * 4.f * Dt));
	}
	else if (T < 12.f)
	{
		Phase(TEXT("helipad"));
		if (Step == 4) { Place(C, FVector(-900.f, -2700.f, 710.f), -45.f); ++Step; }
		C->TestLook(FVector2D(12.f * Dt, -6.f * Dt));
	}
	else if (T < 14.f)
	{
		Phase(TEXT("data roof"));
		if (Step == 5) { Place(C, FVector(2850.f, -1750.f, -390.f), -55.f); ++Step; }
		Move = FVector2D(0.f, T < 13.f ? 0.5f : 0.f);
	}
	else if (T < 17.5f)
	{
		Phase(TEXT("fall and respawn"));
		if (Step == 6) { Place(C, FVector(1950.f, 400.f, 150.f), 0.f); ++Step; }
		if (Step == 7 && C->GetActorLocation().Z > 50.f && C->GetActorLocation().X < -500.f)
		{
			UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: respawned at %s"), *C->GetActorLocation().ToString());
			++Step;
		}
	}
	return true;
}

void AKineticAutoTest::LookAt(AKineticCharacter* C, const FVector& Target, float Dt, float Rate)
{
	if (AController* Ctrl = C->GetController())
	{
		const FVector Eye = C->GetActorLocation() + FVector(0.f, 0.f, C->GetCamera()->GetRelativeLocation().Z);
		const FRotator Want = (Target - Eye).Rotation();
		const FRotator Now = Ctrl->GetControlRotation();
		Ctrl->SetControlRotation(Rate <= 0.f ? FRotator(Want.Pitch, Want.Yaw, 0.f) : FMath::RInterpTo(Now, FRotator(Want.Pitch, Want.Yaw, 0.f), Dt, Rate));
	}
}

bool AKineticAutoTest::TickExtraction(AKineticCharacter* C, float Dt, FVector2D& Move, bool& bFire, bool& bAim)
{
	AKineticExtractionRound* Round = nullptr;
	for (TActorIterator<AKineticExtractionRound> It(GetWorld()); It; ++It) { Round = *It; }
	ExT += Dt;
	auto Next = [this]() { ++ExStep; ExT = 0.f; };
	auto Stuck = [this](float Limit, const TCHAR* What)
	{
		if (ExT > Limit)
		{
			UE_LOG(LogTemp, Warning, TEXT("KINETIC TEST: extraction stuck at %s"), What);
			ExStep = 99;
		}
	};
	const EKineticRoundStage St = Round ? Round->GetStage() : EKineticRoundStage::Extracted;
	switch (ExStep)
	{
	case 0:
		Phase(TEXT("extraction: download"));
		if (!Round) { ExStep = 99; break; }
		if (ExT <= Dt)
		{
			Round->VtolEta = 9.f;  // a shorter flight for the recording
			Place(C, Round->GetDrivePoint() + FVector(0.f, 150.f, 100.f), -90.f);
		}
		LookAt(C, Round->GetDrivePoint() + FVector(0.f, 0.f, 100.f), Dt, 6.f);
		if (St == EKineticRoundStage::Carry) { UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: data secured at %.1f s"), T); Next(); }
		Stuck(8.f, TEXT("download"));
		break;
	case 1:
		Phase(TEXT("extraction: escape to the pad"));
		if (ExT <= Dt) { Place(C, FVector(0.f, -2450.f, 720.f), -90.f); }
		Move = FVector2D(0.f, 1.f);
		if (St == EKineticRoundStage::Hold) { UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: on the pad, VTOL called at %.1f s"), T); Next(); }
		Stuck(5.f, TEXT("escape"));
		break;
	case 2:
	{
		Phase(TEXT("extraction: clear the LZ"));
		AKineticSoldier* Foe = nullptr;
		for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
		{
			if (It->Team == EKineticTeam::Kestrel && !It->IsDead() && FVector::Dist2D(It->GetActorLocation(), Round->GetPadCentre()) < Round->PadRadius
				&& FMath::Abs(It->GetActorLocation().Z - Round->GetPadCentre().Z) < 400.f)
			{
				Foe = *It;
			}
		}
		if (Foe)
		{
			LookAt(C, Foe->GetMesh()->GetBoneLocation(TEXT("spine_03")), Dt, ExT < 0.4f ? 10.f : 0.f);
			bAim = true;
			bFire = ExT > 0.4f;
		}
		else if (ExT > 0.3f)
		{
			UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: LZ clear at %.1f s"), T);
			Next();
		}
		if (C->GetCarbine() && C->GetCarbine()->GetAmmo() == 0) { C->TestReload(); }
		Stuck(10.f, TEXT("clearing the LZ"));
		break;
	}
	case 3:
		Phase(TEXT("extraction: hold the pad"));
		if (Round->GetVtol()) { LookAt(C, Round->GetVtol()->GetActorLocation() + FVector(0.f, 0.f, 300.f), Dt, 3.f); }
		if (St == EKineticRoundStage::Landed) { UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: VTOL landed at %.1f s"), T); Next(); }
		Stuck(30.f, TEXT("holding the pad"));
		break;
	case 4:
		Phase(TEXT("extraction: board"));
		if (Round->GetVtol()) { LookAt(C, Round->GetVtol()->GetActorLocation() + FVector(0.f, 0.f, 200.f), Dt, 8.f); }
		Move = FVector2D(0.f, 1.f);
		if (St == EKineticRoundStage::Extracted) { UE_LOG(LogTemp, Log, TEXT("KINETIC TEST: extracted at %.1f s, round time %.1f s"), T, Round->GetRoundTime()); Next(); }
		Stuck(6.f, TEXT("boarding"));
		break;
	case 5:
		Phase(TEXT("extraction: extracted"));
		if (Round->GetVtol()) { LookAt(C, Round->GetVtol()->GetActorLocation(), Dt, 4.f); }
		if (ExT > 5.f) { ExStep = 99; }
		break;
	default:
		Phase(TEXT("done"));
		bDone = true;
		C->TestSetMove(FVector2D::ZeroVector);
		C->TestSetJump(false);
		C->TestSetFire(false);
		C->TestSetAim(false);
		if (bQuitAtEnd)
		{
			FPlatformMisc::RequestExit(false, TEXT("KineticAutoTest"));
		}
		return false;
	}
	return true;
}
