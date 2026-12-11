#include "Systems.h"

#include <FindDirectory.h>

#include <string.h>

#include "libretro.h"

// Haiku's key codes: the arrows, Return, Backspace, and the letters.
enum {
	kKeyUp = 0x57, kKeyDown = 0x62, kKeyLeft = 0x61, kKeyRight = 0x63,
	kKeyReturn = 0x47, kKeyBackspace = 0x1e,
	kKeyA = 0x3c, kKeyS = 0x3d, kKeyD = 0x3e,
	kKeyQ = 0x27, kKeyW = 0x28, kKeyE = 0x29,
	kKeyT = 0x2b, kKeyF = 0x3f, kKeyG = 0x40, kKeyH = 0x41,
	kKeyI = 0x2e, kKeyJ = 0x42, kKeyK = 0x43, kKeyL = 0x44,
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
static const Control kL2 = { Control::kPadButton, 6 };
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

// The keys and buttons of the Master System's 1 and 2, which lie as these.
static const SystemButton kNES[] = {
	DIRECTIONS(177, 261, 57, 30),
	{ "Select", RETRO_DEVICE_ID_JOYPAD_SELECT, kKeyBackspace, kShare, 403, 303, 36 },
	{ "Start", RETRO_DEVICE_ID_JOYPAD_START, kKeyReturn, kOptions, 526, 303, 36 },
	{ "B", RETRO_DEVICE_ID_JOYPAD_B, kKeyS, kCross, 700, 303, 44 },
	{ "A", RETRO_DEVICE_ID_JOYPAD_A, kKeyD, kCircle, 828, 303, 44 },
};

// Mupen64Plus reads them so with its "alt-map", which gives each C button a
// button of libretro's of its own. The stick's are the arrows, and the
// C buttons the controller's right stick.
static const SystemButton kNintendo64[] = {
	{ "Stick up", kStickUp, kKeyUp, { Control::kPadAxisMinus, 1 }, 505, 283, 14 },
	{ "Stick down", kStickDown, kKeyDown, { Control::kPadAxisPlus, 1 }, 505, 327, 14 },
	{ "Stick left", kStickLeft, kKeyLeft, { Control::kPadAxisMinus, 0 }, 483, 305, 14 },
	{ "Stick right", kStickRight, kKeyRight, { Control::kPadAxisPlus, 0 }, 527, 305, 14 },
	{ "Up", RETRO_DEVICE_ID_JOYPAD_UP, kKeyT, kHatUp, 352, 176, 13 },
	{ "Down", RETRO_DEVICE_ID_JOYPAD_DOWN, kKeyG, kHatDown, 352, 222, 13 },
	{ "Left", RETRO_DEVICE_ID_JOYPAD_LEFT, kKeyF, kHatLeft, 329, 199, 13 },
	{ "Right", RETRO_DEVICE_ID_JOYPAD_RIGHT, kKeyH, kHatRight, 375, 199, 13 },
	{ "Start", RETRO_DEVICE_ID_JOYPAD_START, kKeyReturn, kOptions, 502, 212, 17 },
	{ "A", RETRO_DEVICE_ID_JOYPAD_B, kKeyS, kCross, 628, 244, 19 },
	{ "B", RETRO_DEVICE_ID_JOYPAD_Y, kKeyA, kSquare, 594, 209, 19 },
	{ "Z", RETRO_DEVICE_ID_JOYPAD_L2, kKeyD, kL2, 500, 399, 18 },
	{ "L", RETRO_DEVICE_ID_JOYPAD_SELECT, kKeyQ, kL1, 349, 101, 16 },
	{ "R", RETRO_DEVICE_ID_JOYPAD_R2, kKeyW, kR1, 652, 101, 16 },
	{ "C up", RETRO_DEVICE_ID_JOYPAD_X, kKeyI, { Control::kPadAxisMinus, 3 }, 663, 154, 14 },
	{ "C down", RETRO_DEVICE_ID_JOYPAD_A, kKeyK, { Control::kPadAxisPlus, 3 }, 664, 209, 14 },
	{ "C left", RETRO_DEVICE_ID_JOYPAD_L, kKeyJ, { Control::kPadAxisMinus, 2 }, 636, 182, 14 },
	{ "C right", RETRO_DEVICE_ID_JOYPAD_R, kKeyL, { Control::kPadAxisPlus, 2 }, 693, 182, 14 },
};

static const SystemOption kMupenOptions[] = {
	{ "mupen64plus-alt-map", "True" },
};

// Angrylion draws as the console's own chip did, on the processor: some
// seventy frames a second in QEMU, where OpenGL drew four.
static const SystemOption kMupenChiplessOptions[] = {
	{ "mupen64plus-rdp-plugin", "angrylion" },
	{ "mupen64plus-rsp-plugin", "parallel" },
};

static const char* kMupen64Plus = "mupen64plus_next_libretro.so";
static const char* kFCEUmm = "fceumm_libretro.so";
static const char* kGenesisPlusGX = "genesis_plus_gx_libretro.so";

static const System kSystems[] = {
	{ "md", "Mega Drive", kGenesisPlusGX, 500, kMegaDrive,
		B_COUNT_OF(kMegaDrive) },
	{ "sms", "Master System", kGenesisPlusGX, 0, kMasterSystem,
		B_COUNT_OF(kMasterSystem) },
	{ "gg", "Game Gear", kGenesisPlusGX, 0, kGameGear,
		B_COUNT_OF(kGameGear) },
	{ "nes", "NES", kFCEUmm, 500, kNES, B_COUNT_OF(kNES) },
	{ "n64", "Nintendo 64", kMupen64Plus, 0, kNintendo64,
		B_COUNT_OF(kNintendo64), kMupenOptions, B_COUNT_OF(kMupenOptions),
		kMupenChiplessOptions, B_COUNT_OF(kMupenChiplessOptions) },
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
