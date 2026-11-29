// Log em arquivo (/data/PsychEngine/logs/engine.log) + stdout.
#pragma once
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <string>
#include "core/paths.h"

namespace psych {

class Log {
 public:
  static Log& get() { static Log l; return l; }

  bool open() {
    if (!makeDirs(logsDir())) return false;
    f_ = fopen((logsDir() + "/engine.log").c_str(), "a");
    return f_ != nullptr;
  }

  void write(const char* fmt, ...) {
    char msg[1024];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(msg, sizeof(msg), fmt, ap);
    va_end(ap);
    time_t t = time(nullptr);
    printf("[%ld] %s\n", (long)t, msg);
    if (f_) { fprintf(f_, "[%ld] %s\n", (long)t, msg); fflush(f_); }
  }

  ~Log() { if (f_) fclose(f_); }

 private:
  FILE* f_ = nullptr;
};

}  // namespace psych

#define PLOG(...) ::psych::Log::get().write(__VA_ARGS__)
