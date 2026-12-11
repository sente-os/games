// What the player's windows send each other, and what Games sends it.
#pragma once

// The player, a process a game, or its Controls window alone (Player.cpp);
// each game's copy has this signature with a number of its own after it.
static const char* const kPlayerSignature = "application/x-vnd.sente-games-player";

enum {
	// The game.
	kMsgPause = 'paus',
	kMsgReset = 'rset',
	kMsgSaveState = 'svst',
	kMsgLoadState = 'ldst',
	kMsgFullScreen = 'full',
	kMsgLeaveFullScreen = 'lfsc',
	kMsgSmooth = 'smth',

	// To the app: "system", the id of the system to show first.
	kMsgControls = 'ctls',
};
