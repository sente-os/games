// What a core that draws with the graphics chip draws on: an OpenGL context
// of no window, and a framebuffer whose pictures are read back, as any other
// core's are handed over. A thread uses it between Enter() and Leave().
#pragma once

#include <String.h>
#include <SupportDefs.h>

#include <vector>

#include "libretro.h"

class Hardware {
public:
	// Whether a graphics chip does OpenGL's drawing, and not the processor.
	static bool IsChip();
	// nullptr where there is no OpenGL of the kind the core asks for.
	static Hardware* Make(const retro_hw_render_callback& wanted);
	~Hardware();

	bool Enter();
	void Leave();

	// Between the two. The framebuffer, made the first time; no larger picture
	// is ever drawn.
	bool MakeFramebuffer(unsigned width, unsigned height);
	uint32 Framebuffer() const { return fFramebuffer; }
	// The picture's lines from its top down, in B_RGB32.
	const uint32* Read(unsigned width, unsigned height);
	BString Renderer() const;

	static retro_proc_address_t Function(const char* name);

private:
	Hardware(const retro_hw_render_callback& wanted) : fWanted(wanted) {}
	bool MakeContext();

	retro_hw_render_callback fWanted;
	void* fContext = nullptr;
	uint32 fFramebuffer = 0;
	unsigned fWidth = 0;
	unsigned fHeight = 0;
	std::vector<uint32> fRead;
	std::vector<uint32> fPicture;
};
