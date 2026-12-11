#include "GameView.h"

#include <Application.h>
#include <Autolock.h>
#include <Bitmap.h>
#include <MenuItem.h>
#include <MessageRunner.h>
#include <PopUpMenu.h>
#include <Shape.h>
#include <Region.h>
#include <Window.h>

#include <math.h>

#include <algorithm>

#include "Emulator.h"
#include "Icons.h"
#include "Messages.h"

enum { kMsgHideBar = 'hbar' };

// How long the bar stays after the mouse stops.
static const bigtime_t kBarTime = 2500000;

// The bar's colours: dark, whatever the system's, as it sits on the game.
static const rgb_color kBarColor = { 58, 58, 62, 255 };
static const rgb_color kBarEdge = { 96, 96, 102, 255 };
static const rgb_color kIconColor = { 230, 230, 232, 255 };
static const rgb_color kStopColor = { 214, 92, 88, 255 };

static float
Em()
{
	return be_plain_font->Size();
}


GameView::GameView(Emulator* emulator)
	:
	BView("game", B_WILL_DRAW | B_FRAME_EVENTS),
	fEmulator(emulator)
{
	SetViewColor(B_TRANSPARENT_COLOR);  // Draw() fills all of it
}


GameView::~GameView()
{
	delete fHideRunner;
}


void
GameView::AttachedToWindow()
{
	SetEventMask(0, B_NO_POINTER_HISTORY);
}


// Whole pixels: the black around it and the picture then meet exactly,
// with no column left unpainted between them.
BRect
GameView::PictureFrame() const
{
	BRect bounds = Bounds();
	if (!fEmulator->HasGame())
		return bounds;
	float width = bounds.Width() + 1;
	float height = bounds.Height() + 1;
	float aspect = fEmulator->AspectRatio();
	if (width / height > aspect)
		width = height * aspect;
	else
		height = width / aspect;
	width = roundf(width);
	height = roundf(height);
	float left = bounds.left + floorf((bounds.Width() + 1 - width) / 2);
	float top = bounds.top + floorf((bounds.Height() + 1 - height) / 2);
	return BRect(left, top, left + width - 1, top + height - 1);
}


void
GameView::Update()
{
	Invalidate(PictureFrame());
	if (fBarShown)
		Invalidate(BarFrame());
}


void
GameView::Draw(BRect update)
{
	// The picture and the black around it, but not under the bar, so it does
	// not flicker; its rounded corners are left out of that, for the game to
	// show round them.
	BRect picture = PictureFrame();
	BRegion bar;
	if (fBarShown) {
		BRect frame = BarFrame();
		float radius = ceilf(Em() * 0.5f);
		bar.Set(frame.InsetByCopy(radius, 0));
		bar.Include(frame.InsetByCopy(0, radius));
	}
	SetHighColor(0, 0, 0);
	BRegion around(Bounds());
	around.Exclude(picture);
	around.Exclude(&bar);
	FillRegion(&around);

	BRegion visible(picture);
	visible.Exclude(&bar);
	ConstrainClippingRegion(&visible);
	{
		BAutolock lock(fEmulator->FrameLock());
		BBitmap* frame = fEmulator->Frame();
		if (!fEmulator->HasGame() || frame == nullptr
			|| !fEmulator->FrameSource().IsValid())
			FillRect(picture);  // the game is loading, or could not be
		else {
			DrawBitmap(frame, fEmulator->FrameSource(), picture,
				fSmooth ? B_FILTER_BITMAP_BILINEAR : 0);
			Sync();  // the app_server is done with the bitmap before the next
		}
	}
	ConstrainClippingRegion(nullptr);

	if (fBarShown)
		DrawBar();
}


// The bar: centred near the bottom.
BRect
GameView::BarFrame() const
{
	BRect bounds = Bounds();
	float height = roundf(Em() * 2.6f);
	float width = std::min(roundf(Em() * 24), bounds.Width() - Em());
	float left = bounds.left + floorf((bounds.Width() - width) / 2);
	float bottom = bounds.bottom - roundf(Em() * 1.2f);
	return BRect(left, bottom - height, left + width, bottom);
}


