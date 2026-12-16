// Sets each console's buttons, for each player, to a key or a game pad
// control: a drawing of the console's controller, and a list of its buttons
// for the keyboard or the game pad. Click a button, in the list or on the
// drawing, then press the key or the game pad's button.
#pragma once

#include <Window.h>

#include <vector>

#include "Input.h"

class BButton;
class BMenuField;
class BStringView;
class ControllerView;

class ControlsWindow : public BWindow {
public:
	// Alone, it is its process's only window, and closing it ends it.
	explicit ControlsWindow(Input& input, bool alone = false);

	// The console's controls alone, titled for it; nullptr leaves it as it is.
	void ShowSystem(const char* id);

	bool QuitRequested() override;
	void FrameResized(float width, float height) override;
	void MessageReceived(BMessage* message) override;

private:
	// A console's list: a field for each of libretro's joypad buttons it has.
	struct Page {
		BView* view = nullptr;  // shown while its console is chosen
		BButton* fields[kRetroButtonCount] = {};
	};

	void SelectSystem(int index);
	void Assign(int retroID);
	void Refresh();

	Input& fInput;
	bool fAlone;
	int fSystem = 0;
	int fPlayer = 0;
	bool fPad = false;  // the game pad's controls, not the keyboard's
	BMenuField* fSystemField;
	ControllerView* fController;
	BStringView* fPadName;
	std::vector<Page> fPage;
};
