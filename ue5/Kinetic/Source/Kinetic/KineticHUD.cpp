#include "KineticHUD.h"

#include "KineticCarbineComponent.h"
#include "KineticCharacter.h"

#include "Engine/Canvas.h"
#include "Engine/Engine.h"

void AKineticHUD::DrawOutlinedRect(float X, float Y, float W, float H, const FLinearColor& Color)
{
	DrawRect(FLinearColor(0.f, 0.f, 0.f, 0.75f), X - 1.f, Y - 1.f, W + 2.f, H + 2.f);
	DrawRect(Color, X, Y, W, H);
}

void AKineticHUD::DrawHUD()
{
	Super::DrawHUD();
	if (!Canvas)
	{
		return;
	}

	const AKineticCharacter* Character = Cast<AKineticCharacter>(GetOwningPawn());
	const UKineticCarbineComponent* Gun = Character ? Character->GetCarbine() : nullptr;

	const float CX = Canvas->ClipX * 0.5f;
	const float CY = Canvas->ClipY * 0.5f;
	const FLinearColor White(0.95f, 0.95f, 0.92f, 1.f);

	// Crosshair: hidden while aiming, gap opens with spread.
	const float Ads = Gun ? Gun->GetAdsAlpha() : 0.f;
	if (Ads < 0.5f)
	{
		const float Spread = Gun ? Gun->GetCurrentSpreadDeg() : 0.f;
		const float Gap = 6.f + Spread * 6.f;
		const float Len = 7.f;
		const float Thick = 2.f;
		DrawOutlinedRect(CX - 1.f, CY - 1.f, 2.f, 2.f, White);
		DrawOutlinedRect(CX - Thick * 0.5f, CY - Gap - Len, Thick, Len, White);
		DrawOutlinedRect(CX - Thick * 0.5f, CY + Gap, Thick, Len, White);
		DrawOutlinedRect(CX - Gap - Len, CY - Thick * 0.5f, Len, Thick, White);
		DrawOutlinedRect(CX + Gap, CY - Thick * 0.5f, Len, Thick, White);
	}

	// Hit marker: four short diagonal strokes.
	if (Gun && Gun->GetHitMarkerAlpha() > 0.f)
	{
		const FLinearColor Hit(1.f, 1.f, 1.f, Gun->GetHitMarkerAlpha());
		const float In = 6.f;
		const float Out = 13.f;
		DrawLine(CX - Out, CY - Out, CX - In, CY - In, Hit, 2.f);
		DrawLine(CX + Out, CY - Out, CX + In, CY - In, Hit, 2.f);
		DrawLine(CX - Out, CY + Out, CX - In, CY + In, Hit, 2.f);
		DrawLine(CX + Out, CY + Out, CX + In, CY + In, Hit, 2.f);
	}

	UFont* Font = GEngine ? GEngine->GetMediumFont() : nullptr;
	if (!Font)
	{
		return;
	}

	// Ammo, bottom right.
	if (Gun)
	{
		const FString AmmoText = Gun->IsReloading()
			? FString(TEXT("RELOADING"))
			: FString::Printf(TEXT("%d / %d"), Gun->GetAmmo(), Gun->MagSize);
		DrawText(AmmoText, White, Canvas->ClipX - 220.f, Canvas->ClipY - 80.f, Font, 1.5f);
	}

	// Speed and move state, top left.
	if (bShowDebugText && Character)
	{
		const float SpeedMs = Character->GetHorizontalSpeed() / 100.f;
		const FString Info = FString::Printf(TEXT("%.1f m/s   %s"), SpeedMs, *Character->GetMoveStateName());
		DrawText(Info, White, 40.f, 40.f, Font, 1.2f);
	}
}
