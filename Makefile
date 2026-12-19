SHELL := /bin/bash

CXX ?= c++
BUILD ?= build
PLATFORM ?= mac
WORKSPACE_ROOT ?= $(abspath ..)
CATASTROPHE_DIR ?= $(WORKSPACE_ROOT)/Catastrophe
MLP1_TOOLCHAIN_IMAGE ?= ghcr.io/utility-muffin-research-kitchen/xylem-toolchain:local
MLP1_BUILD_PROFILE ?= size
JAWAKA_SDCARD_ROOT ?= $(WORKSPACE_ROOT)/Jawaka/mock-sdcard
SDCARD_PATH ?= $(JAWAKA_SDCARD_ROOT)
UMRK_PLATFORM_PATH ?= $(SDCARD_PATH)/.system/leaf/platforms/mac
APPS_PATH ?= $(SDCARD_PATH)/Apps
# Shared CJK font root (Leaf stages Catastrophe's res/ as CAT_FONTS_DIR).
CAT_FONTS_DIR ?= $(CATASTROPHE_DIR)/res
# Mock of the runtime contract's per-app userdata root for native runs.
USERDATA_PATH ?= $(SDCARD_PATH)/.userdata/mac
# Translation authoring/build lane.
I18N_POS := $(wildcard i18n/*.po)
I18N_TSV_DIR := $(BUILD)/i18n
I18N_REVIEW_DIR := $(BUILD)/i18n-review
I18N_TSV := $(patsubst i18n/%.po,$(I18N_TSV_DIR)/%.tsv,$(I18N_POS))
I18N_COVERAGE_GATE ?= 90
MLP1_REMOTE_SDCARD_PATH ?= /mnt/sdcard
MLP1_SYSTEM_PATH ?= $(MLP1_REMOTE_SDCARD_PATH)/.system/leaf/platforms/mlp1
MLP1_APPS_PATH ?= $(MLP1_REMOTE_SDCARD_PATH)/Apps/mlp1

APP_NAME := Thing-File
APP_BIN_NAME := thing-file
PACKAGE_NAME := Thing-File.pak
PACKAGE_ROOT := $(BUILD)/package
PACKAGE_DIR := $(PACKAGE_ROOT)/$(PACKAGE_NAME)
OUTDIR := $(BUILD)/obj
EXECUTABLE := $(BUILD)/bin/$(APP_BIN_NAME)

CXXSTD := -std=c++17
CWARN := -Wall -Wextra -Wno-unused-parameter -Wno-sign-compare
CXXFLAGS_PLATFORM ?=
LDFLAGS_PLATFORM ?=

ifneq ($(filter mlp1 rgdsplus,$(PLATFORM)),)
MLP1_FLAGS_MK ?= $(firstword $(wildcard $(or $(TOOLCHAIN_DIR),/opt/xylem-toolchain)/umrk/mlp1-build-flags.mk $(WORKSPACE_ROOT)/xylem-toolchain/flags/umrk-build-flags.mk ../xylem-toolchain/flags/umrk-build-flags.mk))
ifneq ($(MLP1_FLAGS_MK),)
include $(MLP1_FLAGS_MK)
else
UMRK_MLP1_TARGET_SOC ?= rk3566
UMRK_MLP1_TARGET_CPU ?= cortex-a55
UMRK_MLP1_PROFILE_CXXFLAGS ?= -Os -mcpu=cortex-a55 -mtune=cortex-a55 -ffunction-sections -fdata-sections -DNDEBUG
UMRK_MLP1_PROFILE_LDFLAGS ?= -Wl,--gc-sections
endif
CXXOPT ?= $(UMRK_MLP1_PROFILE_CXXFLAGS)
LDFLAGS_PLATFORM += $(UMRK_MLP1_PROFILE_LDFLAGS)
else
CXXOPT ?= -Os
endif

SDL := SDL2
SDL_CFLAGS := $(shell pkg-config --cflags sdl2 SDL2_image SDL2_ttf)
SDL_LDFLAGS := $(shell pkg-config --libs sdl2 SDL2_image SDL2_ttf)

CXXFLAGS_COMMON := $(CXXSTD) $(CWARN) $(CXXOPT) $(CXXFLAGS_PLATFORM) $(SDL_CFLAGS) -DUSE_SDL2 -DAPP_NAME=\"$(APP_NAME)\" -DRES_DIR=\"res/\"
LINKFLAGS_COMMON := $(LDFLAGS_PLATFORM) $(SDL_LDFLAGS)
ifeq ($(shell uname -s),Darwin)
LINKFLAGS_COMMON += -framework CoreFoundation
endif

FONTS_NATIVE := {"$(CATASTROPHE_DIR)/res/font.ttf",8},{"SourceCodePro-Semibold.ttf",8},{"SourceCodePro-Regular.ttf",8}
FONTS_MLP1 := {"$(MLP1_APPS_PATH)/$(PACKAGE_NAME)/res/font.ttf",8},{"SourceCodePro-Semibold.ttf",8},{"SourceCodePro-Regular.ttf",8}
FONTS_RGDSPLUS := {"$(MLP1_REMOTE_SDCARD_PATH)/Apps/rgdsplus/$(PACKAGE_NAME)/res/font.ttf",8},{"SourceCodePro-Semibold.ttf",8},{"SourceCodePro-Regular.ttf",8}

ifeq ($(PLATFORM),mlp1)
PLATFORM_ID := mlp1
PATH_DEFAULT := $(MLP1_REMOTE_SDCARD_PATH)
PATH_DEFAULT_RIGHT := $(MLP1_SYSTEM_PATH)
FILE_SYSTEM := /dev/mmcblk1p1
SCREEN_WIDTH := 480
SCREEN_HEIGHT := 360
PPU_X := 2
PPU_Y := 2
CXXFLAGS_COMMON += -DPLATFORM_MLP1 -DFONTS='$(FONTS_MLP1)'
else ifeq ($(PLATFORM),rgdsplus)
PLATFORM_ID := rgdsplus
PATH_DEFAULT := $(MLP1_REMOTE_SDCARD_PATH)
PATH_DEFAULT_RIGHT := $(MLP1_REMOTE_SDCARD_PATH)/.system/leaf/platforms/rgdsplus
FILE_SYSTEM := /dev/mmcblk1p1
SCREEN_WIDTH := 512
SCREEN_HEIGHT := 384
PPU_X := 2
PPU_Y := 2
CXXFLAGS_COMMON += -DPLATFORM_MLP1 -DFONTS='$(FONTS_RGDSPLUS)'
else
PLATFORM_ID := mac
PATH_DEFAULT := $(SDCARD_PATH)
PATH_DEFAULT_RIGHT := $(UMRK_PLATFORM_PATH)
FILE_SYSTEM := /
SCREEN_WIDTH := 640
SCREEN_HEIGHT := 480
PPU_X := 1
PPU_Y := 1
# The native build runs at PPU 1 and picks the low-DPI font stack; upstream's
# LOW_DPI_FONTS default names faces this package does not ship. Point it at the
# same valid faces as the normal stack; runtime font loading inserts the shared
# Source Han face into either vector.
CXXFLAGS_COMMON += -DFONTS='$(FONTS_NATIVE)' -DLOW_DPI_FONTS='$(FONTS_NATIVE)'
endif

CXXFLAGS_COMMON += \
	-DPATH_DEFAULT=\"$(PATH_DEFAULT)\" \
	-DPATH_DEFAULT_RIGHT=\"$(PATH_DEFAULT_RIGHT)\" \
	-DFILE_SYSTEM=\"$(FILE_SYSTEM)\" \
	-DSCREEN_WIDTH=$(SCREEN_WIDTH) \
	-DSCREEN_HEIGHT=$(SCREEN_HEIGHT) \
	-DPPU_X=$(PPU_X) \
	-DPPU_Y=$(PPU_Y) \
	-DSCREEN_BPP=32 \
	-DAUTOSCALE=1 \
	-DAUTOSCALE_DPI=0

OBJS := \
	main.o commander.o config.o dialog.o fileLister.o fileutils.o i18n.o keyboard.o panel.o resourceManager.o \
	screen.o sdl_ttf_multifont.o sdlutils.o text_edit.o utf8.o text_viewer.o image_viewer.o window.o \
	umrk_input.o \
	sdl_gfx/SDL2_rotozoom.o

DEPFILES := $(patsubst %.o,$(OUTDIR)/%.d,$(OBJS))

.PHONY: all native run-native i18n-pot i18n-check i18n-parser-test i18n-runtime-test i18n-build i18n-review package package-native package-build package-platform package-mlp1 package-rgdsplus mlp1 rgdsplus install-jawaka-app adb-stage-pak-mlp1 clean check-sdl

all: native

native: $(EXECUTABLE)

check-sdl:
	@pkg-config --exists sdl2 SDL2_image SDL2_ttf 2>/dev/null || \
		( echo "SDL2 libraries not found. Install with: brew install sdl2 sdl2_image sdl2_ttf" && exit 1 )

$(BUILD)/bin:
	@mkdir -p "$@"

$(EXECUTABLE): $(addprefix $(OUTDIR)/,$(OBJS)) | $(BUILD)/bin
	$(CXX) -o "$@" $^ $(LINKFLAGS_COMMON)

$(OUTDIR)/%.o: src/%.cpp | check-sdl
	@mkdir -p "$(@D)"
	$(CXX) $(CXXFLAGS_COMMON) -MP -MMD -MF "$(@:%.o=%.d)" -c "$<" -o "$@"

$(OUTDIR)/%.o: src/%.c | check-sdl
	@mkdir -p "$(@D)"
	$(CXX) $(CXXFLAGS_COMMON) -MP -MMD -MF "$(@:%.o=%.d)" -c "$<" -o "$@"

run-native: native
	@mkdir -p "$(USERDATA_PATH)"
	SDCARD_PATH="$(SDCARD_PATH)" \
	UMRK_PLATFORM_PATH="$(UMRK_PLATFORM_PATH)" \
	APPS_PATH="$(APPS_PATH)" \
	JAWAKA_SDCARD_ROOT="$(JAWAKA_SDCARD_ROOT)" \
	CAT_FONTS_DIR="$(CAT_FONTS_DIR)" \
	USERDATA_PATH="$(USERDATA_PATH)" \
	THING_FILE_I18N_DIR="$(I18N_TSV_DIR)" \
	"$(EXECUTABLE)" --res-dir "$(CURDIR)/res"

# Regenerate the canonical key list from direct literal T() calls in the
# sources. Commit the result -- `make i18n-check` diffs it, so a UI-string
# change without a regenerated .pot fails there.
i18n-pot:
	python3 tools/i18n-extract.py

# What CI runs: the committed .pot must match the code, and any committed
# translation must parse, carry no orphan or duplicate keys, keep its printf
# conversions compatible with its keys, and reach the coverage gate.
i18n-parser-test:
	python3 tools/i18n-parser-test.py

$(BUILD)/bin/i18n-runtime-test: tests/i18n-runtime-test.cpp src/i18n.cpp src/i18n.h | $(BUILD)/bin
	$(CXX) $(CXXSTD) $(CWARN) -Isrc tests/i18n-runtime-test.cpp src/i18n.cpp -o "$@"

i18n-runtime-test: $(BUILD)/bin/i18n-runtime-test
	"$<"

i18n-check: i18n-parser-test i18n-runtime-test
	python3 tools/i18n-extract.py --check --gate $(I18N_COVERAGE_GATE) --po $(I18N_POS)

# Release tables: fuzzy entries never ship.
$(I18N_TSV_DIR):
	@mkdir -p "$@"

$(I18N_TSV_DIR)/%.tsv: i18n/%.po tools/i18n-po2tsv.py | $(I18N_TSV_DIR)
	python3 tools/i18n-po2tsv.py $< -o $@

i18n-build: $(I18N_TSV)

# Live-review tables (fuzzy entries included on purpose), named so they can be
# dropped into $USERDATA_PATH/Thing-File/i18n/ for the on-device wording pass.
i18n-review:
	@mkdir -p "$(I18N_REVIEW_DIR)"
	@for po in $(I18N_POS); do \
		lang=$${po##*/}; lang=$${lang%.po}; \
		python3 tools/i18n-po2tsv.py --fuzzy "$$po" -o "$(I18N_REVIEW_DIR)/$$lang.tsv" || exit 1; \
	done

