#include <stdafx.h>
#include <deque>
#include <filesystem>
#include <string>
#include "logger.h"
#ifdef __ANDROID__
#include <android/log.h>
#endif

// minimal logger (stderr on the PC, logcat tag "xport" on Android).
namespace os::logger
{
    static Mutex g_logMutex;
    static std::deque<std::string> g_recentLines;
    static std::string g_logPath;
    constexpr size_t RECENT_LINES = 64;
    constexpr uintmax_t MAX_LOG_BYTES = 4u * 1024u * 1024u;

    void Init()
    {
    }

    void SetFilePath(std::string path)
    {
        std::lock_guard lock(g_logMutex);
        g_logPath = std::move(path);
    }

    void Log(const std::string_view str, ELogType type, const char* func)
    {
        static constexpr const char* s_prefixes[] = { "", "[stub] ", "[warn] ", "[error] " };
        const char* prefix = s_prefixes[size_t(type)];
        std::lock_guard lock(g_logMutex);
#ifdef __ANDROID__
        static constexpr int s_priorities[] = { ANDROID_LOG_INFO, ANDROID_LOG_DEBUG, ANDROID_LOG_WARN, ANDROID_LOG_ERROR };
        __android_log_print(s_priorities[size_t(type)], "xport", "%s%s%s%.*s", prefix, func ? func : "", func ? ": " : "", int(str.size()), str.data());
#endif
        // Also on Android: the phase 2 build runs from adb shell, where stderr is the quickest view.
        fprintf(stderr, "%s%s%s%.*s\n", prefix, func ? func : "", func ? ": " : "", int(str.size()), str.data());
        const std::string line = fmt::format("{}{}{}{}\n", prefix, func ? func : "", func ? ": " : "", str);
        if (!g_logPath.empty())
        {
            std::error_code ec;
            if (std::filesystem::file_size(g_logPath, ec) > MAX_LOG_BYTES)
            {
                std::filesystem::remove(g_logPath + ".1", ec);
                ec.clear();
                std::filesystem::rename(g_logPath, g_logPath + ".1", ec);
            }
            if (FILE* file = fopen(g_logPath.c_str(), "ab"))
            {
                fwrite(line.data(), 1, line.size(), file);
                fclose(file);
            }
        }
        g_recentLines.push_back(line.substr(0, line.size() - 1));
        if (g_recentLines.size() > RECENT_LINES)
            g_recentLines.pop_front();
    }

    std::vector<std::string> GetRecentLines(size_t count)
    {
        std::lock_guard lock(g_logMutex);
        count = std::min(count, g_recentLines.size());
        return { g_recentLines.end() - count, g_recentLines.end() };
    }
}
