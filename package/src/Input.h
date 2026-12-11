// The pads' buttons for two players, from the keyboard and game pads, as the
// user set them in the Controls window, for each system: each button has a
// key and a game pad control. Player one also has the keyboard; player N has
// game pad N. A thread of its own looks at them, game or not.
#pragma once

#include <Locker.h>
#include <Messenger.h>
#include <OS.h>
#include <String.h>

#include <atomic>
#include <map>

class BJoystick;
struct System;

// What presses a button: a key, or a game pad's button, hat direction or
// stick direction.
struct Control {
	enum Kind : uint8 { kNone, kKey, kPadButton, kPadHat, kPadAxisMinus,
		kPadAxisPlus };
	uint8 kind = kNone;
	uint8 code = 0;  // key code, button index, hat direction or axis index

	bool operator==(const Control& other) const
		{ return kind == other.kind && code == other.code; }
};

// A pad's buttons by libretro's numbers for its joypad's, and after them its
// analog stick's directions.
enum {
	kJoypadButtonCount = 16,
	kStickUp = kJoypadButtonCount, kStickDown, kStickLeft, kStickRight,
	kRetroButtonCount
};
enum { kPlayerCount = 2 };

// Sent to the capture's target when a key or pad control was pressed, or
// the capture was cancelled ("cancelled").
enum { kMsgControlCaptured = 'capt' };

class Input {
public:
	Input();
	~Input();

	// The system the game plays, whose buttons Buttons() reads.
	void SetSystem(const System* system);
	// The keyboard and the game pads count only while the game's window is
	// active, so that of several games only the one in front plays.
	void SetActive(bool active) { fActive = active; }
	// libretro's joypad buttons, a bit for each, pressed now.
	uint16 Buttons(unsigned port) const
		{ return port < kPlayerCount ? (uint16)fButtons[port].load() : 0; }
	// The analog stick, from -32767, left or up, to 32767.
	int16 Stick(unsigned port, bool vertical) const
		{ return port < kPlayerCount ? fStick[port][vertical].load() : 0; }

	Control KeyFor(const System* system, int player, int retroID);
	Control PadFor(const System* system, int player, int retroID);
	void RestoreDefaults(const System* system);
	BString Name(int player, const Control& control);
	BString PadName(int player);  // the game pad's, or empty when none

	// The next key, or press on the player's game pad, sets that button and
	// goes to target as kMsgControlCaptured, instead of to the game.
	void Capture(BMessenger target, const System* system, int player,
		int retroID, bool pad);
	void CancelCapture();

private:
	struct Bindings {
		Control keys[kPlayerCount][kRetroButtonCount];
		Control pads[kPlayerCount][kRetroButtonCount];
	};

	static int32 PollThread(void* input);
	void Poll();
	uint32 KeyboardButtons(const Bindings& bindings, const uint8* keyStates,
		int player) const;
	uint32 PadButtons(const Bindings& bindings, int player) const;
	bool Pressed(BJoystick& pad, const Control& control) const;
	int16 StickAxis(const Bindings& bindings, int player, uint32 keys,
		int minus, int plus) const;
	int32 Push(BJoystick& pad, const Control& control) const;
	void LetGo();
	void Captured(Control control);
	Control NewPadPress(BJoystick& pad);
	void OpenPads();
	Bindings& BindingsFor(const System* system);
	static Bindings Defaults(const System* system);
	void Load();
	void Save();

	BLocker fLock;
	std::map<BString, Bindings> fBindings;
	const System* fSystem = nullptr;
	std::atomic<bool> fActive{false};
	std::atomic<uint32> fButtons[kPlayerCount] = {};
	std::atomic<int16> fStick[kPlayerCount][2] = {};
	BJoystick* fPad[kPlayerCount] = {};
	BString fPadDevice[kPlayerCount];
	bigtime_t fNextScan = 0;
	thread_id fThread = -1;
	std::atomic<bool> fQuit{false};

	bool fCapturing = false;
	BMessenger fCaptureTarget;
	const System* fCaptureSystem = nullptr;
	int fCapturePlayer = 0;
	int fCaptureButton = 0;
	bool fCapturePad = false;
	uint8 fLastKeyStates[16] = {};
	uint32 fLastPadButtons = 0;
	uint8 fLastHat = 0;
	int16 fCaptureAxes[16] = {};  // where the sticks and triggers rest
};
