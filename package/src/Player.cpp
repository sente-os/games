// Games' player: one game, "Player <system> <path>", in a process of
// its own, as a copy of this program named after the game, or the Controls
// window alone, "Player --controls [<system>]", which Games opens.

#include <Application.h>
#include <Path.h>

#include <stdio.h>
#include <string.h>

#include "Attributes.h"
#include "ControlsWindow.h"
#include "GameWindow.h"
#include "Input.h"
#include "Library.h"
#include "Log.h"
#include "Messages.h"

// The Controls window, in whichever process asks for it.
class ControlsOpener {
public:
	explicit ControlsOpener(Input& input) : fInput(input) {}

	void Open(const char* system)
	{
		if (fControls == nullptr)
			fControls = new ControlsWindow(fInput);
		if (fControls->Lock()) {
			fControls->ShowSystem(system);
			if (fControls->IsHidden())
				fControls->Show();
			fControls->Activate();
			fControls->Unlock();
		}
	}

	void Close()
	{
		if (fControls != nullptr && fControls->Lock())
			fControls->Quit();
		fControls = nullptr;
	}

private:
	Input& fInput;
	ControlsWindow* fControls = nullptr;
};


// A game: its window, until it closes.
class PlayerApp : public BApplication {
public:
	PlayerApp(const char* system, const char* path, bool fullScreen)
		:
		BApplication(PlayerSignature(path)),
		fControls(fInput)
	{
		Game game;
		game.system = system;
		game.path = path;
		game.title = GameTitle(path);
		game.name = BPath(path).Leaf();
		GameWindow* window = new GameWindow(fInput, game);
		window->Show();
		// Full screen from the start, as Games is set for the game; Alt+F
		// still turns it back into a window.
		if (fullScreen)
			window->PostMessage(kMsgFullScreen);
	}

	bool QuitRequested() override
	{
		fControls.Close();
		return BApplication::QuitRequested();
	}

	void MessageReceived(BMessage* message) override
	{
		switch (message->what) {
			case kMsgControls:
				fControls.Open(message->GetString("system", nullptr));
				break;
			default:
				BApplication::MessageReceived(message);
		}
	}

private:
	Input fInput;
	ControlsOpener fControls;
};


// The Controls window alone, until it closes.
class ControlsApp : public BApplication {
public:
	explicit ControlsApp(const char* system)
		:
		BApplication(kPlayerSignature)
	{
		fControls = new ControlsWindow(fInput, true);
		fControls->ShowSystem(system);
		fControls->Show();
	}

	void MessageReceived(BMessage* message) override
	{
		if (message->what != kMsgControls) {
			BApplication::MessageReceived(message);
			return;
		}
		if (fControls->Lock()) {
			fControls->ShowSystem(message->GetString("system", nullptr));
			if (fControls->IsHidden())
				fControls->Show();
			fControls->Activate();
			fControls->Unlock();
		}
	}

private:
	Input fInput;
	ControlsWindow* fControls;
};


int
main(int argc, char** argv)
{
	StartLog();
	bool fullScreen = argc == 4 && strcmp(argv[3], "--full-screen") == 0;
	if ((argc == 3 || fullScreen) && strcmp(argv[1], "--controls") != 0) {
		PlayerApp app(argv[1], argv[2], fullScreen);
		app.Run();
	} else if (argc >= 2 && strcmp(argv[1], "--controls") == 0) {
		ControlsApp app(argc == 3 ? argv[2] : nullptr);
		app.Run();
	} else {
		Log(LOG_ERR, "started with %d arguments, neither a game nor --controls",
			argc - 1);
		fprintf(stderr, "Usage: Player <system> <path> [--full-screen]\n"
			"       Player --controls [<system>]\n");
		return 1;
	}
	return 0;
}
