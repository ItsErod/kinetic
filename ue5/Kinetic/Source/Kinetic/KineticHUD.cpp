#include "KineticHUD.h"

#include "KineticCarbineComponent.h"
#include "KineticCharacter.h"
#include "KineticSoldier.h"
#include "KineticTablet.h"

#include "CanvasItem.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "EngineUtils.h"
#include "Camera/PlayerCameraManager.h"
#include "GameFramework/PlayerController.h"

namespace
{
	FLinearColor WithAlpha(FLinearColor C, float A)
	{
		C.A *= A;
		return C;
	}

	const FLinearColor Amber(1.f, 0.72f, 0.25f, 1.f);
	const FLinearColor Threat(1.f, 0.24f, 0.18f, 1.f);
	const FLinearColor Friend(0.35f, 0.6f, 1.f, 1.f);
}

void AKineticHUD::BeginPlay()
{
	Super::BeginPlay();
}

void AKineticHUD::SetObjective(const FString& Line, const FLinearColor& Color, float Progress)
{
	ObjectiveLine = Line;
	ObjectiveColor = Color;
	ObjectiveProgress = Progress;
}

void AKineticHUD::SetMarker(FName Id, const FVector& Location, const FString& Label, const FLinearColor& Color, bool bPulse)
{
	for (FKineticHudMarker& M : Markers)
	{
		if (M.Id == Id)
		{
			M.Location = Location;
			M.Label = Label;
			M.Color = Color;
			M.bPulse = bPulse;
			return;
		}
	}
	FKineticHudMarker M;
	M.Id = Id;
	M.Location = Location;
	M.Label = Label;
	M.Color = Color;
	M.bPulse = bPulse;
	Markers.Add(M);
}

void AKineticHUD::ClearMarker(FName Id)
{
	Markers.RemoveAll([Id](const FKineticHudMarker& M) { return M.Id == Id; });
}

void AKineticHUD::Flash(const FString& Text, const FLinearColor& Color, float Seconds)
{
	FlashText = Text;
	FlashColor = Color;
	FlashUntil = GetWorld()->GetTimeSeconds() + Seconds;
}

// ---------------------------------------------------------------------------------------------------------------------
// Lens space

float AKineticHUD::LensRadius(const FVector2D& L) const
{
	return FVector2D(L.X / Aspect, L.Y).Size();
}

FVector2D AKineticHUD::Warp(const FVector2D& L) const
{
	const float R2 = FMath::Square(L.X / Aspect) + FMath::Square(L.Y);
	return ScreenCentre + L * (1.f - Curve * R2) * HalfH;
}

FVector2D AKineticHUD::Unwarp(const FVector2D& Screen) const
{
	const FVector2D S = (Screen - ScreenCentre) / HalfH;
	FVector2D L = S;
	for (int32 i = 0; i < 5; ++i)
	{
		const float R2 = FMath::Square(L.X / Aspect) + FMath::Square(L.Y);
		L = S / FMath::Max(1.f - Curve * R2, 0.2f);
	}
	return L;
}

float AKineticHUD::Fade(const FVector2D& L) const
{
	return 1.f - FMath::SmoothStep(FadeStart, FadeEnd, LensRadius(L));
}

void AKineticHUD::LensLine(const FVector2D& A, const FVector2D& B, const FLinearColor& C, float Thick, int32 Steps)
{
	FVector2D Prev = Warp(A);
	for (int32 i = 1; i <= Steps; ++i)
	{
		const FVector2D L = FMath::Lerp(A, B, (float)i / Steps);
		const FVector2D P = Warp(L);
		FCanvasLineItem Line(Prev, P);
		Line.SetColor(WithAlpha(C, Fade(L)));
		Line.LineThickness = Thick;
		Line.BlendMode = SE_BLEND_Translucent;
		Canvas->DrawItem(Line);
		Prev = P;
	}
}

