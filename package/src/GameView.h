// Draws the game's picture as large as the view allows at its aspect ratio,
// on black, and over it, while the mouse moves, a bar of the game's
// controls: stop, pause, reset, saved states, settings, volume and full
// screen.
#pragma once

#include <View.h>

class BMessageRunner;
class Emulator;
struct Icon;

class GameView : public BView {
public:
	explicit GameView(Emulator* emulator);
	~GameView() override;

	void AttachedToWindow() override;
	void Draw(BRect update) override;
	void FrameResized(float width, float height) override;
	void KeyDown(const char* bytes, int32 count) override;
	void MouseDown(BPoint where) override;
	void MouseMoved(BPoint where, uint32 transit,
		const BMessage* dragMessage) override;
	void MouseUp(BPoint where) override;
	void MessageReceived(BMessage* message) override;

	void SetSmooth(bool smooth);
	bool Smooth() const { return fSmooth; }
	// In full screen the pointer hides with the bar.
	void SetFullScreen(bool fullScreen);
	BRect PictureFrame() const;
	void Update();  // a new picture, or the paused state changed

private:
	enum Item { kStop, kPause, kReset, kStates, kSettings, kVolume,
		kFullScreen, kItemCount };

	BRect BarFrame() const;
	BRect ItemFrame(int item) const;
	int ItemAt(BPoint where) const;
	void DrawBar();
	void DrawItem(int item, BRect frame);
	void DrawIcon(const Icon& icon, BPoint centre, float size);
	void ShowBar(bool show);
	void SetVolumeAt(float x);
	void ShowMenu(int item);

	Emulator* fEmulator;
	bool fSmooth = false;
	bool fFullScreen = false;
	bool fBarShown = false;
	bool fDraggingVolume = false;
	BMessageRunner* fHideRunner = nullptr;
};
