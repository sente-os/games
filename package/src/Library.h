// The game the player plays, as Games starts it, and Games' folder of the
// user's files, ~/config/non-packaged/data/Games, where its saves are.
#pragma once

#include <String.h>

struct Game {
	BString path;
	BString system;  // its System's id
	BString name;    // its file's name
	BString title;   // as Games wrote it on the file, or empty

	BString Title() const { return title.IsEmpty() ? name : title; }
};

// A folder of Games' own in ~/config/non-packaged/data/Games, made when
// missing: "saves", "system".
BString UserFolder(const char* subpath);
