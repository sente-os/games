// A game's window: the picture, the bar of its controls over it, and full
// screen. Closing it ends the game and its process, writing its save.
#pragma once

#include <Window.h>

#include <time.h>

#include "Library.h"

class Emulator;
class GameView;
class Input;
struct System;

class GameWindow : public BWindow {
public:
	GameWindow(Input& input, const Game& game);
	~GameWindow() override;

	bool QuitRequested() override;
	void MessageReceived(BMessage* message) override;
	void WindowActivated(bool active) override;

private:
	void SetFullScreen(bool fullScreen);

	Input& fInput;
	Game fGame;
	const System* fSystem;
	Emulator* fEmulator;
	GameView* fView;
	bool fFullScreen = false;
	time_t fStart = 0;  // when the game started, once it has
	BRect fWindowedFrame;
};