BRect
GameView::ItemFrame(int item) const
{
	// Their widths, in shares: stop, pause, reset, states, settings, volume,
	// full screen.
	static const float kWidths[kItemCount] = { 2.8f, 2, 2, 2.6f, 2.6f, 7, 2.2f };
	BRect bar = BarFrame();
	float total = 0;
	for (float width : kWidths)
		total += width;
	float unit = (bar.Width() - Em()) / total;
	float left = bar.left + Em() / 2;
	for (int i = 0; i < item; i++)
		left += kWidths[i] * unit;
	BRect frame(left, bar.top + Em() * 0.4f, left + kWidths[item] * unit - 1,
		bar.bottom - Em() * 0.4f);
	return frame.InsetByCopy(Em() * 0.15f, 0);
}


int
GameView::ItemAt(BPoint where) const
{
	if (!fBarShown || !BarFrame().Contains(where))
		return -1;
	for (int i = 0; i < kItemCount; i++) {
		if (ItemFrame(i).Contains(where))
			return i;
	}
	return -1;
}


void
GameView::DrawBar()
{
	BRect bar = BarFrame();
	float radius = Em() * 0.5f;
	SetHighColor(kBarEdge);
	FillRoundRect(bar, radius, radius);
	SetHighColor(kBarColor);
	FillRoundRect(bar.InsetByCopy(1, 1), radius - 1, radius - 1);
	for (int i = 0; i < kItemCount; i++)
		DrawItem(i, ItemFrame(i));
}


// An icon of Icons.h, size wide, its middle at centre.
void
GameView::DrawIcon(const Icon& icon, BPoint centre, float size)
{
	float scale = size / 16;
	BPoint origin(centre.x - size / 2, centre.y - size / 2);
	auto at = [&](const float* p) {
		return BPoint(origin.x + p[0] * scale, origin.y + p[1] * scale);
	};
	BShape shape;
	for (int i = 0; i < icon.count; i++) {
		const IconOp& op = icon.ops[i];
		switch (op.op) {
			case 'M':
				shape.MoveTo(at(op.p));
				break;
			case 'L':
				shape.LineTo(at(op.p));
				break;
			case 'C':
				shape.BezierTo(at(op.p), at(op.p + 2), at(op.p + 4));
				break;
			case 'Z':
				shape.Close();
				break;
		}
	}
	SetFillRule(icon.evenOdd ? B_EVEN_ODD : B_NONZERO);
	FillShape(&shape);
}


// The controls' icons, Gravity UI's, drawn as shapes so they scale with the
// font.
void
GameView::DrawItem(int item, BRect frame)
{
	BPoint c((frame.left + frame.right) / 2, (frame.top + frame.bottom) / 2);
	float size = roundf(Em() * 1.15f);
	// A menu's icon, its arrow right of it.
	auto menu = [&](const Icon& icon) {
		DrawIcon(icon, BPoint(c.x - size * 0.3f, c.y), size);
		DrawIcon(kIconMenu, BPoint(c.x + size * 0.55f, c.y), size * 0.75f);
	};
	SetHighColor(kIconColor);
	switch (item) {
		case kStop:
			SetHighColor(kStopColor);
			FillRoundRect(frame, Em() * 0.3f, Em() * 0.3f);
			SetHighColor(255, 255, 255);
			DrawIcon(kIconPower, c, size);
			break;
		case kPause:
			DrawIcon(fEmulator->Paused() ? kIconPlay : kIconPause, c, size * 0.9f);
			break;
		case kReset:
			DrawIcon(kIconReset, c, size);
			break;
		case kStates:
			menu(kIconStates);
			break;
		case kSettings:
			menu(kIconSettings);
			break;
		case kVolume:
		{
			// The slider between a quiet speaker and a loud one. Its pen is
			// put back after: app_server fills no shape after a round cap.
			PushState();
			DrawIcon(kIconVolumeLow, BPoint(frame.left + size / 2, c.y), size);
			DrawIcon(kIconVolume, BPoint(frame.right - size / 2, c.y), size);
			float left = frame.left + size * 1.3f;
			float right = frame.right - size * 1.3f;
			SetPenSize(std::max(1.5f, roundf(Em() / 9)));
			SetLineMode(B_ROUND_CAP, B_ROUND_JOIN);
			SetHighColor(kBarEdge);
			StrokeLine(BPoint(left, c.y), BPoint(right, c.y));
			float x = left + (right - left) * fEmulator->Volume();
			SetHighColor(kIconColor);
			StrokeLine(BPoint(left, c.y), BPoint(x, c.y));
			FillEllipse(BPoint(x, c.y), size * 0.25f, size * 0.25f);
			PopState();
			break;
		}
		case kFullScreen:
			DrawIcon(fFullScreen ? kIconWindow : kIconFullScreen, c, size);
			break;
	}
}


