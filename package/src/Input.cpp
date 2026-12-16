#include "Input.h"

#include <Autolock.h>
#include <Directory.h>
#include <File.h>
#include <FindDirectory.h>
#include <InterfaceDefs.h>
#include <Joystick.h>
#include <Message.h>
#include <Path.h>

#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <algorithm>

#include "Log.h"
#include "Systems.h"
#include "libretro.h"

static const char* kPlayStationButtons[] = { "Square", "Cross", "Circle",
	"Triangle", "L1", "R1", "L2", "R2", "Share", "Options", "L3", "R3", "PS",
	"Touch pad" };
static const uint16 kSonyVendor = 0x054c;

static const uint8 kEscape = 0x01;

// How far a stick moves before it counts: half way.
static const int16 kStickThreshold = 16384;

// How often the keys and pads are looked at: every 4 ms, a quarter of a frame.
static const bigtime_t kPollInterval = 4000;

static bool
KeyDown(const uint8* states, uint8 code)
{
	return states[code >> 3] & (1 << (7 - (code & 7)));
}

// Whether a hat's direction (1 up, 2 up-right, ... 8 up-left) includes one of
// the four: up (1), right (3), down (5) or left (7).
static bool
HatIncludes(uint8 hat, uint8 direction)
{
	if (hat == 0)
		return false;
	int distance = abs((int)hat - direction);
	return distance <= 1 || distance == 7;
}

static BString
KeyName(uint8 code)
{
	static const struct { uint8 code; const char* name; } kNames[] = {
		{ 0x01, "Esc" }, { 0x1e, "Backspace" }, { 0x26, "Tab" },
		{ 0x3b, "Caps Lock" }, { 0x47, "Return" }, { 0x4b, "Left Shift" },
		{ 0x56, "Right Shift" }, { 0x57, "↑" }, { 0x5b, "Enter" },
		{ 0x5c, "Left Ctrl" }, { 0x5d, "Left Alt" }, { 0x5e, "Space" },
		{ 0x5f, "Right Alt" }, { 0x60, "Right Ctrl" }, { 0x61, "←" },
		{ 0x62, "↓" }, { 0x63, "→" }, { 0x66, "Left Option" },
		{ 0x67, "Right Option" }, { 0x68, "Menu" },
	};
	for (const auto& key : kNames) {
		if (key.code == code)
			return key.name;
	}

	BString name;
	key_map* map;
	char* chars;
	get_key_map(&map, &chars);
	if (map != nullptr && chars != nullptr && code < 128) {
		const char* character = chars + map->normal_map[code];
		if (character[0] > 0)
			name.SetTo(character + 1, character[0]);
	}
	free(map);
	free(chars);
	if (name.IsEmpty() || (uint8)name[0] < ' ')
		name.SetToFormat("Key 0x%02x", code);
	else if (name.Length() == 1)
		name.ToUpper();
	return name;
}

static BString
SettingsPath()
{
	BPath path;
	find_directory(B_USER_SETTINGS_DIRECTORY, &path, true);
	path.Append("Games");
	create_directory(path.Path(), 0755);
	path.Append("Controls");
	return path.Path();
}


Input::Input()
	:
	fLock("input")
{
	Load();
	fThread = spawn_thread(PollThread, "input", B_DISPLAY_PRIORITY, this);
	resume_thread(fThread);
}


Input::~Input()
{
	fQuit = true;
	status_t result;
	wait_for_thread(fThread, &result);
	for (BJoystick* pad : fPad)
		delete pad;
}


void
Input::SetSystem(const System* system)
{
	BAutolock lock(fLock);
	fSystem = system;
}


int32
Input::PollThread(void* input)
{
	Input* self = (Input*)input;
	while (!self->fQuit) {
		self->Poll();
		snooze(kPollInterval);
	}
	return 0;
}


