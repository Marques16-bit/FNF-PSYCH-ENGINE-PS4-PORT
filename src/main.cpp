// Etapa 0: valida toda a cadeia (clang -> lld -> eboot.bin -> .pkg -> PS4)
// e a leitura/escrita em /data/PsychEngine. Video/audio/Lua entram nas proximas etapas.
#include <cstdio>
#include <unistd.h>
#ifdef PSYCH_PS4
#include <orbis/libkernel.h>
#define PSYCH_SLEEP_MS(ms) sceKernelUsleep((ms) * 1000)
#else
#define PSYCH_SLEEP_MS(ms) usleep((ms) * 1000)
#endif
#include <dirent.h>
#include "core/log.h"
#include "core/paths.h"

static int countEntries(const std::string& dir) {
  DIR* d = opendir(dir.c_str());
  if (!d) return -1;
  int n = 0;
  while (dirent* e = readdir(d)) {
    if (e->d_name[0] != '.') ++n;
  }
  closedir(d);
  return n;
}

int main(int, char**) {
  psych::makeDirs(psych::dataRoot());
  psych::makeDirs(psych::modsDir());
  psych::makeDirs(psych::assetsDir());

  if (!psych::Log::get().open()) {
    // Sem log em arquivo: segue so com stdout.
    printf("aviso: nao foi possivel abrir log em %s\n", psych::logsDir().c_str());
  }

  PLOG("Psych Engine PS4 - etapa 0 iniciada");
  PLOG("dataRoot = %s", psych::dataRoot());
#ifdef PSYCH_HAS_LUA
  PLOG("build inclui Lua 5.4");
#endif
#ifdef PSYCH_HAS_VORBIS
  PLOG("build inclui stb_vorbis");
#endif

  int mods = countEntries(psych::modsDir());
  PLOG("mods encontrados em %s: %d", psych::modsDir().c_str(), mods);

  for (int i = 0; i < 10; ++i) {
    PLOG("tick %d", i);
    PSYCH_SLEEP_MS(1000);
  }
  PLOG("etapa 0 finalizada");
  return 0;
}