package package-native: native
	$(MAKE) BUILD="$(BUILD)" PLATFORM="$(PLATFORM)" package-build

package-platform:
	@test -n "$(PLATFORM)" || { echo "usage: make package-platform PLATFORM=<platform>" >&2; exit 1; }
	@case "$(PLATFORM)" in \
		mlp1) $(MAKE) package-mlp1 ;; \
		rgdsplus) $(MAKE) package-rgdsplus ;; \
		mac) $(MAKE) PLATFORM=mac package-native ;; \
		*) echo "unsupported Thing-File package platform: $(PLATFORM)" >&2; exit 1 ;; \
	esac

package-build: i18n-check i18n-build
	@rm -rf "$(PACKAGE_ROOT)"
	@mkdir -p "$(PACKAGE_DIR)/bin" "$(PACKAGE_DIR)/res" "$(PACKAGE_DIR)/res/i18n"
	@cp -f "$(EXECUTABLE)" "$(PACKAGE_DIR)/bin/$(APP_BIN_NAME)"
	@cp -Rf res/. "$(PACKAGE_DIR)/res/"
	@if [ -n "$(I18N_POS)" ]; then cp -f $(I18N_TSV) "$(PACKAGE_DIR)/res/i18n/"; fi
	@if [ -f "$(CATASTROPHE_DIR)/res/font.ttf" ]; then cp -f "$(CATASTROPHE_DIR)/res/font.ttf" "$(PACKAGE_DIR)/res/font.ttf"; fi
	@cp -f "pak/launch.sh" "$(PACKAGE_DIR)/launch.sh"
	@{ \
		printf '{\n'; \
		printf '  "name": "File Explorer",\n'; \
		printf '  "icon": "res/icon.png",\n'; \
		printf '  "platform": "$(PLATFORM_ID)",\n'; \
		printf '  "pak_version": "0.1.0",\n'; \
		printf '  "min_jawaka_version": "0.0.1",\n'; \
		printf '  "author": "LoveRetro & UMRK",\n'; \
		printf '  "description": "Two-pane commander-style file manager, with browsing, text editing, image viewing, copy, move, rename, delete, symlinks, directory creation, and disk usage inspection."\n'; \
		printf '}\n'; \
	} > "$(PACKAGE_DIR)/pak.json"
	@if [ "$(PLATFORM_ID)" = "mlp1" ] || [ "$(PLATFORM_ID)" = "rgdsplus" ]; then \
		target_soc="$(UMRK_MLP1_TARGET_SOC)"; \
		if [ "$(PLATFORM_ID)" = "rgdsplus" ]; then target_soc="rk3568"; fi; \
		{ \
			printf '{\n'; \
			printf '  "platform": "%s",\n' "$(PLATFORM_ID)"; \
			printf '  "target_soc": "%s",\n' "$$target_soc"; \
			printf '  "target_cpu": "%s",\n' "$(UMRK_MLP1_TARGET_CPU)"; \
			printf '  "build_profile": "%s",\n' "$(MLP1_BUILD_PROFILE)"; \
			printf '  "cxxflags": "%s",\n' "$(CXXOPT)"; \
			printf '  "ldflags": "%s",\n' "$(LDFLAGS_PLATFORM)"; \
			printf '  "binaries": ["bin/$(APP_BIN_NAME)"],\n'; \
			printf '  "exceptions": []\n'; \
			printf '}\n'; \
		} > "$(PACKAGE_DIR)/build-manifest.json"; \
	fi
	@chmod 755 "$(PACKAGE_DIR)/launch.sh" "$(PACKAGE_DIR)/bin/$(APP_BIN_NAME)"
	@find "$(PACKAGE_DIR)" -maxdepth 3 -type f -print | sort