void AKineticHUD::LensText(const FString& Text, const FVector2D& L, const FLinearColor& C, float Scale, bool bCentre, bool bBig)
{
	UFont* Font = GEngine ? (bBig ? GEngine->GetLargeFont() : GEngine->GetMediumFont()) : nullptr;
	if (!Font)
	{
		return;
	}
	// Text shrinks slightly toward the lens edge, as a projection onto a curved lens would.
	const float R2 = FMath::Square(L.X / Aspect) + FMath::Square(L.Y);
	// Sized to the screen height, with a floor so it stays readable on small windows.
	const float S = Scale * FMath::Clamp(HalfH / 540.f, 1.f, 2.5f) * (bBig ? 0.85f : 0.75f) * (1.f - Curve * R2 * 0.8f);
	FCanvasTextItem Item(Warp(L), FText::FromString(Text), Font, WithAlpha(C, Fade(L)));
	Item.Scale = FVector2D(S, S);
	Item.bCentreX = bCentre;
	Item.bCentreY = true;
	Item.EnableShadow(FLinearColor(0.f, 0.f, 0.f, 0.55f * C.A * Fade(L)), FVector2D(1.f, 1.f));
	Item.BlendMode = SE_BLEND_Translucent;
	Canvas->DrawItem(Item);
}

void AKineticHUD::LensQuad(const FVector2D& C, const FVector2D& H, const FLinearColor& Col)
{
	const FVector2D P0 = Warp(C + FVector2D(-H.X, -H.Y));
	const FVector2D P1 = Warp(C + FVector2D(H.X, -H.Y));
	const FVector2D P2 = Warp(C + FVector2D(H.X, H.Y));
	const FVector2D P3 = Warp(C + FVector2D(-H.X, H.Y));
	const FLinearColor K = WithAlpha(Col, Fade(C));
	TArray<FCanvasUVTri> Tris;
	FCanvasUVTri T;
	T.V0_Color = T.V1_Color = T.V2_Color = K;
	T.V0_Pos = P0; T.V1_Pos = P1; T.V2_Pos = P2;
	Tris.Add(T);
	T.V0_Pos = P0; T.V1_Pos = P2; T.V2_Pos = P3;
	Tris.Add(T);
	FCanvasTriangleItem Item(Tris, GWhiteTexture);
	Item.BlendMode = SE_BLEND_Translucent;
	Canvas->DrawItem(Item);
}

void AKineticHUD::LensDiamond(const FVector2D& L, float R, const FLinearColor& C, bool bFilled)
{
	const FVector2D Pts[4] = {L + FVector2D(0.f, -R), L + FVector2D(R, 0.f), L + FVector2D(0.f, R), L + FVector2D(-R, 0.f)};
	for (int32 i = 0; i < 4; ++i)
	{
		LensLine(Pts[i], Pts[(i + 1) % 4], C, 2.f, 1);
	}
	if (bFilled)
	{
		LensDiamond(L, R * 0.45f, C, false);
		LensDiamond(L, R * 0.2f, C, false);
	}
}

bool AKineticHUD::ToLens(const FVector& World, FVector2D& Out) const
{
	if (!PlayerOwner || !PlayerOwner->PlayerCameraManager)
	{
		return false;
	}
	const FVector Cam = PlayerOwner->PlayerCameraManager->GetCameraLocation();
	const FVector Fwd = PlayerOwner->PlayerCameraManager->GetCameraRotation().Vector();
	const FVector Rel = World - Cam;
	if (FVector::DotProduct(Rel, Fwd) <= 1.f)
	{
		// Behind: push it to the matching side of the lens edge.
		const FRotator CamRot = PlayerOwner->PlayerCameraManager->GetCameraRotation();
		const FVector Local = CamRot.UnrotateVector(Rel);
		FVector2D Dir(Local.Y, -Local.Z * 0.3f);
		if (Dir.IsNearlyZero())
		{
			Dir = FVector2D(1.f, 0.f);
		}
		Out = Dir.GetSafeNormal() * 3.f;
		return false;
	}
	const FVector S = Canvas->Project(World, false);
	Out = Unwarp(FVector2D(S.X, S.Y));
	return true;
}

FVector AKineticHUD::ViewLocation() const
{
	return (PlayerOwner && PlayerOwner->PlayerCameraManager) ? PlayerOwner->PlayerCameraManager->GetCameraLocation() : FVector::ZeroVector;
}

// ---------------------------------------------------------------------------------------------------------------------
// Elements