void
Input::Poll()
{
	BAutolock lock(fLock);
	if (system_time() >= fNextScan) {
		OpenPads();
		fNextScan = system_time() + 2000000;
	}
	for (int i = 0; i < kPlayerCount; i++) {
		if (fPad[i] != nullptr && fPad[i]->Update() != B_OK) {  // unplugged
			delete fPad[i];
			fPad[i] = nullptr;
			fPadDevice[i] = "";
		}
	}

	key_info keys;
	if (get_key_info(&keys) != B_OK)
		return;

	if (fCapturing) {
		LetGo();
		if (KeyDown(keys.key_states, kEscape)) {
			CancelCapture();
		} else if (!fCapturePad) {
			for (uint8 code = 1; code < 128; code++) {
				if (KeyDown(keys.key_states, code)
					&& !KeyDown(fLastKeyStates, code)) {
					Captured({ Control::kKey, code });
					break;
				}
			}
		} else if (fPad[fCapturePlayer] != nullptr) {
			Control control = NewPadPress(*fPad[fCapturePlayer]);
			if (control.kind != Control::kNone)
				Captured(control);
		}
		memcpy(fLastKeyStates, keys.key_states, sizeof(fLastKeyStates));
		return;
	}
	memcpy(fLastKeyStates, keys.key_states, sizeof(fLastKeyStates));

	// Alt with a key is a shortcut, not the game.
	bool keyboard = fActive && (keys.modifiers & B_COMMAND_KEY) == 0;
	if (fSystem == nullptr || !fActive) {
		LetGo();
		return;
	}
	const Bindings& bindings = BindingsFor(fSystem);
	for (int player = 0; player < kPlayerCount; player++) {
		uint32 pressed = keyboard
			? KeyboardButtons(bindings, keys.key_states, player) : 0;
		fButtons[player] = pressed | PadButtons(bindings, player);
		fStick[player][0] = StickAxis(bindings, player, pressed, kStickLeft,
			kStickRight);
		fStick[player][1] = StickAxis(bindings, player, pressed, kStickUp,
			kStickDown);
	}
}


void
Input::LetGo()
{
	for (int player = 0; player < kPlayerCount; player++) {
		fButtons[player] = 0;
		fStick[player][0] = fStick[player][1] = 0;
	}
}


// How far a stick is pushed between two of its directions: a key all the way,
// a game pad's own stick as far as it is.
int16
Input::StickAxis(const Bindings& bindings, int player, uint32 keys, int minus,
	int plus) const
{
	const int32 kFar = 32767;
	int32 pushed = (keys & (1u << plus) ? kFar : 0)
		- (keys & (1u << minus) ? kFar : 0);
	BJoystick* pad = fPad[player];
	if (pad != nullptr) {
		pushed += Push(*pad, bindings.pads[player][plus])
			- Push(*pad, bindings.pads[player][minus]);
	}
	return (int16)std::clamp(pushed, -kFar, kFar);
}


int32
Input::Push(BJoystick& pad, const Control& control) const
{
	if (control.kind != Control::kPadAxisMinus
		&& control.kind != Control::kPadAxisPlus)
		return Pressed(pad, control) ? 32767 : 0;
	int16 axes[16];
	if (control.code >= pad.CountAxes() || pad.CountAxes() > 16
		|| pad.GetAxisValues(axes) != B_OK)
		return 0;
	int32 value = axes[control.code];
	return std::max<int32>(0, control.kind == Control::kPadAxisMinus ? -value : value);
}


uint32
Input::KeyboardButtons(const Bindings& bindings, const uint8* keyStates,
	int player) const
{
	uint32 buttons = 0;
	for (int i = 0; i < kRetroButtonCount; i++) {
		const Control& key = bindings.keys[player][i];
		if (key.kind == Control::kKey && KeyDown(keyStates, key.code))
			buttons |= 1u << i;
	}
	return buttons;
}


