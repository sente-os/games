#include "Hardware.h"

#include <dlfcn.h>
#include <stdio.h>
#include <string.h>

#include <memory>

// What is used of EGL and OpenGL, declared here: air/OS ships no headers for
// them, and Haiku has no EGL, so the library is looked for as a game asks.
typedef void* Pointer;
enum {
	EGL_NONE = 0x3038, EGL_OPENGL_ES_API = 0x30a0, EGL_OPENGL_API = 0x30a2,
	EGL_CONTEXT_MAJOR_VERSION = 0x3098, EGL_CONTEXT_MINOR_VERSION = 0x30fb,
	EGL_CONTEXT_OPENGL_PROFILE_MASK = 0x30fd,
	EGL_CONTEXT_OPENGL_CORE_PROFILE_BIT = 1,

	GL_FRAMEBUFFER = 0x8d40, GL_READ_FRAMEBUFFER = 0x8ca8,
	GL_READ_FRAMEBUFFER_BINDING = 0x8caa, GL_RENDERBUFFER = 0x8d41,
	GL_FRAMEBUFFER_COMPLETE = 0x8cd5, GL_COLOR_ATTACHMENT0 = 0x8ce0,
	GL_DEPTH_STENCIL_ATTACHMENT = 0x821a, GL_DEPTH24_STENCIL8 = 0x88f0,
	GL_RGBA8 = 0x8058, GL_RGBA = 0x1908, GL_UNSIGNED_BYTE = 0x1401,
	GL_PIXEL_PACK_BUFFER = 0x88eb, GL_PIXEL_PACK_BUFFER_BINDING = 0x88ed,
	GL_PACK_ALIGNMENT = 0x0d05, GL_PACK_ROW_LENGTH = 0x0d02,
	GL_RENDERER = 0x1f01, GL_COLOR_BUFFER_BIT = 0x4000,
};

static struct {
	Pointer (*GetDisplay)(Pointer);
	uint32 (*Initialize)(Pointer, int32*, int32*);
	uint32 (*BindAPI)(uint32);
	Pointer (*CreateContext)(Pointer, Pointer, Pointer, const int32*);
	uint32 (*DestroyContext)(Pointer, Pointer);
	uint32 (*MakeCurrent)(Pointer, Pointer, Pointer, Pointer);
	Pointer (*GetProcAddress)(const char*);
} egl;

static struct {
	void (*GenFramebuffers)(int32, uint32*);
	void (*BindFramebuffer)(uint32, uint32);
	uint32 (*CheckFramebufferStatus)(uint32);
	void (*FramebufferRenderbuffer)(uint32, uint32, uint32, uint32);
	void (*GenRenderbuffers)(int32, uint32*);
	void (*BindRenderbuffer)(uint32, uint32);
	void (*RenderbufferStorage)(uint32, uint32, int32, int32);
	void (*BindBuffer)(uint32, uint32);
	void (*PixelStorei)(uint32, int32);
	void (*ReadPixels)(int32, int32, int32, int32, uint32, uint32, void*);
	void (*GetIntegerv)(uint32, int32*);
	const char* (*GetString)(uint32);
	void (*Clear)(uint32);
} gl;

static Pointer sDisplay;