void AKineticHUD::DrawRim()
{
	if (RimDark <= 0.f)
	{
		return;
	}
	// Rings of an ellipse (radius 1 = mid edge) from RimStart outward, black with rising opacity.
	const int32 Segs = 72;
	const float Radii[] = {RimStart, FMath::Lerp(RimStart, RimEnd, 0.35f), FMath::Lerp(RimStart, RimEnd, 0.7f), RimEnd, 3.f};
	const float Alphas[] = {0.f, RimDark * 0.3f, RimDark * 0.7f, RimDark, RimDark};
	TArray<FCanvasUVTri> Tris;
	Tris.Reserve(Segs * 8);
	for (int32 Ring = 0; Ring < 4; ++Ring)
	{
		for (int32 i = 0; i < Segs; ++i)
		{
			const float A0 = 2.f * UE_PI * i / Segs;
			const float A1 = 2.f * UE_PI * (i + 1) / Segs;
			auto P = [&](float A, float R) { return ScreenCentre + FVector2D(FMath::Cos(A) * Aspect, FMath::Sin(A)) * R * HalfH; };
			const FLinearColor CIn(0.f, 0.f, 0.f, Alphas[Ring]);
			const FLinearColor COut(0.f, 0.f, 0.f, Alphas[Ring + 1]);
			FCanvasUVTri T;
			T.V0_Pos = P(A0, Radii[Ring]); T.V0_Color = CIn;
			T.V1_Pos = P(A1, Radii[Ring]); T.V1_Color = CIn;
			T.V2_Pos = P(A1, Radii[Ring + 1]); T.V2_Color = COut;
			Tris.Add(T);
			T.V1_Pos = P(A1, Radii[Ring + 1]); T.V1_Color = COut;
			T.V2_Pos = P(A0, Radii[Ring + 1]); T.V2_Color = COut;
			Tris.Add(T);
		}
	}
	FCanvasTriangleItem Item(Tris, GWhiteTexture);
	Item.BlendMode = SE_BLEND_Translucent;
	Canvas->DrawItem(Item);
}

void AKineticHUD::DrawCompass(const AKineticCharacter* Ch, float Alpha)
{
	const float Heading = FRotator::NormalizeAxis(PlayerOwner ? PlayerOwner->GetControlRotation().Yaw : 0.f);
	const float Y = -0.84f;
	const float HalfSpan = 0.62f;
	const float DegSpan = 55.f;  // degrees from the centre to each end of the tape
	const FLinearColor C = WithAlpha(Ink, Alpha);

	LensLine(FVector2D(-HalfSpan, Y + 0.035f), FVector2D(HalfSpan, Y + 0.035f), WithAlpha(C, 0.35f), 1.f, 16);
	const TCHAR* Names[] = {TEXT("N"), TEXT("NE"), TEXT("E"), TEXT("SE"), TEXT("S"), TEXT("SW"), TEXT("W"), TEXT("NW")};
	const int32 First = FMath::FloorToInt((Heading - DegSpan) / 5.f) * 5;
	for (int32 D = First; D <= Heading + DegSpan; D += 5)
	{
		const float Off = FMath::FindDeltaAngleDegrees(Heading, (float)D);
		const float X = Off / DegSpan * HalfSpan;
		if (FMath::Abs(X) > HalfSpan)
		{
			continue;
		}
		const int32 Wrapped = ((D % 360) + 360) % 360;
		const bool bMajor = Wrapped % 45 == 0;
		const bool bMid = Wrapped % 15 == 0;
		const float Len = bMajor ? 0.03f : (bMid ? 0.02f : 0.01f);
		LensLine(FVector2D(X, Y + 0.035f - Len), FVector2D(X, Y + 0.035f), WithAlpha(C, bMid ? 0.9f : 0.5f), bMajor ? 2.f : 1.f, 1);
		if (bMajor)
		{
			LensText(Names[Wrapped / 45], FVector2D(X, Y - 0.03f), C, 1.1f);
		}
		else if (bMid)
		{
			LensText(FString::FromInt(Wrapped), FVector2D(X, Y - 0.025f), WithAlpha(C, 0.6f), 0.8f);
		}
	}
	// Centre caret and heading readout.
	LensLine(FVector2D(-0.012f, Y + 0.065f), FVector2D(0.f, Y + 0.045f), C, 2.f, 1);
	LensLine(FVector2D(0.012f, Y + 0.065f), FVector2D(0.f, Y + 0.045f), C, 2.f, 1);
	LensText(FString::Printf(TEXT("%03d"), ((FMath::RoundToInt(Heading) % 360) + 360) % 360), FVector2D(0.f, Y + 0.095f), C, 0.9f);

	// Objective bearings on the tape.
	const FVector Eye = ViewLocation();
	for (const FKineticHudMarker& M : Markers)
	{
		const FVector D = M.Location - Eye;
		const float Bearing = FMath::RadiansToDegrees(FMath::Atan2(D.Y, D.X));
		const float Off = FMath::Clamp(FMath::FindDeltaAngleDegrees(Heading, Bearing), -DegSpan, DegSpan);
		const FVector2D P(Off / DegSpan * HalfSpan, Y + 0.035f);
		LensDiamond(P, 0.014f, WithAlpha(M.Color, Alpha), FMath::Abs(Off) < DegSpan);
	}
}

