# =============================================================================
#  Psych Engine PS4 - Makefile (OpenOrbis PS4 Toolchain)
#
#  make                 -> build/psych.elf
#  make pkg             -> build/pkg/<CONTENT_ID>.pkg  (usa scripts/build_pkg.sh)
#  make clean
#
#  Opcoes:
#    ENABLE_LUA=1       compila Lua 5.4 (third_party/lua, baixado pelo CI)
#    ENABLE_VORBIS=1    compila stb_vorbis (third_party/stb)
#    BUILD=outro_dir    muda o diretorio de saida
# =============================================================================

OO_PS4_TOOLCHAIN ?= $(CURDIR)/.toolchain
export OO_PS4_TOOLCHAIN

PROJ    := psych
BUILD   ?= build
OBJDIR  := $(BUILD)/obj
ELF     := $(BUILD)/$(PROJ).elf

CC  := clang
CXX := clang++
LD  := ld.lld

ENABLE_LUA    ?= 0
ENABLE_VORBIS ?= 0

# ---- flags (mesmo esquema dos samples oficiais do OpenOrbis) ----------------
COMMON := --target=x86_64-pc-freebsd12-elf -fPIC -funwind-tables \
          -isysroot $(OO_PS4_TOOLCHAIN) -isystem $(OO_PS4_TOOLCHAIN)/include \
          -D__PS4__ -DPSYCH_PS4=1 -O2 -Wall -Wextra -Wno-unused-parameter
CFLAGS   := $(COMMON) -std=gnu11
# headers do libc++: acha automaticamente onde esta o <cstdio>
CXXV1 := $(or $(wildcard $(OO_PS4_TOOLCHAIN)/include/c++/v1),$(patsubst %/cstdio,%,$(firstword $(shell find $(OO_PS4_TOOLCHAIN)/include -name cstdio 2>/dev/null))))
CXXFLAGS := $(COMMON) -std=gnu++17 -isystem $(CXXV1) -include src/compat/ps4_compat.h
INCLUDES := -Isrc -Ithird_party/stb -Ithird_party/lua/src

LIBS       := -lc -lkernel -lc++
EXTRA_LIBS ?=
LDFLAGS    := -m elf_x86_64 -pie --script $(OO_PS4_TOOLCHAIN)/link.x --eh-frame-hdr \
              -L$(OO_PS4_TOOLCHAIN)/lib $(LIBS) $(EXTRA_LIBS) \
              $(OO_PS4_TOOLCHAIN)/lib/crt1.o

# ---- fontes ------------------------------------------------------------------
CXX_SRCS := $(shell find src -name '*.cpp' 2>/dev/null)
C_SRCS   := $(shell find src -name '*.c' 2>/dev/null)

TP_C_SRCS :=
ifeq ($(ENABLE_LUA),1)
TP_C_SRCS += $(filter-out %/lua.c %/luac.c,$(wildcard third_party/lua/src/*.c))
CXXFLAGS  += -DPSYCH_HAS_LUA=1
endif
ifeq ($(ENABLE_VORBIS),1)
TP_C_SRCS += third_party/stb/stb_vorbis.c
CXXFLAGS  += -DPSYCH_HAS_VORBIS=1
endif

OBJS    := $(CXX_SRCS:%.cpp=$(OBJDIR)/%.o) \
           $(C_SRCS:%.c=$(OBJDIR)/%.o) \
           $(TP_C_SRCS:%.c=$(OBJDIR)/%.o)
DEPS    := $(OBJS:.o=.d)

.PHONY: all pkg clean info
all: info $(ELF)

info:
	@echo "Toolchain: $(OO_PS4_TOOLCHAIN)"
	@test -f "$(OO_PS4_TOOLCHAIN)/link.x" || { echo "ERRO: toolchain nao encontrada. Rode scripts/fetch_toolchain.sh"; exit 1; }
	@test -n "$(CXXV1)" || { echo "ERRO: headers libc++ (cstdio) nao existem na toolchain. Conteudo de include/:"; ls "$(OO_PS4_TOOLCHAIN)/include" | head -40; exit 1; }
	@echo "libc++: $(CXXV1)"
	@echo "Fontes C++: $(words $(CXX_SRCS))  |  C: $(words $(C_SRCS))  |  3rd-party C: $(words $(TP_C_SRCS))"

$(ELF): $(OBJS)
	@mkdir -p $(dir $@)
	$(LD) $(OBJS) -o $@ $(LDFLAGS)

# Codigo de terceiros: sem warnings (nao e nosso)
$(OBJDIR)/third_party/%.o: third_party/%.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -w $(INCLUDES) -MMD -MP -c $< -o $@

$(OBJDIR)/%.o: %.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) $(INCLUDES) -MMD -MP -c $< -o $@

$(OBJDIR)/%.o: %.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) $(INCLUDES) -MMD -MP -c $< -o $@

pkg: $(ELF)
	BUILD=$(BUILD) ELF=$(ELF) bash scripts/build_pkg.sh

clean:
	rm -rf build build-full

-include $(DEPS)
