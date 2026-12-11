// The photo of a console's controller lying on a table, the button being
// set lit: clicking a button picks it, as its
// field in the list does.
#pragma once

#include <View.h>

#include <map>

class BBitmap;
struct System;

// Sent to the window when a button on the picture is clicked: "button", its
// libretro joypad id.
enum { kMsgControllerButton = 'ctbn' };

class ControllerView : public BView {
public:
	ControllerView();
	~ControllerView() override;

	void SetSystem(const System* system);
	void SetLit(int retroID);  // -1 for none

	void Draw(BRect update) override;
	void FrameResized(float width, float height) override;
	void MouseDown(BPoint where) override;

private:
	BSize PictureSize() const;
	BRect PictureFrame() const;
	BPoint Where(float x, float y) const;  // a place on the picture, in the view
	float Scale() const;
	void DrawTable();
	void DrawCable();
	int ButtonAt(BPoint where) const;

	const System* fSystem = nullptr;
	int fLit = -1;
	std::map<const System*, BBitmap*> fPictures;
	BBitmap* fTable;
};