static bool
LoadEGL()
{
	static bool tried = false;
	if (tried)
		return sDisplay != nullptr;
	tried = true;
	void* library = dlopen("libEGL.so.1", RTLD_NOW | RTLD_LOCAL);
	if (library == nullptr)
		return false;
	bool found = true;
#define SYMBOL(name) \
	found &= (*(void**)&egl.name = dlsym(library, "egl" #name)) != nullptr
	SYMBOL(GetDisplay); SYMBOL(Initialize); SYMBOL(BindAPI);
	SYMBOL(CreateContext); SYMBOL(DestroyContext); SYMBOL(MakeCurrent);
	SYMBOL(GetProcAddress);
#undef SYMBOL
	Pointer display = found ? egl.GetDisplay(nullptr) : nullptr;
	if (display == nullptr || !egl.Initialize(display, nullptr, nullptr))
		return false;
#define SYMBOL(name) \
	found &= (*(void**)&gl.name = egl.GetProcAddress("gl" #name)) != nullptr
	SYMBOL(GenFramebuffers); SYMBOL(BindFramebuffer);
	SYMBOL(CheckFramebufferStatus); SYMBOL(FramebufferRenderbuffer);
	SYMBOL(GenRenderbuffers); SYMBOL(BindRenderbuffer);
	SYMBOL(RenderbufferStorage); SYMBOL(BindBuffer); SYMBOL(PixelStorei);
	SYMBOL(ReadPixels); SYMBOL(GetIntegerv); SYMBOL(GetString); SYMBOL(Clear);
#undef SYMBOL
	if (found)
		sDisplay = display;
	return found;
}


bool
Hardware::IsChip()
{
	retro_hw_render_callback plain = {};
	plain.context_type = RETRO_HW_CONTEXT_OPENGLES2;
	std::unique_ptr<Hardware> hardware(Make(plain));
	if (hardware == nullptr || !hardware->Enter())
		return false;
	BString renderer = hardware->Renderer();
	hardware->Leave();
	// Mesa's renderers that draw with the processor.
	for (const char* name : { "softpipe", "llvmpipe", "swrast", "Software" }) {
		if (renderer.FindFirst(name) >= 0)
			return false;
	}
	return true;
}


Hardware*
Hardware::Make(const retro_hw_render_callback& wanted)
{
	if (!LoadEGL())
		return nullptr;
	Hardware* hardware = new Hardware(wanted);
	if (hardware->MakeContext())
		return hardware;
	delete hardware;
	return nullptr;
}


Hardware::~Hardware()
{
	if (fContext != nullptr)
		egl.DestroyContext(sDisplay, fContext);  // its framebuffer with it
}


static uint32
API(retro_hw_context_type type)
{
	return type == RETRO_HW_CONTEXT_OPENGL || type == RETRO_HW_CONTEXT_OPENGL_CORE
		? EGL_OPENGL_API : EGL_OPENGL_ES_API;
}


bool
Hardware::MakeContext()
{
	int32 major = fWanted.version_major, minor = fWanted.version_minor;
	switch (fWanted.context_type) {
		case RETRO_HW_CONTEXT_OPENGLES2:
			major = 2; minor = 0;
			break;
		case RETRO_HW_CONTEXT_OPENGLES3:
			major = 3; minor = 0;
			break;
		case RETRO_HW_CONTEXT_OPENGL:
			if (major < 2) { major = 2; minor = 1; }
			break;
		case RETRO_HW_CONTEXT_OPENGL_CORE:
		case RETRO_HW_CONTEXT_OPENGLES_VERSION:
			break;
		default:
			return false;  // Vulkan, Direct3D
	}
	int32 attributes[] = { EGL_CONTEXT_MAJOR_VERSION, major,
		EGL_CONTEXT_MINOR_VERSION, minor, EGL_NONE, EGL_NONE, EGL_NONE };
	if (fWanted.context_type == RETRO_HW_CONTEXT_OPENGL_CORE) {
		attributes[4] = EGL_CONTEXT_OPENGL_PROFILE_MASK;
		attributes[5] = EGL_CONTEXT_OPENGL_CORE_PROFILE_BIT;
	}
	egl.BindAPI(API(fWanted.context_type));
	fContext = egl.CreateContext(sDisplay, nullptr, nullptr, attributes);
	return fContext != nullptr;
}


bool
Hardware::Enter()
{
	// The API is each thread's own, and what Leave() lets go of is its.
	egl.BindAPI(API(fWanted.context_type));
	return egl.MakeCurrent(sDisplay, nullptr, nullptr, fContext);
}


void
Hardware::Leave()
{
	egl.MakeCurrent(sDisplay, nullptr, nullptr, nullptr);
}


bool
Hardware::MakeFramebuffer(unsigned width, unsigned height)
{
	fWidth = width;
	fHeight = height;
	uint32 buffers[2];
	gl.GenRenderbuffers(2, buffers);
	gl.BindRenderbuffer(GL_RENDERBUFFER, buffers[0]);
	gl.RenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, width, height);
	gl.BindRenderbuffer(GL_RENDERBUFFER, buffers[1]);
	gl.RenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH24_STENCIL8, width, height);
	gl.BindRenderbuffer(GL_RENDERBUFFER, 0);
	gl.GenFramebuffers(1, &fFramebuffer);
	gl.BindFramebuffer(GL_FRAMEBUFFER, fFramebuffer);
	gl.FramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0,
		GL_RENDERBUFFER, buffers[0]);
	gl.FramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT,
		GL_RENDERBUFFER, buffers[1]);
	bool complete
		= gl.CheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE;
	gl.Clear(GL_COLOR_BUFFER_BIT);
	return complete;
}


const uint32*
Hardware::Read(unsigned width, unsigned height)
{
	if (width == 0 || height == 0 || width > fWidth || height > fHeight)
		return nullptr;
	fRead.resize(width * height);
	fPicture.resize(width * height);

	// The core's own bindings are as they were, afterwards.
	int32 bound = 0, packed = 0;
	gl.GetIntegerv(GL_READ_FRAMEBUFFER_BINDING, &bound);
	gl.GetIntegerv(GL_PIXEL_PACK_BUFFER_BINDING, &packed);
	gl.BindFramebuffer(GL_READ_FRAMEBUFFER, fFramebuffer);
	gl.BindBuffer(GL_PIXEL_PACK_BUFFER, 0);
	gl.PixelStorei(GL_PACK_ALIGNMENT, 4);
	gl.PixelStorei(GL_PACK_ROW_LENGTH, 0);
	gl.ReadPixels(0, 0, width, height, GL_RGBA, GL_UNSIGNED_BYTE, fRead.data());
	gl.BindBuffer(GL_PIXEL_PACK_BUFFER, packed);
	gl.BindFramebuffer(GL_READ_FRAMEBUFFER, bound);

	// Red and blue change places, and the lines the order OpenGL has them in.
	for (unsigned y = 0; y < height; y++) {
		const uint32* from = fRead.data()
			+ (fWanted.bottom_left_origin ? height - 1 - y : y) * width;
		uint32* to = fPicture.data() + y * width;
		for (unsigned x = 0; x < width; x++) {
			uint32 pixel = from[x];
			to[x] = (pixel & 0xff00ff00) | (pixel & 0xff) << 16
				| (pixel >> 16 & 0xff);
		}
	}
	return fPicture.data();
}


BString
Hardware::Renderer() const
{
	return gl.GetString(GL_RENDERER);
}


retro_proc_address_t
Hardware::Function(const char* name)
{
	return (retro_proc_address_t)egl.GetProcAddress(name);
}
