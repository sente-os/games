#include "Systems.h"

#include <FindDirectory.h>

#include <string.h>

#include "libretro.h"

// Haiku's key codes: the arrows, Return, Backspace, and A S D, Q W E.
enum {
	kKeyUp = 0x57, kKeyDown = 0x62, kKeyLeft = 0x61, kKeyRight = 0x63,
	kKeyReturn = 0x47, kKeyBackspace = 0x1e,
	kKeyA = 0x3c, kKeyS = 0x3d, kKeyD = 0x3e,
	kKeyQ = 0x27, kKeyW = 0x28, kKeyE = 0x29,
};

// A PlayStation 4 controller, its buttons in the order its HID report has
// them: Square, Cross, Circle, Triangle, L1, R1, L2, R2, Share, Options.
static const Control kHatUp = { Control::kPadHat, 1 };
static const Control kHatRight = { Control::kPadHat, 3 };
static const Control kHatDown = { Control::kPadHat, 5 };
static const Control kHatLeft = { Control::kPadHat, 7 };
static const Control kSquare = { Control::kPadButton, 0 };
static const Control kCross = { Control::kPadButton, 1 };
static const Control kCircle = { Control::kPadButton, 2 };
static const Control kTriangle = { Control::kPadButton, 3 };
static const Control kL1 = { Control::kPadButton, 4 };
static const Control kR1 = { Control::kPadButton, 5 };
static const Control kShare = { Control::kPadButton, 8 };
static const Control kOptions = { Control::kPadButton, 9 };

// The D-pad's four arms, around its middle on the picture.
#define DIRECTIONS(x, y, d, r) \
	{ "Up", RETRO_DEVICE_ID_JOYPAD_UP, kKeyUp, kHatUp, x, y - d, r }, \
	{ "Down", RETRO_DEVICE_ID_JOYPAD_DOWN, kKeyDown, kHatDown, x, y + d, r }, \
	{ "Left", RETRO_DEVICE_ID_JOYPAD_LEFT, kKeyLeft, kHatLeft, x - d, y, r }, \
	{ "Right", RETRO_DEVICE_ID_JOYPAD_RIGHT, kKeyRight, kHatRight, x + d, y, r }

// Genesis Plus GX reads the Mega Drive's A as libretro's Y, B as B, C as A,
// X as L, Y as X, Z as R and Mode as Select. Keys: A S D for A B C, Q W E
// for X Y Z; on the controller, Square Cross Circle and L1 Triangle R1.
// Mode is the small button on the pad's right shoulder.
static const SystemButton kMegaDrive[] = {
	DIRECTIONS(225, 278, 62, 30),
	{ "Start", RETRO_DEVICE_ID_JOYPAD_START, kKeyReturn, kOptions, 484, 258, 40 },
	{ "Mode", RETRO_DEVICE_ID_JOYPAD_SELECT, kKeyBackspace, kShare, 0, 0, 0 },
	{ "A", RETRO_DEVICE_ID_JOYPAD_Y, kKeyA, kSquare, 681, 370, 47 },
	{ "B", RETRO_DEVICE_ID_JOYPAD_B, kKeyS, kCross, 781, 314, 47 },
	{ "C", RETRO_DEVICE_ID_JOYPAD_A, kKeyD, kCircle, 890, 282, 46 },
	{ "X", RETRO_DEVICE_ID_JOYPAD_L, kKeyQ, kL1, 648, 255, 35 },
	{ "Y", RETRO_DEVICE_ID_JOYPAD_X, kKeyW, kTriangle, 739, 210, 35 },
	{ "Z", RETRO_DEVICE_ID_JOYPAD_R, kKeyE, kR1, 833, 182, 35 },
};

// Its buttons 1 and 2 are the Mega Drive's B and C: the same keys and
// buttons. Start is the console's Pause, which is not on the pad.
static const SystemButton kMasterSystem[] = {
	DIRECTIONS(287, 232, 62, 30),
	{ "Pause", RETRO_DEVICE_ID_JOYPAD_START, kKeyReturn, kOptions, 0, 0, 0 },
	{ "1", RETRO_DEVICE_ID_JOYPAD_B, kKeyS, kCross, 604, 322, 42 },
	{ "2", RETRO_DEVICE_ID_JOYPAD_A, kKeyD, kCircle, 742, 330, 42 },
};

static const SystemButton kGameGear[] = {
	DIRECTIONS(193, 235, 36, 24),
	{ "Start", RETRO_DEVICE_ID_JOYPAD_START, kKeyReturn, kOptions, 822, 232, 24 },
	{ "1", RETRO_DEVICE_ID_JOYPAD_B, kKeyS, kCross, 803, 350, 30 },
	{ "2", RETRO_DEVICE_ID_JOYPAD_A, kKeyD, kCircle, 877, 310, 30 },
};

static const char* kGenesisPlusGX = "genesis_plus_gx_libretro.so";

static const System kSystems[] = {
	{ "md", "Mega Drive", kGenesisPlusGX, 500, kMegaDrive,
		B_COUNT_OF(kMegaDrive) },
	{ "sms", "Master System", kGenesisPlusGX, 0, kMasterSystem,
		B_COUNT_OF(kMasterSystem) },
	{ "gg", "Game Gear", kGenesisPlusGX, 0, kGameGear,
		B_COUNT_OF(kGameGear) },
};


const System*
Systems()
{
	return kSystems;
}


int
SystemCount()
{
	return B_COUNT_OF(kSystems);
}


const System*
SystemByID(const char* id)
{
	for (const System& system : kSystems) {
		if (id != nullptr && strcmp(system.id, id) == 0)
			return &system;
	}
	return nullptr;
}


BPath
DataFile(const char* name)
{
	// Not beside the program: the player runs from data/Games and from
	// each game's copy in the cache.
	BPath path;
	find_directory(B_SYSTEM_DATA_DIRECTORY, &path);
	path.Append("Games");
	path.Append(name);
	return path;
}
