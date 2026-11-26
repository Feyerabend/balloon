# Balloon — build
#
#   make          build the browser version into build/web/
#   make test     run the native checks and write build/shot.png
#   make serve    serve build/web/ on http://localhost:8743/
#                 (build/web/balloon.html is the whole machine in one file: open it from disk)
#   make clean

CLANG   ?= clang
WASM_LD ?= $(shell command -v wasm-ld 2>/dev/null || ls /opt/homebrew/opt/lld/bin/wasm-ld 2>/dev/null || echo /opt/homebrew/opt/llvm/bin/wasm-ld)
PYTHON  ?= python3
PORT    ?= 8743

# The virtual machine: everything in C. Everything above it is Smalltalk (st/).
VM_SRC  = vm/vm.c vm/bitblt.c vm/demo.c
HEADERS = vm/machine.h vm/bitblt.h vm/demo.h

CFLAGS        = -std=c11 -Wall -Wextra -Werror -Ivm -D_DEFAULT_SOURCE
WASM_CFLAGS   = $(CFLAGS) --target=wasm32 -O2 -ffreestanding -fno-builtin -nostdlib -mbulk-memory
NATIVE_CFLAGS = $(CFLAGS) -O1 -g -fsanitize=address,undefined

# 32 MiB of linear memory: the Display and its RGBA copy for up to
# 2048x1600 (about 13 MiB), with room for the object memory to come.
WASM_LDFLAGS = --no-entry --initial-memory=33554432 --max-memory=268435456 -z stack-size=1048576

WASM_OBJ = $(patsubst vm/%.c,build/wasm/%.o,$(VM_SRC) vm/klib.c)

.PHONY: all web test serve clean

all: web

web: build/web/vm.wasm build/web/index.html build/web/host.js build/web/balloon.html

build/wasm/%.o: vm/%.c $(HEADERS)
	@mkdir -p build/wasm
	$(CLANG) $(WASM_CFLAGS) -c $< -o $@

build/web/vm.wasm: $(WASM_OBJ)
	@mkdir -p build/web
	$(WASM_LD) $(WASM_LDFLAGS) $^ -o $@

build/web/%: host/%
	@mkdir -p build/web
	cp $< $@

build/web/balloon.html: build/web/vm.wasm host/index.html host/host.js tools/single.py
	$(PYTHON) -I tools/single.py host/index.html host/host.js build/web/vm.wasm > $@

build/shot: tests/shot.c $(VM_SRC) $(HEADERS)
	@mkdir -p build
	$(CLANG) $(NATIVE_CFLAGS) tests/shot.c $(VM_SRC) -o $@

test: build/shot
	./build/shot build/shot.ppm
	$(PYTHON) -I tools/ppm2png.py build/shot.ppm build/shot.png

serve: web
	$(PYTHON) -I -m http.server $(PORT) --directory build/web

clean:
	rm -rf build