void AKineticHUD::DrawAmmo(const UKineticCarbineComponent* Gun, float Alpha)
{
	if (!Gun)
	{
		return;
	}
	const float Dt = GetWorld()->GetDeltaSeconds();
	AmmoShown = FMath::FInterpTo(AmmoShown, (float)Gun->GetAmmo(), Dt, 25.f);
	const int32 Mag = FMath::Max(Gun->MagSize, 1);
	const float X0 = Aspect * 0.4f, X1 = Aspect * 0.62f, Y = 0.7f;
	const FLinearColor C = WithAlpha(Ink, Alpha);
	const bool bLow = Gun->GetAmmo() <= Mag / 4;
	for (int32 i = 0; i < Mag; ++i)
	{
		const float X = FMath::Lerp(X1, X0, (i + 0.5f) / Mag);
		const bool bFull = i < Gun->GetAmmo();
		const FLinearColor K = bFull ? (bLow ? Amber : C) : WithAlpha(C, 0.18f);
		LensQuad(FVector2D(X, Y), FVector2D((X1 - X0) / Mag * 0.32f, 0.022f), WithAlpha(K, Alpha));
	}
	LensLine(FVector2D(X0, Y + 0.045f), FVector2D(X1, Y + 0.045f), WithAlpha(C, 0.4f), 1.f, 8);
	if (Gun->IsReloading())
	{
		const float Blink = 0.55f + 0.45f * FMath::Sin(GetWorld()->GetTimeSeconds() * 12.f);
		LensText(TEXT("RELOADING"), FVector2D((X0 + X1) * 0.5f, Y - 0.07f), WithAlpha(Amber, Alpha * Blink), 1.2f);
	}
	else
	{
		LensText(FString::Printf(TEXT("%02d"), FMath::RoundToInt(AmmoShown)), FVector2D(X1 - 0.06f, Y - 0.085f), bLow ? WithAlpha(Amber, Alpha) : C, 1.4f, true, true);
		LensText(FString::Printf(TEXT("/ %d   K7"), Mag), FVector2D(X1 - 0.005f, Y - 0.075f), WithAlpha(C, 0.6f), 0.9f, false);
	}
}

void AKineticHUD::DrawGrenades(const AKineticCharacter* Ch, float Alpha)
{
	if (!Ch)
	{
		return;
	}
	// Under the ammo: one diamond per smart grenade, the next one filling as it recharges, and the lock target.
	const float X1 = Aspect * 0.62f, Y = 0.79f;
	const FLinearColor C = WithAlpha(Ink, Alpha);
	for (int32 i = 0; i < Ch->MaxGrenades; ++i)
	{
		const FVector2D P(X1 - 0.02f - i * 0.05f, Y);
		const bool bHave = i < Ch->GetGrenades();
		LensDiamond(P, 0.016f, bHave ? C : WithAlpha(C, 0.25f), bHave);
		if (i == Ch->GetGrenades() && Ch->GetGrenadeRecharge01() < 1.f)
		{
			LensDiamond(P, 0.016f * Ch->GetGrenadeRecharge01(), WithAlpha(C, 0.7f), false);
		}
	}
	const AKineticSoldier* Lock = Cast<AKineticSoldier>(Ch->GetGrenadeLock());
	const FString Text = Lock ? FString::Printf(TEXT("SMART LOCK  %s"), *Lock->Callsign.ToUpper()) : FString(TEXT("SMART  NO LOCK"));
	LensText(Text, FVector2D(X1 - 0.08f - Ch->MaxGrenades * 0.05f - 0.13f, Y), Lock ? WithAlpha(Threat, Alpha) : WithAlpha(C, 0.55f), 0.8f, true);
}

