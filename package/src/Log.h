// The player's log, in the system's log, /var/log/syslog, as Games' own is
// by guitype: each line "<level> <source>: <message>", under the name of the
// process, which is the game's. The player writes on games.player, and what
// the libretro core says on games.core.
#pragma once

#include <stdarg.h>
#include <syslog.h>

// Opens the log under the process's name and logs a crash with its stack,
// as the first thing the player does.
void StartLog();

// A line at a syslog priority: LOG_ERR for a bug of ours, LOG_WARNING for
// something handled but degraded, LOG_INFO for what happened, LOG_DEBUG for
// how.
void Log(int priority, const char* format, ...)
	__attribute__((format(printf, 2, 3)));

// A line of the core's, which may end in a new line.
void LogCore(int priority, const char* format, va_list arguments);
