#include "GameWindow.h"

#include <Alert.h>
#include <Application.h>
#include <LayoutBuilder.h>
#include <Screen.h>

#include <algorithm>

#include "Attributes.h"
#include "Emulator.h"
#include "GameView.h"
#include "Input.h"
#include "Messages.h"
#include "Systems.h"

static void
ShowAlert(const BString& text)
{
	BAlert* alert = new BAlert("Games", text, "OK");
	alert->SetFlags(alert->Flags() | B_CLOSE_ON_ESCAPE);
	alert->Go(nullptr);
}


GameWindow::GameWindow(Input& input, const Game& game)
	:
	BWindow(BRect(0, 0, 959, 719), game.Title(), B_TITLED_WINDOW,
		B_ASYNCHRONOUS_CONTROLS | B_AUTO_UPDATE_SIZE_LIMITS),
	fInput(input),
	fGame(game),
	fSystem(SystemByID(game.system))
{
	fEmulator = new Emulator(BMessenger(this), input);
	fView = new GameView(fEmulator);
	fView->SetExplicitMinSize(BSize(319, 223));
	fView->SetExplicitMaxSize(BSize(B_SIZE_UNLIMITED, B_SIZE_UNLIMITED));

	// No menus: the bar over the game has its controls, and these keys.
	AddShortcut('P', B_COMMAND_KEY, new BMessage(kMsgPause));
	AddShortcut('R', B_COMMAND_KEY, new BMessage(kMsgReset));
	AddShortcut('S', B_COMMAND_KEY, new BMessage(kMsgSaveState));
	AddShortcut('L', B_COMMAND_KEY, new BMessage(kMsgLoadState));
	AddShortcut('F', B_COMMAND_KEY, new BMessage(kMsgFullScreen));
	AddShortcut(B_ENTER, B_COMMAND_KEY, new BMessage(kMsgFullScreen));
	AddShortcut(',', B_COMMAND_KEY, new BMessage(kMsgControls));

	BLayoutBuilder::Group<>(this, B_VERTICAL, 0)
		.Add(fView);
	fView->MakeFocus();

	// The game at 640 by 480 at the screen's scale (its font's size over 12),
	// as long as it fits in three quarters of the screen.
	BRect screen = BScreen(this).Frame();
	float scale = be_plain_font->Size() / 12;
	float width = std::min(640 * scale, screen.Width() * 0.75f);
	float height = std::min(width * 3 / 4, screen.Height() * 0.75f);
	ResizeTo(height * 4 / 3, height);
	CenterOnScreen();

	BString error;
	if (fSystem == nullptr
		|| fEmulator->LoadGame(game.path, *fSystem, error) != B_OK) {
		if (error.IsEmpty())
			error.SetToFormat("Games does not know the system of %s.",
				game.path.String());
		ShowAlert(error);
		PostMessage(B_QUIT_REQUESTED);
	} else {
		fInput.SetSystem(fSystem);
		fStart = time(nullptr);
	}
}


GameWindow::~GameWindow()
{
	fInput.SetActive(false);
	fInput.SetSystem(nullptr);
	delete fEmulator;  // writes the game's save
	if (fStart != 0)
		AddPlay(fGame.path, fStart, (time(nullptr) - fStart + 30) / 60);
}


bool
GameWindow::QuitRequested()
{
	be_app->PostMessage(B_QUIT_REQUESTED);
	return true;
}


void
GameWindow::MessageReceived(BMessage* message)
{
	switch (message->what) {
		case kMsgFrameReady:
			fView->Update();
			fEmulator->FrameShown();
			break;
		case kMsgPause:
			fEmulator->SetPaused(!fEmulator->Paused());
			fView->Update();
			break;
		case kMsgControls:
		{
			BMessage controls(kMsgControls);
			controls.AddString("system", fGame.system);
			be_app->PostMessage(&controls);
			break;
		}
		case kMsgReset:
			fEmulator->Reset();
			break;
		case kMsgSaveState:
		case kMsgLoadState:
		{
			BString error;
			status_t status = message->what == kMsgSaveState
				? fEmulator->SaveState(error) : fEmulator->LoadState(error);
			if (status != B_OK && !error.IsEmpty())
				ShowAlert(error);
			break;
		}
		case kMsgFullScreen:
			SetFullScreen(!fFullScreen);
			break;
		case kMsgLeaveFullScreen:
			SetFullScreen(false);
			break;
		case kMsgSmooth:
			fView->SetSmooth(!fView->Smooth());
			break;
		default:
			BWindow::MessageReceived(message);
	}
}


void
GameWindow::WindowActivated(bool active)
{
	fInput.SetActive(active);
}


// Full screen: the window without border over the whole screen, the
// pointer hidden with the bar.
void
GameWindow::SetFullScreen(bool fullScreen)
{
	if (fullScreen == fFullScreen)
		return;
	fFullScreen = fullScreen;
	if (fullScreen) {
		fWindowedFrame = Frame();
		BRect screen = BScreen(this).Frame();
		SetLook(B_NO_BORDER_WINDOW_LOOK);
		SetFlags(Flags() & ~B_AUTO_UPDATE_SIZE_LIMITS);
		SetSizeLimits(0, screen.Width(), 0, screen.Height());
		MoveTo(screen.LeftTop());
		ResizeTo(screen.Width(), screen.Height());
	} else {
		SetLook(B_TITLED_WINDOW_LOOK);
		SetFlags(Flags() | B_AUTO_UPDATE_SIZE_LIMITS);
		MoveTo(fWindowedFrame.LeftTop());
		ResizeTo(fWindowedFrame.Width(), fWindowedFrame.Height());
	}
	fView->SetFullScreen(fullScreen);
	fView->MakeFocus();
}