void AKineticHUD::DrawSpeed(const AKineticCharacter* Ch, float Alpha)
{
	if (!Ch || !bShowDebugText)
	{
		return;
	}
	const float SpeedMs = Ch->GetHorizontalSpeed() / 100.f;
	const float X0 = -Aspect * 0.62f, X1 = -Aspect * 0.4f, Y = 0.7f;
	const FLinearColor C = WithAlpha(Ink, Alpha);
	const int32 Segs = 24;
	const float Fill = FMath::Clamp(SpeedMs / 14.f, 0.f, 1.f) * Segs;
	for (int32 i = 0; i < Segs; ++i)
	{
		const float X = FMath::Lerp(X0, X1, (i + 0.5f) / Segs);
		const float On = FMath::Clamp(Fill - i, 0.f, 1.f);
		const float H = 0.008f + 0.02f * (float)i / Segs;
		LensQuad(FVector2D(X, Y + 0.022f - H), FVector2D((X1 - X0) / Segs * 0.3f, H), WithAlpha(C, 0.18f + 0.82f * On));
	}
	LensLine(FVector2D(X0, Y + 0.045f), FVector2D(X1, Y + 0.045f), WithAlpha(C, 0.4f), 1.f, 8);
	LensText(FString::Printf(TEXT("%.1f"), SpeedMs), FVector2D(X0 + 0.06f, Y - 0.085f), C, 1.4f, true, true);
	LensText(FString::Printf(TEXT("M/S   %s"), *Ch->GetMoveStateName().ToUpper()), FVector2D(X0 + 0.13f, Y - 0.075f), WithAlpha(C, 0.6f), 0.9f, false);
}

void AKineticHUD::DrawMarkers(float Alpha)
{
	const FVector Eye = ViewLocation();
	const float Now = GetWorld()->GetTimeSeconds();
	for (const FKineticHudMarker& M : Markers)
	{
		FVector2D L;
		const bool bInFront = ToLens(M.Location, L);
		// Keep it inside the lens: clamp to an ellipse just inside the fade.
		const float R = LensRadius(L);
		const float Edge = FadeStart * 0.92f;
		const bool bClamped = !bInFront || R > Edge;
		if (bClamped)
		{
			L *= Edge / FMath::Max(R, 0.001f);
		}
		const float Pulse = M.bPulse ? 0.6f + 0.4f * FMath::Sin(Now * 6.f) : 1.f;
		const FLinearColor C = WithAlpha(M.Color, Alpha * Pulse);
		LensDiamond(L, 0.022f, C, !bClamped);
		const int32 Meters = FMath::RoundToInt(FVector::Dist(Eye, M.Location) / 100.f);
		LensText(M.Label, L + FVector2D(0.f, -0.05f), C, 0.95f);
		LensText(FString::Printf(TEXT("%d M"), Meters), L + FVector2D(0.f, 0.048f), WithAlpha(C, 0.75f), 0.85f);
	}
}

