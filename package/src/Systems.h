// The consoles the player plays: each one's libretro core and its pad's
// buttons. A console is added here, in Games' Console with its files and
// where its games are found, and with its core's package.
#pragma once

#include <Path.h>
#include <SupportDefs.h>

#include "Input.h"

struct SystemButton {
	const char* name;   // as on the console's pad
	uint8 retroID;      // the libretro joypad button the core reads for it
	uint8 key;          // player one's key, by Haiku's key code; 0 for none
	Control pad;        // on a PlayStation 4 controller
	// Its middle and size on the picture of the controller, 1000 wide
	// (scripts/controllers.sh); a radius of 0 when it is not there.
	float x, y, radius;
};

struct System {
	const char* id;          // in the settings and Games' library
	const char* name;
	const char* core;        // in libretro/ under an add-ons directory
	float cable;             // where its pad's cable leaves the top of its
	                         // picture, to go on to the window's; 0 for none
	const SystemButton* buttons;
	int buttonCount;
};

const System* Systems();
int SystemCount();
const System* SystemByID(const char* id);

// A file of the player's data, in the system's data/Games:
// controllers/<id>.png.
BPath DataFile(const char* name);
