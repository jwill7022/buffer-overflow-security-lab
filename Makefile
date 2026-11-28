SHELL := /bin/bash
.DEFAULT_GOAL := all
CC = gcc
BASE := -std=c11 -Wall -Wextra -Wformat=2 -O0 -g
BUILD := build
LOG := evidence/logs
PROGRAMS := patched patched-asan canary-off nx_probe aslr-pie aslr-nopie

.PHONY: all binaries test clean
all:
	@mkdir -p $(LOG)
	@set -o pipefail; { uname -smr; $(CC) --version; $(MAKE) --no-print-directory binaries; } 2>&1 | tee $(LOG)/build.log

binaries: $(addprefix $(BUILD)/,$(PROGRAMS))

$(BUILD):
	mkdir -p $@

$(BUILD)/patched: src/patched.c | $(BUILD)
	$(CC) $(BASE) -fstack-protector-all $< -o $@

$(BUILD)/patched-asan: src/patched.c | $(BUILD)
	$(CC) $(BASE) -fsanitize=address -fno-omit-frame-pointer -fno-pie -no-pie $< -o $@

$(BUILD)/canary-off: src/patched.c | $(BUILD)
	$(CC) $(BASE) -fno-stack-protector $< -o $@

$(BUILD)/nx_probe: src/nx_probe.c | $(BUILD)
	$(CC) $(BASE) -Wl,-z,noexecstack $< -o $@

$(BUILD)/aslr-pie: src/aslr_probe.c | $(BUILD)
	$(CC) $(BASE) -fPIE -pie $< -o $@

$(BUILD)/aslr-nopie: src/aslr_probe.c | $(BUILD)
	$(CC) $(BASE) -fno-pie -no-pie $< -o $@

test:
	bash tests/check.sh all

clean:
	rm -f $(addprefix $(BUILD)/,$(PROGRAMS))