void AKineticHUD::DrawTags(const UKineticCarbineComponent* Gun, float Alpha)
{
	const float Now = GetWorld()->GetTimeSeconds();
	if (Gun)
	{
		AActor* Last = Gun->GetLastHitEnemy();
		if (Last && Last != TaggedEnemy.Get())
		{
			TaggedEnemy = Last;
			TaggedAt = Now;
		}
		else if (Last && Gun->GetHitMarkerAlpha() > 0.9f)
		{
			TaggedAt = Now;  // a fresh hit on the same enemy refreshes the tag
		}
	}
	const FVector Eye = ViewLocation();
	for (TActorIterator<AKineticSoldier> It(GetWorld()); It; ++It)
	{
		AKineticSoldier* S = *It;
		if (S->IsDead())
		{
			continue;
		}
		const FVector Head = S->GetActorLocation() + FVector(0.f, 0.f, 115.f);
		const float Dist = FVector::Dist(Eye, Head);
		FVector2D L;
		if (!ToLens(Head, L) || LensRadius(L) > FadeEnd)
		{
			continue;
		}
		if (S == TaggedEnemy.Get() && Now - TaggedAt < TagTime)
		{
			const float A = Alpha * (1.f - FMath::SmoothStep(TagTime - 1.f, TagTime, Now - TaggedAt));
			const FLinearColor C = WithAlpha(Threat, A);
			LensDiamond(L + FVector2D(0.f, -0.02f), 0.018f, C, true);
			LensText(FString::Printf(TEXT("TRACKED  %dM"), FMath::RoundToInt(Dist / 100.f)), L + FVector2D(0.f, -0.065f), C, 0.85f);
		}
		else if (S->Team == EKineticTeam::Bastion && Dist < FriendTagRange)
		{
			const float A = Alpha * (1.f - FMath::SmoothStep(FriendTagRange * 0.7f, FriendTagRange, Dist));
			const FLinearColor C = WithAlpha(Friend, A);
			const FVector2D T = L + FVector2D(0.f, -0.02f);
			LensLine(T + FVector2D(-0.012f, -0.012f), T, C, 2.f, 1);
			LensLine(T + FVector2D(0.012f, -0.012f), T, C, 2.f, 1);
			LensText(S->Callsign.ToUpper(), T + FVector2D(0.f, -0.04f), C, 0.8f);
		}
	}
}

void AKineticHUD::DrawCentre(const UKineticCarbineComponent* Gun)
{
	const float CX = ScreenCentre.X;
	const float CY = ScreenCentre.Y;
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
}

void AKineticHUD::DrawObjective(float Alpha)
{
	if (ObjectiveLine.IsEmpty())
	{
		return;
	}
	const float Y = -0.66f;
	LensText(ObjectiveLine, FVector2D(0.f, Y), WithAlpha(ObjectiveColor, Alpha), 1.05f);
	if (ObjectiveProgress >= 0.f)
	{
		const float HalfW = 0.2f;
		LensLine(FVector2D(-HalfW, Y + 0.045f), FVector2D(HalfW, Y + 0.045f), WithAlpha(ObjectiveColor, Alpha * 0.3f), 3.f, 8);
		LensLine(FVector2D(-HalfW, Y + 0.045f), FVector2D(-HalfW + 2.f * HalfW * FMath::Clamp(ObjectiveProgress, 0.f, 1.f), Y + 0.045f),
			WithAlpha(ObjectiveColor, Alpha), 3.f, 8);
	}
}

void AKineticHUD::DrawFlash(float Alpha)
{
	const float Left = FlashUntil - GetWorld()->GetTimeSeconds();
	if (Left <= 0.f || FlashText.IsEmpty())
	{
		return;
	}
	const float A = Alpha * FMath::Clamp(Left / 0.4f, 0.f, 1.f);
	LensText(FlashText, FVector2D(0.f, -0.55f), WithAlpha(FlashColor, A), 1.3f, true, true);
}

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
	HalfH = Canvas->ClipY * 0.5f;
	Aspect = Canvas->ClipX / FMath::Max(Canvas->ClipY, 1.f);
	ScreenCentre = FVector2D(Canvas->ClipX * 0.5f, Canvas->ClipY * 0.5f);

	const AKineticCharacter* Ch = Cast<AKineticCharacter>(GetOwningPawn());
	const UKineticCarbineComponent* Gun = Ch ? Ch->GetCarbine() : nullptr;

	// The projection dims while the wrist tablet is up and thins out while aiming down the sight.
	const float Tablet = (Ch && Ch->GetTablet()) ? Ch->GetTablet()->GetRaise() : 0.f;
	const float Ads = Gun ? Gun->GetAdsAlpha() : 0.f;
	const float Alpha = (1.f - 0.8f * Tablet);

	DrawRim();
	DrawCompass(Ch, Alpha * (1.f - 0.4f * Ads));
	DrawMarkers(Alpha * (1.f - 0.5f * Ads));
	DrawTags(Gun, Alpha);
	DrawAmmo(Gun, Alpha);
	DrawGrenades(Ch, Alpha);
	DrawSpeed(Ch, Alpha * (1.f - 0.5f * Ads));
	DrawObjective(Alpha);
	DrawFlash(Alpha);
	if (Tablet < 0.5f)
	{
		DrawCentre(Gun);
	}
}
