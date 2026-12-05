#include "Achievements477M.hh"
#include <rc_client.h>
#include <rc_consoles.h>
#include <fstream>
#include <mutex>
#include <thread>
#include <cstdio>

namespace RA477M
{

static rc_client_t *client;
static JavaVM *vm;
static jobject activity;
static std::string tokenPath;
static void (*notifyMessages)();
static ReadMemory readMemory;
static std::mutex messageLock;
static std::vector<std::string> messages;

static void post(std::string msg)
{
	{
		std::lock_guard lock{messageLock};
		messages.push_back(std::move(msg));
	}
	if(notifyMessages)
		notifyMessages();
}

std::vector<std::string> takeMessages()
{
	std::lock_guard lock{messageLock};
	return std::move(messages);
}

static uint32_t RC_CCONV read(uint32_t address, uint8_t *buf, uint32_t size, rc_client_t *)
{
	return readMemory ? readMemory(address, buf, size) : 0;
}

// BaseActivity.raHttp returns the status code, a newline, then the body
static void serverCall(const rc_api_request_t *request, rc_client_server_callback_t callback,
	void *callbackData, rc_client_t *)
{
	std::string url{request->url};
	std::string postData{request->post_data ? request->post_data : ""};
	bool isPost = request->post_data;
	std::string contentType{request->content_type ? request->content_type : ""};
	std::thread([=]()
	{
		JNIEnv *env{};
		std::string reply;
		if(vm->AttachCurrentThread(&env, nullptr) == JNI_OK)
		{
			jclass cls = env->GetObjectClass(activity);
			jmethodID http = env->GetStaticMethodID(cls, "raHttp",
				"(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)[B");
			if(http)
			{
				char agent[128];
				int n = std::snprintf(agent, sizeof(agent), "GBA.emu477M/1.0 ");
				rc_client_get_user_agent_clause(client, agent + n, sizeof(agent) - n);
				jstring jUrl = env->NewStringUTF(url.c_str());
				jstring jPost = isPost ? env->NewStringUTF(postData.c_str()) : nullptr;
				jstring jType = env->NewStringUTF(contentType.c_str());
				jstring jAgent = env->NewStringUTF(agent);
				auto bytes = (jbyteArray)env->CallStaticObjectMethod(cls, http, jUrl, jPost, jType, jAgent);
				if(env->ExceptionCheck())
					env->ExceptionClear();
				else if(bytes)
				{
					reply.resize(env->GetArrayLength(bytes));
					env->GetByteArrayRegion(bytes, 0, reply.size(), (jbyte*)reply.data());
				}
			}
			else if(env->ExceptionCheck())
			{
				env->ExceptionClear();
			}
			vm->DetachCurrentThread();
		}
		auto eol = reply.find('\n');
		int status = eol == std::string::npos ? 0 : std::atoi(reply.c_str());
		std::string body = eol == std::string::npos ? std::string{} : reply.substr(eol + 1);
		rc_api_server_response_t response{};
		response.body = body.c_str();
		response.body_length = body.size();
		response.http_status_code = status ? status : RC_API_SERVER_RESPONSE_RETRYABLE_CLIENT_ERROR;
		callback(&response, callbackData);
	}).detach();
}

static void onEvent(const rc_client_event_t *event, rc_client_t *)
{
	switch(event->type)
	{
		case RC_CLIENT_EVENT_ACHIEVEMENT_TRIGGERED:
			post("Achievement unlocked: " + std::string{event->achievement->title} +
				" (" + std::to_string(event->achievement->points) + ")");
			break;
		case RC_CLIENT_EVENT_GAME_COMPLETED:
			post("Every achievement in this game earned!");
			break;
		case RC_CLIENT_EVENT_LEADERBOARD_SUBMITTED:
			post("Leaderboard: " + std::string{event->leaderboard->title} + " " +
				event->leaderboard->tracker_value);
			break;
		case RC_CLIENT_EVENT_SERVER_ERROR:
			post("RetroAchievements: " + std::string{event->server_error->error_message});
			break;
		case RC_CLIENT_EVENT_DISCONNECTED:
			post("RetroAchievements: offline, unlocks will be sent later");
			break;
		case RC_CLIENT_EVENT_RECONNECTED:
			post("RetroAchievements: unlocks sent");
			break;
	}
}

static void saveToken()
{
	auto user = rc_client_get_user_info(client);
	if(!user)
		return;
	std::ofstream f{tokenPath, std::ios::trunc};
	f << user->username << '\n' << user->token << '\n';
}

static void onLogin(int result, const char *error, rc_client_t *, void *fromPassword)
{
	if(result == RC_OK)
	{
		if(fromPassword)
		{
			saveToken();
			post("RetroAchievements: signed in as " + userName());
		}
	}
	else if(fromPassword || result == RC_INVALID_CREDENTIALS || result == RC_EXPIRED_TOKEN)
	{
		post("RetroAchievements: sign-in failed" + (error ? ": " + std::string{error} : std::string{}));
	}
}

void init(JNIEnv *env, jobject baseActivity, std::string dataDir, void (*notify)())
{
	if(client)
		return;
	env->GetJavaVM(&vm);
	activity = env->NewGlobalRef(baseActivity);
	tokenPath = dataDir + "/retroachievements.txt";
	notifyMessages = notify;
	client = rc_client_create(read, serverCall);
	rc_client_set_hardcore_enabled(client, 0);
	rc_client_set_event_handler(client, onEvent);
	std::ifstream f{tokenPath};
	std::string user, token;
	if(std::getline(f, user) && std::getline(f, token) && user.size() && token.size())
		rc_client_begin_login_with_token(client, user.c_str(), token.c_str(), onLogin, nullptr);
}

void login(const std::string &user, const std::string &password)
{
	if(client)
		rc_client_begin_login_with_password(client, user.c_str(), password.c_str(), onLogin, (void*)1);
}

void logout()
{
	if(!client)
		return;
	rc_client_logout(client);
	std::remove(tokenPath.c_str());
}

std::string userName()
{
	auto user = client ? rc_client_get_user_info(client) : nullptr;
	return user ? user->display_name : "";
}

static void onGameLoaded(int result, const char *error, rc_client_t *, void *)
{
	if(result == RC_OK)
	{
		auto game = rc_client_get_game_info(client);
		rc_client_user_game_summary_t summary{};
		rc_client_get_user_game_summary(client, &summary);
		post(std::string{game->title} + ": " + std::to_string(summary.num_unlocked_achievements) + " of " +
			std::to_string(summary.num_core_achievements) + " achievements");
	}
	else if(result == RC_NO_GAME_LOADED)
	{
		post("RetroAchievements: no achievements for this game");
	}
	else if(result != RC_LOGIN_REQUIRED && result != RC_ABORTED)
	{
		post("RetroAchievements: " + (error ? std::string{error} : std::string{"couldn't load the game"}));
	}
}

void loadGame(const uint8_t *rom, size_t size, ReadMemory readFunc)
{
	if(!client || !rc_client_get_user_info(client) && rc_client_get_load_game_state(client) == RC_CLIENT_LOAD_GAME_STATE_NONE
		&& !std::ifstream{tokenPath})
		return;
	readMemory = readFunc;
	rc_client_begin_identify_and_load_game(client, RC_CONSOLE_GAMEBOY_ADVANCE, nullptr, rom, size, onGameLoaded, nullptr);
}

void unloadGame()
{
	if(client)
		rc_client_unload_game(client);
}

void reset()
{
	if(client)
		rc_client_reset(client);
}

void doFrame()
{
	if(client)
		rc_client_do_frame(client);
}

}
