#include "ControllerView.h"

#include <Bitmap.h>
#include <GradientLinear.h>
#include <String.h>
#include <TranslationUtils.h>
#include <Window.h>

#include <math.h>
#include <stdio.h>

#include <algorithm>

#include "Log.h"
#include "Systems.h"

ControllerView::ControllerView()
	:
	BView("controller", B_WILL_DRAW | B_FRAME_EVENTS)
{
	float em = be_plain_font->Size();
	SetExplicitMinSize(BSize(em * 26, em * 22));
	SetViewColor(B_TRANSPARENT_COLOR);  // Draw() covers it all
	fTable = BTranslationUtils::GetBitmap(DataFile("controllers/table.jpg").Path());
	if (fTable == nullptr)
		Log(LOG_ERR, "no picture at %s", DataFile("controllers/table.jpg").Path());
}


ControllerView::~ControllerView()
{
	for (auto& picture : fPictures)
		delete picture.second;
	delete fTable;
}


void
ControllerView::SetSystem(const System* system)
{
	fSystem = system;
	fLit = -1;
	if (system != nullptr && fPictures.count(system) == 0) {
		BString name;
		name.SetToFormat("controllers/%s.png", system->id);
		BBitmap* picture = BTranslationUtils::GetBitmap(DataFile(name).Path());
		if (picture == nullptr)
			Log(LOG_ERR, "no picture at %s", DataFile(name).Path());
		fPictures[system] = picture;
	}
	Invalidate();
}


void
ControllerView::SetLit(int retroID)
{
	fLit = retroID;
	Invalidate();
}


void
ControllerView::FrameResized(float width, float height)
{
	Invalidate();
}


// A picture's size as Systems.cpp places buttons on it: half its pixels,
// as it is drawn at twice that.
BSize
ControllerView::PictureSize() const
{
	BBitmap* picture = fPictures.count(fSystem) ? fPictures.at(fSystem) : nullptr;
	if (picture == nullptr)
		return BSize(1000, 600);
	return BSize((picture->Bounds().Width() + 1) / 2,
		(picture->Bounds().Height() + 1) / 2);
}


// As large as fits with a margin of table, in whole pixels.
BRect
ControllerView::PictureFrame() const
{
	BRect bounds = Bounds();
	float em = be_plain_font->Size();
	bounds.InsetBy(em * 1.5f, em * 1.5f);
	float scale = Scale();
	float width = roundf(PictureSize().width * scale);
	float height = roundf(PictureSize().height * scale);
	float left = bounds.left + floorf((bounds.Width() - width) / 2);
	float top = bounds.top + floorf((bounds.Height() - height) / 2);
	return BRect(left, top, left + width - 1, top + height - 1);
}


float
ControllerView::Scale() const
{
	float em = be_plain_font->Size();
	BRect bounds = Bounds().InsetByCopy(em * 1.5f, em * 1.5f);
	return std::min((bounds.Width() + 1) / PictureSize().width,
		(bounds.Height() + 1) / PictureSize().height);
}


BPoint
ControllerView::Where(float x, float y) const
{
	BRect frame = PictureFrame();
	return BPoint(frame.left + x * Scale(), frame.top + y * Scale());
}


void
ControllerView::Draw(BRect update)
{
	DrawTable();
	if (fSystem == nullptr)
		return;
	DrawCable();
	BBitmap* picture = fPictures[fSystem];
	if (picture != nullptr) {
		SetDrawingMode(B_OP_ALPHA);
		SetBlendingMode(B_PIXEL_ALPHA, B_ALPHA_OVERLAY);
		DrawBitmap(picture, picture->Bounds(), PictureFrame(),
			B_FILTER_BITMAP_BILINEAR);
	}

	// The button being set: a glow of the system's highlight over it.
	for (int i = 0; fLit >= 0 && i < fSystem->buttonCount; i++) {
		const SystemButton& button = fSystem->buttons[i];
		if (button.retroID != fLit || button.radius == 0)
			continue;
		BPoint centre = Where(button.x, button.y);
		float r = button.radius * Scale();
		rgb_color color = ui_color(B_CONTROL_HIGHLIGHT_COLOR);
		SetDrawingMode(B_OP_ALPHA);
		SetBlendingMode(B_CONSTANT_ALPHA, B_ALPHA_OVERLAY);
		color.alpha = 110;
		SetHighColor(color);
		FillEllipse(centre, r, r);
		color.alpha = 230;
		SetHighColor(color);
		SetPenSize(std::max(2.0f, roundf(be_plain_font->Size() / 6)));
		StrokeEllipse(centre, r, r);
		SetPenSize(1);
	}
	SetDrawingMode(B_OP_COPY);
}


// The table, its picture repeated at its own size: scaling a large bitmap
// as the view's background hung air/OS's app_server.
void
ControllerView::DrawTable()
{
	BRect bounds = Bounds();
	if (fTable == nullptr) {
		SetHighUIColor(B_PANEL_BACKGROUND_COLOR);
		FillRect(bounds);
		return;
	}
	float width = fTable->Bounds().Width() + 1;
	float height = fTable->Bounds().Height() + 1;
	for (float y = bounds.top; y <= bounds.bottom; y += height) {
		for (float x = bounds.left; x <= bounds.right; x += width)
			DrawBitmap(fTable, BPoint(x, y));
	}
}


// The cable from the picture's top to the view's, shaded as art/md.py
// draws it.
void
ControllerView::DrawCable()
{
	if (fSystem->cable == 0)
		return;
	BPoint top = Where(fSystem->cable, 0);
	float half = 14 * Scale();
	BRect cable(roundf(top.x - half), Bounds().top, roundf(top.x + half) - 1,
		ceilf(top.y));
	BGradientLinear shade(BPoint(cable.left, 0), BPoint(cable.right, 0));
	shade.AddColor(make_color(26, 26, 29), 0);
	shade.AddColor(make_color(74, 74, 80), 89);
	shade.AddColor(make_color(42, 42, 46), 153);
	shade.AddColor(make_color(18, 18, 20), 255);
	FillRect(cable, shade);
}


int
ControllerView::ButtonAt(BPoint where) const
{
	if (fSystem == nullptr)
		return -1;
	for (int i = 0; i < fSystem->buttonCount; i++) {
		const SystemButton& button = fSystem->buttons[i];
		if (button.radius == 0)
			continue;
		BPoint centre = Where(button.x, button.y);
		float r = button.radius * Scale();
		float dx = where.x - centre.x, dy = where.y - centre.y;
		if (dx * dx + dy * dy <= r * r)
			return button.retroID;
	}
	return -1;
}


void
ControllerView::MouseDown(BPoint where)
{
	int button = ButtonAt(where);
	if (button < 0)
		return;
	BMessage message(kMsgControllerButton);
	message.AddInt32("button", button);
	Window()->PostMessage(&message);
}