mlp1 rgdsplus:
	docker run --rm \
		-e MLP1_BUILD_PROFILE="$(MLP1_BUILD_PROFILE)" \
		-v "$(CURDIR)":/workspace/Thing-File \
		-v "$(abspath $(CATASTROPHE_DIR))":/workspace/Catastrophe:ro \
		-w /workspace/Thing-File \
		"$(MLP1_TOOLCHAIN_IMAGE)" \
		make PLATFORM=$@ BUILD=build/$@ CATASTROPHE_DIR=/workspace/Catastrophe native

package-mlp1: mlp1
	$(MAKE) PLATFORM=mlp1 BUILD=build/mlp1 CATASTROPHE_DIR="$(CATASTROPHE_DIR)" package-build

package-rgdsplus: rgdsplus
	$(MAKE) PLATFORM=rgdsplus BUILD=build/rgdsplus CATASTROPHE_DIR="$(CATASTROPHE_DIR)" package-build

install-jawaka-app: package-native
	@mkdir -p "$(APPS_PATH)/$(PLATFORM_ID)"
	@rm -rf "$(APPS_PATH)/$(PLATFORM_ID)/$(PACKAGE_NAME)"
	@cp -R "$(PACKAGE_DIR)" "$(APPS_PATH)/$(PLATFORM_ID)/$(PACKAGE_NAME)"
	@echo "Installed $(PACKAGE_NAME) to $(APPS_PATH)/$(PLATFORM_ID)"

adb-stage-pak-mlp1: package-mlp1
	scripts/adb-stage-pak.sh

clean:
	rm -rf "$(BUILD)"

-include $(DEPFILES)
