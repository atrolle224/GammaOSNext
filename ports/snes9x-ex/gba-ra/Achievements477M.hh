#pragma once

// RetroAchievements for GBA.emu 477M (rcheevos' rc_client); softcore only
#include <jni.h>
#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace RA477M
{

// main thread, once; notify is called from any thread when messages are waiting
void init(JNIEnv *, jobject baseActivity, std::string dataDir, void (*notify)());
std::vector<std::string> takeMessages();

void login(const std::string &user, const std::string &password);
void logout();
// the signed-in user name, or empty
std::string userName();

// read: copies RetroAchievements' GBA address space (rc_consoleinfo's map) into buf
using ReadMemory = uint32_t (*)(uint32_t address, uint8_t *buf, uint32_t size);
void loadGame(const uint8_t *rom, size_t size, ReadMemory);
void unloadGame();
void reset();
void doFrame();

}
