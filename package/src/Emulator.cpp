#include "Emulator.h"

#include <Autolock.h>
#include <Bitmap.h>
#include <Directory.h>
#include <Entry.h>
#include <File.h>
#include <FindDirectory.h>
#include <MediaDefs.h>
#include <Path.h>
#include <SoundPlayer.h>

#include <dlfcn.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include <algorithm>

#include "Library.h"
#include "Log.h"
#include "Systems.h"

// libretro's callbacks carry no context: there is one emulator.
static Emulator* sEmulator = nullptr;

static bool
EnvironmentCallback(unsigned command, void* data)
{
	return sEmulator->Environment(command, data);
}

static void
VideoRefreshCallback(const void* data, unsigned width, unsigned height,
	size_t pitch)
{
	sEmulator->VideoRefresh(data, width, height, pitch);
}

static void
AudioSampleCallback(int16_t left, int16_t right)
{
	int16_t frame[2] = { left, right };
	sEmulator->AudioSamples(frame, 1);
}

static size_t
AudioSampleBatchCallback(const int16_t* data, size_t frames)
{
	return sEmulator->AudioSamples(data, frames);
}

static void
InputPollCallback()
{
	// Input's thread has looked at the keys and pads already.
}

static int16_t
InputStateCallback(unsigned port, unsigned device, unsigned index, unsigned id)
{
	return sEmulator->InputState(port, device, index, id);
}

static void
CoreSays(int priority, const char* format, ...)
{
	va_list args;
	va_start(args, format);
	LogCore(priority, format, args);
	va_end(args);
}

static void
LogCallback(enum retro_log_level level, const char* format, ...)
{
	if (level < RETRO_LOG_WARN && getenv("CARTRIDGE_DEBUG") == nullptr)
		return;
	int priority;
	switch (level) {
		case RETRO_LOG_DEBUG: priority = LOG_DEBUG; break;
		case RETRO_LOG_INFO: priority = LOG_INFO; break;
		case RETRO_LOG_WARN: priority = LOG_WARNING; break;
		default: priority = LOG_ERR; break;
	}
	va_list args;
	va_start(args, format);
	LogCore(priority, format, args);
	va_end(args);
}

static status_t
ReadFile(const char* path, std::vector<uint8>& data)
{
	BFile file(path, B_READ_ONLY);
	off_t size;
	status_t status = file.InitCheck();
	if (status == B_OK)
		status = file.GetSize(&size);
	if (status != B_OK)
		return status;
	data.resize(size);
	return file.Read(data.data(), size) == size ? B_OK : B_IO_ERROR;
}

static status_t
WriteFile(const char* path, const void* data, size_t size)
{
	BFile file(path, B_WRITE_ONLY | B_CREATE_FILE | B_ERASE_FILE);
	status_t status = file.InitCheck();
	if (status != B_OK)
		return status;
	return file.Write(data, size) == (ssize_t)size ? B_OK : B_IO_ERROR;
}


// Asked once: it makes an OpenGL context to learn it.
static bool
Chip()
{
	static bool chip = Hardware::IsChip();
	return chip;
}


Emulator::Emulator(BMessenger window, Input& input)
	:
	fCoreLock("core"),
	fWindow(window),
	fInput(input),
	fFrameLock("frame")
{
	sEmulator = this;
	fSaveDir = UserFolder("saves");
	fSystemDir = UserFolder("system");
	fThread = spawn_thread(RunThread, "emulation", B_DISPLAY_PRIORITY, this);
	resume_thread(fThread);
}


Emulator::~Emulator()
{
	fQuit = true;
	status_t result;
	if (wait_for_thread_etc(fThread, B_RELATIVE_TIMEOUT, 5000000, &result)
			== B_TIMED_OUT) {
		// The core hangs in a frame, with its lock: nothing of it can be
		// asked to end, and the process is this game's alone.
		WriteSaveRAM();
		_exit(1);
	}
	UnloadGame();
	if (fCore.handle != nullptr) {
		Calling core(*this);  // a core ends its game here too, OpenGL and all
		fCore.deinit();
		dlclose(fCore.handle);
	}
	delete fFrame;
	sEmulator = nullptr;
}


