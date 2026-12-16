// As guitype's log_stubs.cpp, which the player cannot share, being a program
// of its own.

#include "Log.h"

#include <OS.h>
#include <image.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>


static const char*
LevelOf(int priority)
{
	switch (priority) {
		case LOG_EMERG:
		case LOG_ALERT:
		case LOG_CRIT:
		case LOG_ERR:
			return "error";
		case LOG_WARNING:
			return "warning";
		case LOG_NOTICE:
			return "app";
		case LOG_INFO:
			return "info";
		default:
			return "debug";
	}
}


static void
Write(int priority, const char* source, const char* format, va_list arguments)
{
	char message[2048];
	vsnprintf(message, sizeof message, format, arguments);
	size_t length = strlen(message);
	while (length > 0 && (message[length - 1] == '\n' || message[length - 1] == '\r'))
		message[--length] = '\0';
	if (length == 0)
		return;
	// One line each, as a log line stands alone.
	for (char* c = message; *c != '\0'; c++) {
		if (*c == '\n' || *c == '\r')
			*c = ' ';
	}
	syslog(priority, "%s %s: %s", LevelOf(priority), source, message);
}


void
Log(int priority, const char* format, ...)
{
	va_list arguments;
	va_start(arguments, format);
	Write(priority, "games.player", format, arguments);
	va_end(arguments);
}


void
LogCore(int priority, const char* format, va_list arguments)
{
	Write(priority, "games.core", format, arguments);
}


static void
Append(char* line, size_t size, const char* format, ...)
{
	size_t used = strlen(line);
	if (used + 1 >= size)
		return;
	va_list arguments;
	va_start(arguments, format);
	vsnprintf(line + used, size - used, format, arguments);
	va_end(arguments);
}


// An address as the image it lies in and the offset there, which addr2line
// reads beside the image's symbols.
static void
AppendPlace(char* line, size_t size, uintptr_t address)
{
	image_info image;
	int32 cookie = 0;
	while (get_next_image_info(B_CURRENT_TEAM, &cookie, &image) == B_OK) {
		uintptr_t text = (uintptr_t)image.text;
		if (address >= text && address < text + image.text_size) {
			const char* name = strrchr(image.name, '/');
			Append(line, size, " %s+%#lx", name ? name + 1 : image.name,
				(unsigned long)(address - text));
			return;
		}
	}
	Append(line, size, " %#lx", (unsigned long)address);
}


// What a crash leaves for whoever reads the log, since the system's debugger
// may be missing: the frames are followed by their frame pointers, within the
// thread's own stack, and the handler set back so that the crash goes on.
static void
Report(int number, siginfo_t* info, void* context)
{
	ucontext_t* state = (ucontext_t*)context;
#if defined(__aarch64__)
	uintptr_t pc = state->uc_mcontext.elr;
	uintptr_t frame = state->uc_mcontext.x[29];
#elif defined(__x86_64__)
	uintptr_t pc = state->uc_mcontext.rip;
	uintptr_t frame = state->uc_mcontext.rbp;
#else
	uintptr_t pc = 0;
	uintptr_t frame = 0;
#endif
	thread_info thread;
	get_thread_info(find_thread(NULL), &thread);
	char line[4096] = "";
	Append(line, sizeof line, "error games.player: %s at %p in thread %d '%s':",
		strsignal(number), info->si_addr, (int)thread.thread, thread.name);
	AppendPlace(line, sizeof line, pc);
#if defined(__aarch64__)
	AppendPlace(line, sizeof line, state->uc_mcontext.lr);
#endif
	uintptr_t bottom = (uintptr_t)thread.stack_base;
	uintptr_t top = (uintptr_t)thread.stack_end;
	for (int depth = 0; depth < 48; depth++) {
		if (frame < bottom || frame + 2 * sizeof(uintptr_t) > top
			|| frame % sizeof(uintptr_t) != 0)
			break;
		uintptr_t* saved = (uintptr_t*)frame;
		if (saved[1] == 0)
			break;
		AppendPlace(line, sizeof line, saved[1]);
		if (saved[0] <= frame)
			break;
		frame = saved[0];
	}
	syslog(LOG_ERR, "%s", line);
}


// The program's file name, the game's, which syslog keeps rather than copies.
static char sName[B_FILE_NAME_LENGTH];


void
StartLog()
{
	image_info image;
	int32 cookie = 0;
	while (get_next_image_info(B_CURRENT_TEAM, &cookie, &image) == B_OK) {
		if (image.type == B_APP_IMAGE) {
			const char* name = strrchr(image.name, '/');
			strlcpy(sName, name ? name + 1 : image.name, sizeof sName);
			break;
		}
	}
	openlog(sName[0] != '\0' ? sName : "Player", LOG_PID, LOG_USER);
	struct sigaction action;
	memset(&action, 0, sizeof action);
	action.sa_sigaction = Report;
	action.sa_flags = SA_SIGINFO | SA_RESETHAND;
	sigemptyset(&action.sa_mask);
	int signals[] = { SIGSEGV, SIGBUS, SIGILL, SIGFPE };
	for (int number : signals)
		sigaction(number, &action, NULL);
}
