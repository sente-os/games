// What the player reads and writes of the details Games writes on a game's
// file, as BFS attributes Tracker shows as columns.
#pragma once

#include <String.h>
#include <SupportDefs.h>

#include <time.h>

// A game's player's signature, one a game: Deskbar shows each game's
// process apart, as the programs of one signature are one entry there.
// Games' Player.signature makes the same.
BString PlayerSignature(const char* path);
// The title written on a game's file, or empty.
BString GameTitle(const char* path);
// A game played from start for minutes more: its last play and its time.
void AddPlay(const char* path, time_t start, int32 minutes);