void
GameView::ShowBar(bool show)
{
	if (show) {
		delete fHideRunner;
		BMessage hide(kMsgHideBar);
		fHideRunner = new BMessageRunner(BMessenger(this), &hide, kBarTime, 1);
	}
	if (show == fBarShown)
		return;
	fBarShown = show;
	if (fFullScreen) {
		if (show)
			be_app->ShowCursor();
		else
			be_app->HideCursor();
	}
	Invalidate(BarFrame());
}


void
GameView::SetFullScreen(bool fullScreen)
{
	fFullScreen = fullScreen;
	if (fullScreen && !fBarShown)
		be_app->HideCursor();
	else if (!fullScreen)
		be_app->ShowCursor();
	Invalidate();
}


void
GameView::MessageReceived(BMessage* message)
{
	if (message->what != kMsgHideBar) {
		BView::MessageReceived(message);
		return;
	}
	// Not while the mouse is on it.
	BPoint where;
	uint32 buttons;
	GetMouse(&where, &buttons, false);
	ShowBar(fDraggingVolume || (fBarShown && BarFrame().Contains(where)));
}


void
GameView::FrameResized(float width, float height)
{
	Invalidate();
}


void
GameView::KeyDown(const char* bytes, int32 count)
{
	// The game reads the keyboard itself; Esc leaves full screen.
	if (count == 1 && bytes[0] == B_ESCAPE)
		Window()->PostMessage(kMsgLeaveFullScreen);
}


void
GameView::MouseMoved(BPoint where, uint32 transit, const BMessage* dragMessage)
{
	if (fDraggingVolume)
		SetVolumeAt(where.x);
	else if (transit != B_EXITED_VIEW)
		ShowBar(true);
}


void
GameView::SetVolumeAt(float x)
{
	BRect frame = ItemFrame(kVolume);
	float s = Em() * 0.45f;
	float left = frame.left + s * 1.6f;
	float right = frame.right - s * 2.4f;
	fEmulator->SetVolume(std::clamp((x - left) / (right - left), 0.0f, 1.0f));
	Invalidate(frame);
}


void
GameView::MouseDown(BPoint where)
{
	int32 clicks = 1;
	Window()->CurrentMessage()->FindInt32("clicks", &clicks);
	switch (ItemAt(where)) {
		case kStop:
			Window()->PostMessage(B_QUIT_REQUESTED);
			break;
		case kPause:
			Window()->PostMessage(kMsgPause);
			break;
		case kReset:
			Window()->PostMessage(kMsgReset);
			break;
		case kStates:
		case kSettings:
			ShowMenu(ItemAt(where));
			break;
		case kVolume:
			fDraggingVolume = true;
			SetMouseEventMask(B_POINTER_EVENTS, B_LOCK_WINDOW_FOCUS);
			SetVolumeAt(where.x);
			break;
		case kFullScreen:
			Window()->PostMessage(kMsgFullScreen);
			break;
		default:
			if (clicks == 2)
				Window()->PostMessage(kMsgFullScreen);
	}
}


void
GameView::MouseUp(BPoint where)
{
	fDraggingVolume = false;
}


// Saved states, or settings: a menu under the bar's button.
void
GameView::ShowMenu(int item)
{
	BPopUpMenu* menu = new BPopUpMenu("menu", false, false);
	if (item == kStates) {
		menu->AddItem(new BMenuItem("Save state",
			new BMessage(kMsgSaveState), 'S'));
		menu->AddItem(new BMenuItem("Load state",
			new BMessage(kMsgLoadState), 'L'));
	} else {
		menu->AddItem(new BMenuItem("Controls…", new BMessage(kMsgControls), ','));
		BMenuItem* smooth = new BMenuItem("Smooth scaling",
			new BMessage(kMsgSmooth));
		smooth->SetMarked(fSmooth);
		menu->AddItem(smooth);
	}
	menu->SetTargetForItems(Window());
	menu->SetAsyncAutoDestruct(true);
	BRect frame = ItemFrame(item);
	menu->Go(ConvertToScreen(BPoint(frame.left, frame.bottom + Em() * 0.6f)),
		true, false, ConvertToScreen(frame), true);
	ShowBar(true);
}


void
GameView::SetSmooth(bool smooth)
{
	fSmooth = smooth;
	Invalidate();
}
