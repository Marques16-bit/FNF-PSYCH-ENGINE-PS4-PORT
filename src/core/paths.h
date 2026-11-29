// Caminhos de conteudo externo. Tudo pesado vive FORA do .pkg.
#pragma once
#include <cstdlib>
#include <string>
#include <sys/stat.h>
#include <sys/types.h>

namespace psych {

#ifdef PSYCH_PS4
inline const char* dataRoot() { return "/data/PsychEngine"; }
#else
// Build de teste no PC: PSYCH_ROOT=./data_test ./psych_host
inline const char* dataRoot() {
  const char* e = getenv("PSYCH_ROOT");
  return e ? e : "./data_test";
}
#endif

inline std::string modsDir()   { return std::string(dataRoot()) + "/mods"; }
inline std::string assetsDir() { return std::string(dataRoot()) + "/assets"; }
inline std::string logsDir()   { return std::string(dataRoot()) + "/logs"; }

// mkdir -p
inline bool makeDirs(const std::string& path) {
  std::string cur;
  for (size_t i = 0; i <= path.size(); ++i) {
    if (i == path.size() || path[i] == '/') {
      if (!cur.empty()) {
        if (mkdir(cur.c_str(), 0777) != 0) {
          struct stat st;
          if (stat(cur.c_str(), &st) != 0 || !S_ISDIR(st.st_mode)) return false;
        }
      }
    }
    if (i < path.size()) cur += path[i];
  }
  return true;
}

}  // namespace psych
