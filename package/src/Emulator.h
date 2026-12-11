// A game's libretro core and the thread that runs it: its pictures go into
// a bitmap the window draws, its sound to a BSoundPlayer, and it reads its
// buttons from Input. The callbacks carry no context: one emulator at a time.
#pragma once

#include <Autolock.h>
#include <GraphicsDefs.h>
#include <Locker.h>
#include <Messenger.h>
#include <Rect.h>
#include <String.h>

#include <atomic>
#include <map>
#include <memory>
#include <string>
#include <vector>

#include "Hardware.h"
#include "Input.h"
#include "libretro.h"

class BBitmap;
struct System;
class BSoundPlayer;
struct media_raw_audio_format;

// Sent to the window when a new picture is in Frame().
enum { kMsgFrameReady = 'frme' };

class Emulator {
public:
	Emulator(BMessenger window, Input& input);
	~Emulator();

	// Loads the system's core, the first time, and the game.
	status_t LoadGame(const char* path, const System& system, BString& error);
	void UnloadGame();
	bool HasGame() const { return fHasGame; }
	const BString& GameName() const { return fGameName; }

	void SetPaused(bool paused) { fPaused = paused; }
	// The sound's volume, from 0 to 1.
	void SetVolume(float volume);
	float Volume() const { return fVolume; }
	bool Paused() const { return fPaused; }
	void Reset();
	status_t SaveState(BString& error);
	status_t LoadState(BString& error);

	// The window holds FrameLock() while it draws Frame().
	BLocker& FrameLock() { return fFrameLock; }
	BBitmap* Frame() const { return fFrame; }
	BRect FrameSource() const;
	float AspectRatio() const { return fAspectRatio; }
	void FrameShown() { fFramePending = false; }

	// The core's callbacks.
	uintptr_t Framebuffer() const
		{ return fHardware != nullptr ? fHardware->Framebuffer() : 0; }
	bool Environment(unsigned command, void* data);
	void VideoRefresh(const void* data, unsigned width, unsigned height,
		size_t pitch);
	size_t AudioSamples(const int16_t* data, size_t frames);
	int16_t InputState(unsigned port, unsigned device, unsigned index,
		unsigned id);

private:
	struct Core {
		void* handle = nullptr;
		void (*set_environment)(retro_environment_t);
		void (*set_video_refresh)(retro_video_refresh_t);
		void (*set_audio_sample)(retro_audio_sample_t);
		void (*set_audio_sample_batch)(retro_audio_sample_batch_t);
		void (*set_input_poll)(retro_input_poll_t);
		void (*set_input_state)(retro_input_state_t);
		void (*init)(void);
		void (*deinit)(void);
		void (*get_system_info)(retro_system_info*);
		void (*get_system_av_info)(retro_system_av_info*);
		void (*reset)(void);
		void (*run)(void);
		size_t (*serialize_size)(void);
		bool (*serialize)(void*, size_t);
		bool (*unserialize)(const void*, size_t);
		bool (*load_game)(const retro_game_info*);
		void (*unload_game)(void);
		void* (*get_memory_data)(unsigned);
		size_t (*get_memory_size)(unsigned);
	};

	// Holds the core, and its OpenGL when it draws with it, for a call to it.
	class Calling {
	public:
		explicit Calling(Emulator& emulator);
		~Calling();
	private:
		Emulator& fEmulator;
		BAutolock fLock;
	};

	bool SetHardware(retro_hw_render_callback& wanted);
	void StartHardware();
	void ShowFrame(const void* data, unsigned width, unsigned height,
		size_t pitch, color_space space, size_t pixelBytes);
	void ReadVariables(const retro_variable* variables);
	status_t LoadCore(const char* coreFile, BString& error);
	static int32 RunThread(void* emulator);
	void Run();
	void ApplyAVInfo(const retro_system_av_info& info);
	void StartAudio(double sampleRate);
	void StopAudio();
	static void PlayBuffer(void* emulator, void* buffer, size_t size,
		const media_raw_audio_format& format);
	BString SavePath(const char* extension) const;
	void ReadSaveRAM();
	void WriteSaveRAM();

	Core fCore;
	BLocker fCoreLock;
	const System* fSystem = nullptr;
	// The core's options, each as the core itself has it at first.
	std::map<std::string, std::string> fVariables;
	// For a core that draws with OpenGL; started on the emulation's thread.
	std::unique_ptr<Hardware> fHardware;
	retro_hw_render_callback fHardwareWanted = {};
	bool fHardwareStarted = false;
	bool fHardwareRefused = false;
	unsigned fMaxWidth = 0;
	unsigned fMaxHeight = 0;
	BMessenger fWindow;
	Input& fInput;
	thread_id fThread = -1;
	std::atomic<bool> fQuit{false};
	std::atomic<bool> fHasGame{false};
	std::atomic<bool> fPaused{false};

	BString fSaveDir;
	BString fSystemDir;
	BString fGamePath;
	BString fGameName;
	std::vector<uint8> fGameData;

	retro_pixel_format fPixelFormat = RETRO_PIXEL_FORMAT_0RGB1555;
	BLocker fFrameLock;
	BBitmap* fFrame = nullptr;
	unsigned fFrameWidth = 0;
	unsigned fFrameHeight = 0;
	float fAspectRatio = 4.0f / 3.0f;
	bigtime_t fFrameTime = 16667;
	std::atomic<bool> fFramePending{false};

	// Sound: the core writes into the ring, the sound player reads from it,
	// and the core runs only while the ring holds less than fAudioTarget.
	static const uint32 kRingFrames = 8192;
	int16_t fRing[kRingFrames * 2];
	std::atomic<int32> fUnderruns{0};   // for CARTRIDGE_DEBUG
	std::atomic<int32> fBufferFrames{0};
	std::atomic<uint32> fRingWrite{0};
	std::atomic<uint32> fRingRead{0};
	uint32 fAudioTarget = 2048;
	std::atomic<BSoundPlayer*> fPlayer{nullptr};
	double fSampleRate = 0;
	float fVolume = 0.8f;
};
