#include "ControlsWindow.h"

#include <Application.h>
#include <Box.h>
#include <Button.h>
#include <GroupView.h>
#include <LayoutBuilder.h>
#include <MenuField.h>
#include <MenuItem.h>
#include <PopUpMenu.h>
#include <SeparatorView.h>
#include <String.h>
#include <StringView.h>

#include <string.h>

#include <algorithm>

#include "ControllerView.h"
#include "Systems.h"

enum {
	kMsgSystem = 'sstm',
	kMsgPlayer = 'plyr',
	kMsgInput = 'inpt',
	kMsgAssign = 'asgn',
	kMsgDefaults = 'dflt',
};

static BMenuField*
MenuField(const char* label, const char* const* items, int count,
	uint32 what, const char* field)
{
	BPopUpMenu* menu = new BPopUpMenu(label);
	for (int i = 0; i < count; i++) {
		BMessage* message = new BMessage(what);
		message->AddInt32(field, i);
		menu->AddItem(new BMenuItem(items[i], message));
	}
	menu->ItemAt(0)->SetMarked(true);
	return new BMenuField(label, nullptr, menu);
}


ControlsWindow::ControlsWindow(Input& input, bool alone)
	:
	BWindow(BRect(100, 100, 500, 500), "Controls", B_TITLED_WINDOW,
		B_NOT_RESIZABLE | B_NOT_ZOOMABLE | B_AUTO_UPDATE_SIZE_LIMITS
			| B_ASYNCHRONOUS_CONTROLS),
	fInput(input),
	fAlone(alone),
	fPage(SystemCount())
{
	float em = be_plain_font->Size();

	std::vector<const char*> systemNames;
	for (int i = 0; i < SystemCount(); i++)
		systemNames.push_back(Systems()[i].name);
	fSystemField = MenuField("system", systemNames.data(), SystemCount(),
		kMsgSystem, "system");
	const char* players[] = { "Player 1", "Player 2" };
	BMenuField* playerField = MenuField("player", players, kPlayerCount,
		kMsgPlayer, "player");
	const char* inputs[] = { "Keyboard", "Game pad" };
	BMenuField* inputField = MenuField("input", inputs, 2, kMsgInput, "pad");
	fPadName = new BStringView("pad", "");
	fController = new ControllerView();

	// A list for each console: its buttons, each with its field. Only the
	// console's shown, so that the window is sized to its list alone.
	BGroupView* pages = new BGroupView("pages", B_VERTICAL, 0);
	for (int s = 0; s < SystemCount(); s++) {
		const System& system = Systems()[s];
		BLayoutBuilder::Grid<> grid(B_USE_SMALL_SPACING, B_USE_SMALL_SPACING);
		grid.SetInsets(B_USE_DEFAULT_SPACING);
		// Two columns, the pad's directions and Start, then its buttons; more
		// for a pad of many, no column longer than six, so that the window
		// fits a screen 540 tall.
		int columns = std::max(2, (system.buttonCount + 5) / 6);
		int rows = (system.buttonCount + columns - 1) / columns;
		for (int i = 0; i < system.buttonCount; i++) {
			const SystemButton& button = system.buttons[i];
			BString label;
			label.SetToFormat("%s:", button.name);
			BStringView* name = new BStringView(nullptr, label);
			name->SetAlignment(B_ALIGN_RIGHT);
			BMessage* message = new BMessage(kMsgAssign);
			message->AddInt32("button", button.retroID);
			BButton* field = new BButton(nullptr, "", message);
			field->SetExplicitMinSize(BSize(em * 8, B_SIZE_UNSET));
			field->SetExplicitMaxSize(BSize(B_SIZE_UNLIMITED, B_SIZE_UNSET));
			fPage[s].fields[button.retroID] = field;
			int column = i / rows * 2;
			grid.Add(name, column, i % rows).Add(field, column + 1, i % rows);
		}
		fPage[s].view = grid.View();
		pages->AddChild(fPage[s].view);
	}
	BBox* buttons = new BBox("buttons");
	buttons->SetLabel("Gameplay buttons");
	buttons->AddChild(pages);

	// The controller on its table edge to edge; the settings beside it.
	BLayoutBuilder::Group<>(this, B_HORIZONTAL, 0)
		.Add(fController, 3)
		.Add(new BSeparatorView(B_VERTICAL))
		.AddGroup(B_VERTICAL, B_USE_DEFAULT_SPACING, 0)
			.SetInsets(B_USE_WINDOW_SPACING)
			.Add(fSystemField)
			.Add(playerField)
			.Add(buttons)
			.AddGroup(B_HORIZONTAL)
				.Add(new BStringView("input label", "Input:"))
				.Add(inputField)
			.End()
			.Add(fPadName)
			.AddGroup(B_HORIZONTAL)
				.AddGlue()
				.Add(new BButton("defaults", "Restore defaults",
					new BMessage(kMsgDefaults)))
			.End()
		.End();

	SelectSystem(0);
	CenterOnScreen();
}


