// Incluido a forca (-include) em todo arquivo C++ do PS4.
// A libc do OpenOrbis nao declara nanosleep, mas o libc++ (__threading_support) usa.
#pragma once
#include <time.h>
#ifdef __cplusplus
extern "C" {
#endif
int nanosleep(const struct timespec*, struct timespec*);
#ifdef __cplusplus
}
#endif