status_t
Emulator::LoadCore(const char* coreFile, BString& error)
{
	BString path = getenv("CARTRIDGE_CORE");
	const directory_which places[] = { B_USER_NONPACKAGED_ADDONS_DIRECTORY,
		B_USER_ADDONS_DIRECTORY, B_SYSTEM_NONPACKAGED_ADDONS_DIRECTORY,
		B_SYSTEM_ADDONS_DIRECTORY };
	for (size_t i = 0; path.IsEmpty() && i < B_COUNT_OF(places); i++) {
		BPath candidate;
		if (find_directory(places[i], &candidate) != B_OK)
			continue;
		candidate.Append("libretro");
		candidate.Append(coreFile);
		if (BEntry(candidate.Path()).Exists())
			path = candidate.Path();
	}
	if (path.IsEmpty()) {
		error.SetToFormat("The emulator, %s, is not installed.", coreFile);
		return B_ENTRY_NOT_FOUND;
	}

	fCore.handle = dlopen(path.String(), RTLD_NOW | RTLD_LOCAL);
	if (fCore.handle == nullptr) {
		error.SetToFormat("The emulator could not be loaded: %s", dlerror());
		return B_ERROR;
	}

	bool found = true;
#define SYMBOL(name) \
	found &= (*(void**)&fCore.name = dlsym(fCore.handle, "retro_" #name)) != nullptr
	SYMBOL(set_environment); SYMBOL(set_video_refresh);
	SYMBOL(set_audio_sample); SYMBOL(set_audio_sample_batch);
	SYMBOL(set_input_poll); SYMBOL(set_input_state);
	SYMBOL(init); SYMBOL(deinit); SYMBOL(get_system_info);
	SYMBOL(get_system_av_info); SYMBOL(reset); SYMBOL(run);
	SYMBOL(serialize_size); SYMBOL(serialize); SYMBOL(unserialize);
	SYMBOL(load_game); SYMBOL(unload_game);
	SYMBOL(get_memory_data); SYMBOL(get_memory_size);
#undef SYMBOL
	if (!found) {
		error.SetToFormat("%s is not a libretro core.", path.String());
		dlclose(fCore.handle);
		fCore.handle = nullptr;
		return B_ERROR;
	}

	fCore.set_environment(EnvironmentCallback);
	fCore.set_video_refresh(VideoRefreshCallback);
	fCore.set_audio_sample(AudioSampleCallback);
	fCore.set_audio_sample_batch(AudioSampleBatchCallback);
	fCore.set_input_poll(InputPollCallback);
	fCore.set_input_state(InputStateCallback);
	fCore.init();
	return B_OK;
}


status_t
Emulator::LoadGame(const char* path, const System& system, BString& error)
{
	UnloadGame();
	BAutolock lock(fCoreLock);
	fSystem = &system;
	if (fCore.handle == nullptr && LoadCore(system.core, error) != B_OK)
		return B_ERROR;

	retro_system_info core = {};
	fCore.get_system_info(&core);
	retro_game_info game = {};
	game.path = path;
	if (!core.need_fullpath) {
		if (ReadFile(path, fGameData) != B_OK) {
			error.SetToFormat("%s could not be read.", path);
			return B_IO_ERROR;
		}
		game.data = fGameData.data();
		game.size = fGameData.size();
	}
	fHardwareRefused = false;
	if (!fCore.load_game(&game)) {
		if (fHardwareRefused)
			error = "This game needs OpenGL ES 3, which this computer lacks.";
		else
			error.SetToFormat("%s is not a game the emulator knows.", path);
		fGameData.clear();
		return B_ERROR;
	}

	retro_system_av_info info = {};
	fCore.get_system_av_info(&info);
	ApplyAVInfo(info);
	fGamePath = path;
	fGameName = BPath(path).Leaf();
	int32 dot = fGameName.FindLast('.');
	if (dot > 0)
		fGameName.Truncate(dot);
	ReadSaveRAM();
	fHasGame = true;
	StartAudio(info.timing.sample_rate);
	return B_OK;
}


void
Emulator::UnloadGame()
{
	if (!fHasGame)
		return;
	StopAudio();
	Calling core(*this);
	fHasGame = false;
	WriteSaveRAM();
	if (fHardwareStarted && fHardwareWanted.context_destroy != nullptr)
		fHardwareWanted.context_destroy();
	fCore.unload_game();
	fGameData.clear();
	BAutolock frameLock(fFrameLock);
	fFrameWidth = fFrameHeight = 0;
}


void
Emulator::Reset()
{
	Calling core(*this);
	if (fHasGame)
		fCore.reset();
}


status_t
Emulator::SaveState(BString& error)
{
	Calling core(*this);
	if (!fHasGame)
		return B_NOT_ALLOWED;
	std::vector<uint8> state(fCore.serialize_size());
	status_t status = B_ERROR;
	if (fCore.serialize(state.data(), state.size()))
		status = WriteFile(SavePath("state"), state.data(), state.size());
	if (status != B_OK)
		error = "The game could not be saved.";
	return status;
}


status_t
Emulator::LoadState(BString& error)
{
	Calling core(*this);
	if (!fHasGame)
		return B_NOT_ALLOWED;
	std::vector<uint8> state;
	if (ReadFile(SavePath("state"), state) != B_OK) {
		error = "This game has no saved state yet.";
		return B_ENTRY_NOT_FOUND;
	}
	if (!fCore.unserialize(state.data(), state.size())) {
		error = "The saved state could not be loaded.";
		return B_ERROR;
	}
	return B_OK;
}


BRect
Emulator::FrameSource() const
{
	return BRect(0, 0, fFrameWidth - 1.0f, fFrameHeight - 1.0f);
}


bool
Emulator::Environment(unsigned command, void* data)
{
	switch (command) {
		case RETRO_ENVIRONMENT_GET_CAN_DUPE:
			*(bool*)data = true;
			return true;
		case RETRO_ENVIRONMENT_SET_PIXEL_FORMAT:
		{
			retro_pixel_format format = *(const retro_pixel_format*)data;
			if (format > RETRO_PIXEL_FORMAT_RGB565)
				return false;
			fPixelFormat = format;
			return true;
		}
		case RETRO_ENVIRONMENT_GET_SYSTEM_DIRECTORY:
			*(const char**)data = fSystemDir.String();
			return true;
		case RETRO_ENVIRONMENT_GET_SAVE_DIRECTORY:
			*(const char**)data = fSaveDir.String();
			return true;
		case RETRO_ENVIRONMENT_GET_LOG_INTERFACE:
			((retro_log_callback*)data)->log = LogCallback;
			return true;
		case RETRO_ENVIRONMENT_GET_INPUT_BITMASKS:
			return true;
		case RETRO_ENVIRONMENT_GET_VARIABLE:
		{
			retro_variable* variable = (retro_variable*)data;
			variable->value = nullptr;  // the core's own
			for (int i = 0; i < fSystem->optionCount; i++) {
				if (strcmp(fSystem->options[i].name, variable->key) == 0)
					variable->value = fSystem->options[i].value;
			}
			for (int i = 0; i < fSystem->chiplessOptionCount; i++) {
				const SystemOption& option = fSystem->chiplessOptions[i];
				if (strcmp(option.name, variable->key) == 0 && !Chip())
					variable->value = option.value;
			}
			auto found = fVariables.find(variable->key);
			if (variable->value == nullptr && found != fVariables.end())
				variable->value = found->second.c_str();
			return variable->value != nullptr;
		}
		case RETRO_ENVIRONMENT_SET_VARIABLES:
			ReadVariables((const retro_variable*)data);
			return true;
		case RETRO_ENVIRONMENT_SET_HW_RENDER:
			return SetHardware(*(retro_hw_render_callback*)data);
		case RETRO_ENVIRONMENT_GET_VARIABLE_UPDATE:
			*(bool*)data = false;
			return true;
		case RETRO_ENVIRONMENT_GET_LANGUAGE:
			*(unsigned*)data = RETRO_LANGUAGE_ENGLISH;
			return true;
		case RETRO_ENVIRONMENT_GET_AUDIO_VIDEO_ENABLE:
			*(int*)data = 3;  // both
			return true;
		case RETRO_ENVIRONMENT_SET_GEOMETRY:
		{
			const retro_game_geometry* geometry
				= (const retro_game_geometry*)data;
			fAspectRatio = geometry->aspect_ratio > 0 ? geometry->aspect_ratio
				: (float)geometry->base_width / geometry->base_height;
			return true;
		}
		case RETRO_ENVIRONMENT_SET_SYSTEM_AV_INFO:
			ApplyAVInfo(*(const retro_system_av_info*)data);
			return true;
		case RETRO_ENVIRONMENT_SET_MESSAGE:
			CoreSays(LOG_INFO, "%s", ((const retro_message*)data)->msg);
			return true;
		// Accepted and not needed: the core's own defaults do.
		case RETRO_ENVIRONMENT_SET_INPUT_DESCRIPTORS:
		case RETRO_ENVIRONMENT_SET_CONTROLLER_INFO:
		case RETRO_ENVIRONMENT_SET_MEMORY_MAPS:
		case RETRO_ENVIRONMENT_SET_PERFORMANCE_LEVEL:
		case RETRO_ENVIRONMENT_SET_SERIALIZATION_QUIRKS:
		case RETRO_ENVIRONMENT_SET_SUPPORT_NO_GAME:
		case RETRO_ENVIRONMENT_SET_MINIMUM_AUDIO_LATENCY:
		case RETRO_ENVIRONMENT_SET_CORE_OPTIONS_DISPLAY:
			return true;
		default:
			return false;
	}
}


void
Emulator::VideoRefresh(const void* data, unsigned width, unsigned height,
	size_t pitch)
{
	if (data == nullptr)
		return;  // the same picture as the last one
	if (data == RETRO_HW_FRAME_BUFFER_VALID) {
		const uint32* picture = fHardware != nullptr
			? fHardware->Read(width, height) : nullptr;
		if (picture != nullptr) {
			ShowFrame(picture, width, height, width * sizeof(uint32), B_RGB32,
				sizeof(uint32));
		}
	} else if (fPixelFormat == RETRO_PIXEL_FORMAT_XRGB8888)
		ShowFrame(data, width, height, pitch, B_RGB32, 4);
	else if (fPixelFormat == RETRO_PIXEL_FORMAT_RGB565)
		ShowFrame(data, width, height, pitch, B_RGB16, 2);
	else
		ShowFrame(data, width, height, pitch, B_RGB15, 2);
}


void
Emulator::ShowFrame(const void* data, unsigned width, unsigned height,
	size_t pitch, color_space space, size_t pixelBytes)
{
	{
		BAutolock lock(fFrameLock);
		if (fFrame == nullptr || fFrame->ColorSpace() != space
			|| fFrame->Bounds().Width() + 1 < width
			|| fFrame->Bounds().Height() + 1 < height) {
			delete fFrame;
			fFrame = new BBitmap(BRect(0, 0, width - 1, height - 1), space);
		}
		uint8* target = (uint8*)fFrame->Bits();
		int32 targetPitch = fFrame->BytesPerRow();
		for (unsigned y = 0; y < height; y++) {
			memcpy(target + y * targetPitch, (const uint8*)data + y * pitch,
				width * pixelBytes);
		}
		fFrameWidth = width;
		fFrameHeight = height;
	}

	if (!fFramePending.exchange(true))
		fWindow.SendMessage(kMsgFrameReady);
}


size_t
Emulator::AudioSamples(const int16_t* data, size_t frames)
{
	uint32 write = fRingWrite;
	uint32 space = kRingFrames - (write - fRingRead);
	size_t count = frames < space ? frames : space;  // the rest is dropped
	for (size_t i = 0; i < count; i++) {
		uint32 slot = (write + i) % kRingFrames;
		fRing[slot * 2] = data[i * 2];
		fRing[slot * 2 + 1] = data[i * 2 + 1];
	}
	fRingWrite = write + count;
	return frames;
}


int16_t
Emulator::InputState(unsigned port, unsigned device, unsigned index,
	unsigned id)
{
	if (device == RETRO_DEVICE_ANALOG && index == RETRO_DEVICE_INDEX_ANALOG_LEFT)
		return fInput.Stick(port, id == RETRO_DEVICE_ID_ANALOG_Y);
	if (device != RETRO_DEVICE_JOYPAD)
		return 0;
	uint16 buttons = fInput.Buttons(port);
	if (id == RETRO_DEVICE_ID_JOYPAD_MASK)
		return (int16_t)buttons;
	return (buttons >> id) & 1;
}


int32
Emulator::RunThread(void* emulator)
{
	((Emulator*)emulator)->Run();
	return 0;
}


// Runs a frame whenever the sound needs more, which keeps the game at its
// own speed; without sound, by the clock.
void
Emulator::Run()
{
	bool debug = getenv("CARTRIDGE_DEBUG") != nullptr;
	int32 frames = 0;
	bigtime_t slowest = 0;
	bigtime_t counted = system_time();
	bigtime_t next = system_time();
	while (!fQuit) {
		if (debug && system_time() - counted >= 5000000) {
			Log(LOG_DEBUG, "%.1f frames a second%s; sound ran dry %d times;"
				" mixer buffers of %d frames; slowest frame %d ms\n",
				frames * 1e6 / (system_time() - counted),
				fPlayer != nullptr ? ", paced by the sound" : "",
				(int)fUnderruns.exchange(0), (int)fBufferFrames,
				(int)(slowest / 1000));
			frames = 0;
			slowest = 0;
			counted = system_time();
		}
		if (fPaused || !fHasGame) {
			snooze(10000);
			next = system_time();
			continue;
		}
		if (fPlayer != nullptr) {
			if (fRingWrite - fRingRead > fAudioTarget) {
				snooze(1000);
				continue;
			}
		} else {
			snooze_until(next, B_SYSTEM_TIMEBASE);
			next += fFrameTime;
			if (next < system_time() - 4 * fFrameTime)
				next = system_time();  // far behind: no rush to catch up
		}
		Calling core(*this);
		if (fHasGame && !fPaused) {
			StartHardware();
			bigtime_t start = system_time();
			fCore.run();
			slowest = std::max(slowest, system_time() - start);
			frames++;
		}
	}
}


Emulator::Calling::Calling(Emulator& emulator)
	:
	fEmulator(emulator),
	fLock(emulator.fCoreLock)
{
	if (emulator.fHardware != nullptr && !emulator.fHardware->Enter())
		Log(LOG_WARNING, "OpenGL is not to be had");
}


Emulator::Calling::~Calling()
{
	if (fEmulator.fHardware != nullptr)
		fEmulator.fHardware->Leave();
}


static uintptr_t
CurrentFramebuffer()
{
	return sEmulator->Framebuffer();
}


bool
Emulator::SetHardware(retro_hw_render_callback& wanted)
{
	fHardware.reset(Hardware::Make(wanted));
	if (fHardware == nullptr) {
		fHardwareRefused = true;
		return false;
	}
	wanted.get_current_framebuffer = CurrentFramebuffer;
	wanted.get_proc_address = Hardware::Function;
	fHardwareWanted = wanted;
	fHardwareStarted = false;
	return true;
}


// The core's first call with OpenGL, on the thread its game runs on.
void
Emulator::StartHardware()
{
	if (fHardware == nullptr || fHardwareStarted)
		return;
	fHardwareStarted = true;
	if (getenv("CARTRIDGE_DEBUG") != nullptr)
		Log(LOG_DEBUG, "drawn by %s", fHardware->Renderer().String());
	if (!fHardware->MakeFramebuffer(fMaxWidth, fMaxHeight))
		Log(LOG_WARNING, "OpenGL has no %u by %u framebuffer", fMaxWidth, fMaxHeight);
	fHardwareWanted.context_reset();
}


// Each "name", "what it is; the one it has at first|another|...".
void
Emulator::ReadVariables(const retro_variable* variables)
{
	for (; variables->key != nullptr; variables++) {
		const char* values = variables->value != nullptr
			? strstr(variables->value, "; ") : nullptr;
		if (values != nullptr)
			fVariables[variables->key] = std::string(values + 2, strcspn(values + 2, "|"));
	}
}


void
Emulator::ApplyAVInfo(const retro_system_av_info& info)
{
	const retro_game_geometry& geometry = info.geometry;
	fMaxWidth = std::max(geometry.max_width, geometry.base_width);
	fMaxHeight = std::max(geometry.max_height, geometry.base_height);
	fAspectRatio = geometry.aspect_ratio > 0 ? geometry.aspect_ratio
		: (float)geometry.base_width / geometry.base_height;
	if (info.timing.fps > 0)
		fFrameTime = (bigtime_t)(1000000 / info.timing.fps);
	if (info.timing.sample_rate > 0 && info.timing.fps > 0) {
		// About three frames of sound ahead: enough never to run dry.
		fAudioTarget = (uint32)(3 * info.timing.sample_rate / info.timing.fps);
	}
}


void
Emulator::StartAudio(double sampleRate)
{
	fRingRead = fRingWrite.load();
	media_raw_audio_format format = media_raw_audio_format::wildcard;
	format.frame_rate = sampleRate;
	format.channel_count = 2;
	format.format = media_raw_audio_format::B_AUDIO_SHORT;
	format.byte_order = B_MEDIA_HOST_ENDIAN;
	format.buffer_size = 512 * 2 * sizeof(int16_t);
	BSoundPlayer* player = new BSoundPlayer(&format, "Games", PlayBuffer,
		nullptr, this);
	if (player->InitCheck() != B_OK || player->Start() != B_OK) {
		Log(LOG_WARNING, "no sound: the game runs by the clock");
		delete player;
		return;
	}
	player->SetVolume(fVolume);
	player->SetHasData(true);
	fSampleRate = sampleRate;
	fPlayer = player;
}


void
Emulator::SetVolume(float volume)
{
	fVolume = volume;
	BSoundPlayer* player = fPlayer;
	if (player != nullptr)
		player->SetVolume(volume);
}


void
Emulator::StopAudio()
{
	BSoundPlayer* player = fPlayer.exchange(nullptr);
	if (player != nullptr) {
		player->Stop();
		delete player;
	}
}


void
Emulator::PlayBuffer(void* cookie, void* buffer, size_t size,
	const media_raw_audio_format& format)
{
	Emulator* emulator = (Emulator*)cookie;
	bool floats = format.format == media_raw_audio_format::B_AUDIO_FLOAT;
	size_t frames = size / (floats ? 2 * sizeof(float) : 2 * sizeof(int16_t));
	uint32 read = emulator->fRingRead;
	uint32 available = emulator->fRingWrite - read;
	if (emulator->fPaused)
		available = 0;
	for (size_t i = 0; i < frames * 2; i++) {
		int16_t sample = 0;
		if (i / 2 < available)
			sample = emulator->fRing[((read + i / 2) % kRingFrames) * 2 + i % 2];
		if (floats)
			((float*)buffer)[i] = sample / 32768.0f;
		else
			((int16_t*)buffer)[i] = sample;
	}
	emulator->fRingRead = read + (frames < available ? frames : available);
	if (!emulator->fPaused && available < frames)
		emulator->fUnderruns++;
	emulator->fBufferFrames = frames;
}


BString
Emulator::SavePath(const char* extension) const
{
	BString path;
	path.SetToFormat("%s/%s.%s", fSaveDir.String(), fGameName.String(),
		extension);
	return path;
}


// A cartridge's battery-backed memory, kept as <game>.srm.
void
Emulator::ReadSaveRAM()
{
	size_t size = fCore.get_memory_size(RETRO_MEMORY_SAVE_RAM);
	void* memory = fCore.get_memory_data(RETRO_MEMORY_SAVE_RAM);
	std::vector<uint8> saved;
	if (size == 0 || memory == nullptr || ReadFile(SavePath("srm"), saved) != B_OK)
		return;
	memcpy(memory, saved.data(), saved.size() < size ? saved.size() : size);
}


void
Emulator::WriteSaveRAM()
{
	size_t size = fCore.get_memory_size(RETRO_MEMORY_SAVE_RAM);
	void* memory = fCore.get_memory_data(RETRO_MEMORY_SAVE_RAM);
	if (size > 0 && memory != nullptr)
		WriteFile(SavePath("srm"), memory, size);
}