uint32
Input::PadButtons(const Bindings& bindings, int player) const
{
	BJoystick* pad = fPad[player];
	if (pad == nullptr)
		return 0;
	uint32 buttons = 0;
	for (int i = 0; i < kRetroButtonCount; i++) {
		if (Pressed(*pad, bindings.pads[player][i]))
			buttons |= 1u << i;
	}

	// The left stick works as the D-pad as well, where the pad has no stick.
	if (bindings.pads[player][kStickUp].kind != Control::kNone)
		return buttons;
	int16 axes[16];
	if (pad->CountAxes() >= 2 && pad->CountAxes() <= 16
		&& pad->GetAxisValues(axes) == B_OK) {
		if (axes[0] < -kStickThreshold)
			buttons |= 1 << RETRO_DEVICE_ID_JOYPAD_LEFT;
		if (axes[0] > kStickThreshold)
			buttons |= 1 << RETRO_DEVICE_ID_JOYPAD_RIGHT;
		if (axes[1] < -kStickThreshold)
			buttons |= 1 << RETRO_DEVICE_ID_JOYPAD_UP;
		if (axes[1] > kStickThreshold)
			buttons |= 1 << RETRO_DEVICE_ID_JOYPAD_DOWN;
	}
	return buttons;
}


bool
Input::Pressed(BJoystick& pad, const Control& control) const
{
	switch (control.kind) {
		case Control::kPadButton:
			return control.code < 32 && (pad.ButtonValues() & (1u << control.code));
		case Control::kPadHat:
		{
			uint8 hats[8];
			return pad.CountHats() > 0 && pad.CountHats() <= 8
				&& pad.GetHatValues(hats) == B_OK
				&& HatIncludes(hats[0], control.code);
		}
		case Control::kPadAxisMinus:
		case Control::kPadAxisPlus:
		{
			int16 axes[16];
			if (control.code >= pad.CountAxes() || pad.CountAxes() > 16
				|| pad.GetAxisValues(axes) != B_OK)
				return false;
			return control.kind == Control::kPadAxisMinus
				? axes[control.code] < -kStickThreshold
				: axes[control.code] > kStickThreshold;
		}
		default:
			return false;
	}
}


// A button, hat direction or stick direction pressed since the last look.
Control
Input::NewPadPress(BJoystick& pad)
{
	Control control;
	uint32 buttons = pad.ButtonValues();
	uint32 pressed = buttons & ~fLastPadButtons;
	fLastPadButtons = buttons;
	for (uint8 i = 0; i < 32 && control.kind == Control::kNone; i++) {
		if (pressed & (1u << i))
			control = { Control::kPadButton, i };
	}

	uint8 hats[8] = {};
	if (pad.CountHats() > 0 && pad.CountHats() <= 8)
		pad.GetHatValues(hats);
	uint8 hat = hats[0];
	if (control.kind == Control::kNone && hat != fLastHat && hat % 2 == 1)
		control = { Control::kPadHat, hat };  // up, right, down or left
	fLastHat = hat;

	// A stick or trigger moved past half way from where it rested.
	int16 axes[16];
	if (control.kind == Control::kNone && pad.CountAxes() <= 16
		&& pad.GetAxisValues(axes) == B_OK) {
		for (uint8 i = 0; i < pad.CountAxes(); i++) {
			if (axes[i] < -kStickThreshold && fCaptureAxes[i] >= -kStickThreshold)
				return { Control::kPadAxisMinus, i };
			if (axes[i] > kStickThreshold && fCaptureAxes[i] <= kStickThreshold)
				return { Control::kPadAxisPlus, i };
		}
	}
	return control;
}


Control
Input::KeyFor(const System* system, int player, int retroID)
{
	BAutolock lock(fLock);
	return BindingsFor(system).keys[player][retroID];
}


Control
Input::PadFor(const System* system, int player, int retroID)
{
	BAutolock lock(fLock);
	return BindingsFor(system).pads[player][retroID];
}


void
Input::RestoreDefaults(const System* system)
{
	BAutolock lock(fLock);
	fBindings[system->id] = Defaults(system);
	Save();
}