// Opened for a console, from Games' settings under its emulator or from a
// game, it is that console's alone: no pop-up to go to another's.
void
ControlsWindow::ShowSystem(const char* id)
{
	for (int i = 0; id != nullptr && i < SystemCount(); i++) {
		if (strcmp(Systems()[i].id, id) == 0) {
			fInput.CancelCapture();
			fSystemField->Menu()->ItemAt(i)->SetMarked(true);
			SelectSystem(i);
			if (!fSystemField->IsHidden(fSystemField))
				fSystemField->Hide();
			BString title;
			title.SetToFormat("%s controls", Systems()[i].name);
			SetTitle(title);
			ResizeToPreferred();
			if (IsHidden())
				CenterOnScreen();
		}
	}
}


bool
ControlsWindow::QuitRequested()
{
	fInput.CancelCapture();
	if (fAlone) {
		// The process's only window: closing it ends the process.
		be_app->PostMessage(B_QUIT_REQUESTED);
		return true;
	}
	Hide();
	return false;  // the app quits it
}


// Grown for a console of many buttons, it is kept all on the screen.
void
ControlsWindow::FrameResized(float width, float height)
{
	BWindow::FrameResized(width, height);
	MoveOnScreen(B_MOVE_IF_PARTIALLY_OFFSCREEN);
}


void
ControlsWindow::MessageReceived(BMessage* message)
{
	switch (message->what) {
		case kMsgSystem:
			fInput.CancelCapture();
			SelectSystem(message->GetInt32("system", 0));
			break;
		case kMsgPlayer:
			fInput.CancelCapture();
			fPlayer = message->GetInt32("player", 0);
			Refresh();
			break;
		case kMsgInput:
			fInput.CancelCapture();
			fPad = message->GetInt32("pad", 0) == 1;
			Refresh();
			break;
		case kMsgAssign:
		case kMsgControllerButton:
			Assign(message->GetInt32("button", 0));
			break;
		case kMsgDefaults:
			fInput.CancelCapture();
			fInput.RestoreDefaults(&Systems()[fSystem]);
			Refresh();
			break;
		case kMsgControlCaptured:
			fController->SetLit(-1);
			Refresh();
			break;
		default:
			BWindow::MessageReceived(message);
	}
}


void
ControlsWindow::SelectSystem(int index)
{
	// Hidden of itself, not for the window's being hidden yet: Show() and
	// Hide() count.
	for (int s = 0; s < SystemCount(); s++) {
		BView* view = fPage[s].view;
		if (s == index && view->IsHidden(view))
			view->Show();
		else if (s != index && !view->IsHidden(view))
			view->Hide();
	}
	fSystem = index;
	fController->SetSystem(&Systems()[index]);
	Refresh();
	// As large as what it shows, which is the console's list of buttons.
	ResizeToPreferred();
}


// The button lit on the drawing and its field waiting for a key or press.
void
ControlsWindow::Assign(int retroID)
{
	BButton* field = fPage[fSystem].fields[retroID];
	if (field == nullptr)
		return;
	fInput.CancelCapture();
	Refresh();
	fController->SetLit(retroID);
	field->SetLabel(fPad ? "Press on the pad…" : "Press a key…");
	fInput.Capture(BMessenger(this), &Systems()[fSystem], fPlayer, retroID,
		fPad);
}


void
ControlsWindow::Refresh()
{
	const System* system = &Systems()[fSystem];
	Page& page = fPage[fSystem];
	for (int i = 0; i < kRetroButtonCount; i++) {
		if (page.fields[i] == nullptr)
			continue;
		Control control = fPad ? fInput.PadFor(system, fPlayer, i)
			: fInput.KeyFor(system, fPlayer, i);
		page.fields[i]->SetLabel(fInput.Name(fPlayer, control));
	}
	BString pad = fInput.PadName(fPlayer);
	if (!fPad)
		fPadName->SetText("");
	else
		fPadName->SetText(pad.IsEmpty() ? "No game pad connected" : pad.String());
}
