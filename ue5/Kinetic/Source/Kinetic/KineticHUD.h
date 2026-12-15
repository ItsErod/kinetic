#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "KineticHUD.generated.h"

class AKineticCharacter;
class UKineticCarbineComponent;

/** A world point shown on the goggle HUD with its distance, clamped to the lens edge when off screen. */
USTRUCT()
struct FKineticHudMarker
{
	GENERATED_BODY()

	FName Id;
	FVector Location = FVector::ZeroVector;
	FString Label;
	FLinearColor Color = FLinearColor::White;
	bool bPulse = false;
};

/**
 * Goggle HUD (design decision 6): the HUD is projected inside the soldier's goggles, so every element is laid out flat
 * in lens space and then bent by a gentle barrel curve, fading toward the lens edge, with a dark goggle rim around the
 * view. Elements:
 *  - compass tape across the top, bowed with the lens, with objective bearings on it,
 *  - ammo as an arc of rounds bottom right, with the count and the reload state,
 *  - speed gauge bottom left (m/s and move state, for tuning the parkour; Settings > speed readout),
 *  - objective markers (data, helipad) with distance, clamped to the lens edge when off screen,
 *  - a red tag on the last enemy you hit (the smart grenade's target), friendly callsigns over Bastion heads,
 *  - crosshair and hit marker in the centre, flat.
 * Tunables live in [/Script/Kinetic.KineticHUD] in Game.ini.
 */
UCLASS(Config = Game)
class KINETIC_API AKineticHUD : public AHUD
{
	GENERATED_BODY()

public:
	virtual void BeginPlay() override;
	virtual void DrawHUD() override;

	void SetMarker(FName Id, const FVector& Location, const FString& Label, const FLinearColor& Color, bool bPulse = false);
	void ClearMarker(FName Id);

	/** Big centred message under the compass for a few seconds ("DATA SECURED", "VTOL INBOUND"). */
	void Flash(const FString& Text, const FLinearColor& Color, float Seconds = 2.5f);

	/** The current objective line under the compass, with an optional progress bar (0..1, or negative for none). */
	void SetObjective(const FString& Line, const FLinearColor& Color, float Progress = -1.f);

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Kinetic|HUD")
	bool bShowDebugText = true;

	/** Barrel bend of the projection: 0 is flat, 0.12 is a strong bend. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float Curve = 0.07f;

	/** Lens radius where HUD elements start to fade, and where they are gone (1 is the middle of the screen edges). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float FadeStart = 1.f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float FadeEnd = 1.45f;

	/** Goggle rim: the view darkens from RimStart to RimEnd up to RimDark opacity. 0 opacity hides the rim. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float RimStart = 0.88f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float RimEnd = 1.42f;

	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float RimDark = 0.78f;

	/** Projection colour and overall opacity. */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	FLinearColor Ink = FLinearColor(0.62f, 0.93f, 1.f, 0.9f);

	/** Friendly callsigns show within this range (cm). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float FriendTagRange = 4000.f;

	/** The last hit enemy stays tagged this long (s). */
	UPROPERTY(Config, EditAnywhere, Category = "Kinetic|HUD")
	float TagTime = 6.f;

private:
	/** Lens space (x right, y down, 1 = half the screen height) to screen pixels, through the barrel curve. */
	FVector2D Warp(const FVector2D& L) const;
	/** Screen pixels back to lens space (inverse of Warp, for projected world points). */
	FVector2D Unwarp(const FVector2D& Screen) const;
	/** Elliptical lens radius: 1 at the middle of each screen edge. */
	float LensRadius(const FVector2D& L) const;
	float Fade(const FVector2D& L) const;

	void LensLine(const FVector2D& A, const FVector2D& B, const FLinearColor& C, float Thick = 1.5f, int32 Steps = 6);
	void LensText(const FString& Text, const FVector2D& L, const FLinearColor& C, float Scale = 1.f, bool bCentre = true, bool bBig = false);
	void LensQuad(const FVector2D& Centre, const FVector2D& Half, const FLinearColor& C);
	void LensDiamond(const FVector2D& L, float R, const FLinearColor& C, bool bFilled);

	void DrawRim();
	void DrawCompass(const AKineticCharacter* Ch, float Alpha);
	void DrawAmmo(const UKineticCarbineComponent* Gun, float Alpha);
	void DrawGrenades(const AKineticCharacter* Ch, float Alpha);
	void DrawSpeed(const AKineticCharacter* Ch, float Alpha);
	void DrawMarkers(float Alpha);
	void DrawTags(const UKineticCarbineComponent* Gun, float Alpha);
	void DrawCentre(const UKineticCarbineComponent* Gun);
	void DrawFlash(float Alpha);
	void DrawObjective(float Alpha);

	/** Projects a world point to lens space. False when behind the camera. */
	bool ToLens(const FVector& World, FVector2D& OutLens) const;
	FVector ViewLocation() const;

	void DrawOutlinedRect(float X, float Y, float W, float H, const FLinearColor& Color);

	UPROPERTY(Transient)
	TArray<FKineticHudMarker> Markers;

	TWeakObjectPtr<AActor> TaggedEnemy;
	float TaggedAt = -100.f;

	FString ObjectiveLine;
	FLinearColor ObjectiveColor = FLinearColor::White;
	float ObjectiveProgress = -1.f;

	FString FlashText;
	FLinearColor FlashColor = FLinearColor::White;
	float FlashUntil = -1.f;

	float Aspect = 16.f / 9.f;
	float HalfH = 540.f;
	FVector2D ScreenCentre = FVector2D::ZeroVector;
	float AmmoShown = 30.f;
};