Input::Bindings&
Input::BindingsFor(const System* system)
{
	auto found = fBindings.find(system->id);
	if (found == fBindings.end())
		found = fBindings.emplace(system->id, Defaults(system)).first;
	return found->second;
}


// Player one's keys and both players' pads, as Systems.cpp has them.
Input::Bindings
Input::Defaults(const System* system)
{
	Bindings bindings;
	for (int i = 0; i < system->buttonCount; i++) {
		const SystemButton& button = system->buttons[i];
		if (button.key != 0)
			bindings.keys[0][button.retroID] = { Control::kKey, button.key };
		for (int player = 0; player < kPlayerCount; player++)
			bindings.pads[player][button.retroID] = button.pad;
	}
	return bindings;
}


// A pad's maker, 0 where the system does not tell it: air/OS's BJoystick
// does, Haiku's has no such function.
template<typename Joystick>
static auto
VendorOf(Joystick* pad, int) -> decltype(pad->GetDeviceIDs(nullptr, nullptr), uint16())
{
	uint16 vendor = 0, product = 0;
	pad->GetDeviceIDs(&vendor, &product);
	return vendor;
}


template<typename Joystick>
static uint16
VendorOf(Joystick*, long)
{
	return 0;
}


BString
Input::Name(int player, const Control& control)
{
	BAutolock lock(fLock);
	BJoystick* pad = fPad[player];
	BString name;
	switch (control.kind) {
		case Control::kKey:
			return KeyName(control.code);
		case Control::kPadButton:
		{
			uint16 vendor = pad != nullptr ? VendorOf(pad, 0) : 0;
			// The defaults are a PlayStation 4 controller's: its names until
			// another pad is plugged in.
			if ((pad == nullptr || vendor == kSonyVendor)
				&& control.code < B_COUNT_OF(kPlayStationButtons))
				return kPlayStationButtons[control.code];
			if (pad != nullptr && pad->GetButtonNameAt(control.code, &name) == B_OK
				&& !name.IsEmpty())
				return name;
			name.SetToFormat("Button %d", control.code + 1);
			return name;
		}
		case Control::kPadHat:
		{
			static const char* kDirections[] = { "", "up", "", "right", "",
				"down", "", "left", "" };
			name.SetToFormat("D-pad %s", kDirections[control.code % 9]);
			return name;
		}
		case Control::kPadAxisMinus:
		case Control::kPadAxisPlus:
			if (pad == nullptr || pad->GetAxisNameAt(control.code, &name) != B_OK
				|| name.IsEmpty())
				name.SetToFormat("Axis %d", control.code + 1);
			name << (control.kind == Control::kPadAxisMinus ? " −" : " +");
			return name;
		default:
			return "—";
	}
}


BString
Input::PadName(int player)
{
	BAutolock lock(fLock);
	BString name;
	if (fPad[player] != nullptr && fPad[player]->GetControllerName(&name) != B_OK)
		name = fPadDevice[player];
	return name;
}


void
Input::Capture(BMessenger target, const System* system, int player,
	int retroID, bool pad)
{
	BAutolock lock(fLock);
	fCaptureTarget = target;
	fCaptureSystem = system;
	fCapturePlayer = player;
	fCaptureButton = retroID;
	fCapturePad = pad;
	BJoystick* gamePad = fPad[player];
	fLastPadButtons = 0;
	fLastHat = 0;
	memset(fCaptureAxes, 0, sizeof(fCaptureAxes));
	if (gamePad != nullptr) {
		fLastPadButtons = gamePad->ButtonValues();
		uint8 hats[8] = {};
		if (gamePad->CountHats() > 0 && gamePad->CountHats() <= 8)
			gamePad->GetHatValues(hats);
		fLastHat = hats[0];
		if (gamePad->CountAxes() <= 16)
			gamePad->GetAxisValues(fCaptureAxes);
	}
	fCapturing = true;
}


void
Input::CancelCapture()
{
	BAutolock lock(fLock);
	if (!fCapturing)
		return;
	fCapturing = false;
	BMessage message(kMsgControlCaptured);
	message.AddInt32("player", fCapturePlayer);
	message.AddInt32("button", fCaptureButton);
	message.AddBool("pad", fCapturePad);
	message.AddBool("cancelled", true);
	fCaptureTarget.SendMessage(&message);
}


void
Input::Captured(Control control)
{
	fCapturing = false;
	Bindings& bindings = BindingsFor(fCaptureSystem);
	(fCapturePad ? bindings.pads : bindings.keys)[fCapturePlayer][fCaptureButton]
		= control;
	Save();
	BMessage message(kMsgControlCaptured);
	message.AddInt32("player", fCapturePlayer);
	message.AddInt32("button", fCaptureButton);
	message.AddBool("pad", fCapturePad);
	fCaptureTarget.SendMessage(&message);
}


// Opens game pads plugged in since the last look: the first for player one,
// the next for player two.
void
Input::OpenPads()
{
	if (fPad[0] != nullptr && fPad[1] != nullptr)
		return;
	BJoystick scanner;
	scanner.RescanDevices();
	for (int32 i = 0; i < scanner.CountDevices(); i++) {
		char device[B_OS_NAME_LENGTH];
		if (scanner.GetDeviceName(i, device) != B_OK
			|| fPadDevice[0] == device || fPadDevice[1] == device)
			continue;
		int player = fPad[0] == nullptr ? 0 : fPad[1] == nullptr ? 1 : -1;
		if (player < 0)
			return;
		BJoystick* pad = new BJoystick;
		if (pad->Open(device, true) < 0 || pad->CountButtons() == 0) {
			delete pad;
			continue;
		}
		BString name;
		pad->GetControllerName(&name);
		Log(LOG_INFO, "player %d's game pad: %s (%s)", player + 1,
			name.String(), device);
		fPad[player] = pad;
		fPadDevice[player] = device;
	}
}


// The settings: for each system and player, "<system> player N keys" and
// "... pads", a control for each of libretro's joypad buttons, as
// kind << 8 | code.
static BString
FieldName(const char* system, int player, const char* what)
{
	BString name;
	name.SetToFormat("%s player %d %s", system, player + 1, what);
	return name;
}


void
Input::Load()
{
	BFile file(SettingsPath(), B_READ_ONLY);
	BMessage settings;
	if (file.InitCheck() != B_OK || settings.Unflatten(&file) != B_OK)
		return;
	for (int s = 0; s < SystemCount(); s++) {
		const System* system = &Systems()[s];
		Bindings& bindings = BindingsFor(system);
		for (int player = 0; player < kPlayerCount; player++) {
			BString keys = FieldName(system->id, player, "keys");
			BString pads = FieldName(system->id, player, "pads");
			for (int i = 0; i < kRetroButtonCount; i++) {
				int32 value;
				if (settings.FindInt32(keys, i, &value) == B_OK)
					bindings.keys[player][i] = { (uint8)(value >> 8), (uint8)value };
				if (settings.FindInt32(pads, i, &value) == B_OK)
					bindings.pads[player][i] = { (uint8)(value >> 8), (uint8)value };
			}
		}
	}
}


void
Input::Save()
{
	BMessage settings;
	for (const auto& [id, bindings] : fBindings) {
		for (int player = 0; player < kPlayerCount; player++) {
			BString keys = FieldName(id, player, "keys");
			BString pads = FieldName(id, player, "pads");
			for (int i = 0; i < kRetroButtonCount; i++) {
				const Control& key = bindings.keys[player][i];
				const Control& pad = bindings.pads[player][i];
				settings.AddInt32(keys, key.kind << 8 | key.code);
				settings.AddInt32(pads, pad.kind << 8 | pad.code);
			}
		}
	}
	BFile file(SettingsPath(), B_WRITE_ONLY | B_CREATE_FILE | B_ERASE_FILE);
	if (file.InitCheck() == B_OK)
		settings.Flatten(&file);
}
