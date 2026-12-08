# Balloon — build
#
#   make          build the browser version into build/web/
#   make test     run the native checks and write build/shot.png
#   make stress   the object memory, collecting at every allocation (slow)
#   make image    build/kernel.image, from st/kernel by tools/stc.py
#   make run      run the kernel image natively: ./build/balloon build/kernel.image
#   make serve    serve build/web/ on http://localhost:8743/
#                 (build/web/balloon.html is the whole machine in one file: open it from disk)
#   make clean

CLANG   ?= clang
WASM_LD ?= $(shell command -v wasm-ld 2>/dev/null || ls /opt/homebrew/opt/lld/bin/wasm-ld 2>/dev/null || echo /opt/homebrew/opt/llvm/bin/wasm-ld)
PYTHON  ?= python3
PORT    ?= 8743

# The virtual machine: everything in C. Everything above it is Smalltalk (st/).
VM_SRC  = vm/vm.c vm/om.c vm/interp.c vm/image.c vm/snapshot.c vm/bitblt.c vm/screen.c
HEADERS = vm/machine.h vm/om.h vm/bitblt.h vm/interp.h vm/screen.h
INTERP_SRC = vm/om.c vm/interp.c vm/image.c vm/snapshot.c vm/bitblt.c vm/screen.c

# The image's Smalltalk, in the order it is read: the kernel, graphics (with
# the font, made from fonts/abc80.txt by tools/mkfont.py), then MVC.
KERNEL_ST = st/kernel/Object.st st/kernel/Behavior.st st/kernel/Magnitude.st st/kernel/Numbers.st \
            st/kernel/Collection.st st/kernel/Streams.st st/kernel/Files.st st/kernel/Methods.st st/kernel/Processes.st st/kernel/Compiler.st st/kernel/System.st st/kernel/Sound.st st/kernel/Midi.st \
            st/graphics/Graphics.st build/Font.st st/mvc/MVC.st st/mvc/Tools.st \
            st/star/Text.st st/star/Star.st st/star/Records.st st/star/Paint.st st/star/Cards.st st/star/Score.st st/star/Roll.st st/star/Notate.st

CFLAGS        = -std=c11 -Wall -Wextra -Werror -Ivm -Ibuild -D_DEFAULT_SOURCE
WASM_CFLAGS   = $(CFLAGS) --target=wasm32 -O2 -ffreestanding -fno-builtin -nostdlib -mbulk-memory
NATIVE_CFLAGS = $(CFLAGS) -O1 -g -fsanitize=address,undefined
# the native builds' maths (trunc, for Floats): in libc on macOS, apart on Linux
NATIVE_LIBS   = -lm

# 64 MiB of linear memory: the object memory (a 32 MiB heap and an 8 MiB
# object table), and the Display and its RGBA copy for up to 2048x1600
# (about 13 MiB).
WASM_LDFLAGS = --no-entry --initial-memory=67108864 --max-memory=268435456 -z stack-size=1048576

WASM_OBJ = $(patsubst vm/%.c,build/wasm/%.o,$(VM_SRC) vm/klib.c)

.PHONY: all web test stress image run serve clean

all: web

web: build/web/vm.wasm build/web/index.html build/web/host.js build/web/balloon.html build/web/star.html

build/kernel_image.h: build/kernel.image tools/embed.py
	$(PYTHON) -I tools/embed.py $< $@ kernel_image

build/wasm/%.o: vm/%.c $(HEADERS) build/kernel_image.h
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

# the Star edition: the same page, which knows itself by its name
build/web/star.html: build/web/balloon.html
	cp $< $@

build/shot: tests/shot.c $(VM_SRC) $(HEADERS) build/kernel_image.h
	@mkdir -p build
	$(CLANG) $(NATIVE_CFLAGS) tests/shot.c $(VM_SRC) -o $@ $(NATIVE_LIBS)

image: build/kernel.image

build/Font.st: fonts/abc80.txt tools/mkfont.py
	@mkdir -p build
	$(PYTHON) -I tools/mkfont.py $< $@

build/kernel.image: $(KERNEL_ST) tools/stc.py
	@mkdir -p build
	$(PYTHON) -I tools/stc.py -o $@ --start System:startUp $(KERNEL_ST)

build/test.image: $(KERNEL_ST) tests/st/TestRunner.st tests/st/eval.txt tools/stc.py
	@mkdir -p build
	$(PYTHON) -I tools/stc.py -o $@ --eval tests/st/eval.txt $(KERNEL_ST) tests/st/TestRunner.st

build/balloon: host/native.c $(INTERP_SRC) $(HEADERS)
	@mkdir -p build
	$(CLANG) $(CFLAGS) -O2 -g host/native.c $(INTERP_SRC) -o $@ $(NATIVE_LIBS)

build/balloon-asan: host/native.c $(INTERP_SRC) $(HEADERS)
	@mkdir -p build
	$(CLANG) $(NATIVE_CFLAGS) host/native.c $(INTERP_SRC) -o $@ $(NATIVE_LIBS)

run: build/balloon build/kernel.image
	./build/balloon --stats build/kernel.image

build/omtest: tests/om.c vm/om.c vm/om.h
	@mkdir -p build
	$(CLANG) $(NATIVE_CFLAGS) tests/om.c vm/om.c -o $@

test: build/shot build/omtest build/balloon build/balloon-asan build/kernel.image build/test.image
	@echo "== the interpreter: the kernel image starts"
	./build/balloon build/kernel.image
	@echo "== Smalltalk expressions, checked by TestRunner"
	./build/balloon --stats build/test.image
	@echo "== same, with address/UB sanitizers"
	./build/balloon-asan build/test.image
	@echo "== same, collecting every 50 allocations and verifying the memory each time"
	./build/balloon --gc-every 50 --gc-verify build/test.image
	@echo "== same, in a heap of 360,000 words: collecting when full"
	./build/balloon --stats --heap 360000 build/test.image
	@echo "== snapshots: save, resume, and refuse damaged ones"
	@$(PYTHON) -I tools/stc.py -o build/snap.image --start SnapshotTest:run $(KERNEL_ST) tests/st/Snapshot.st > /dev/null
	@rm -f build/test.snapshot build/bad.snapshot
	@./build/balloon --snapshot build/test.snapshot build/snap.image > build/snap.out; \
	  if grep -qx "snapshot saved" build/snap.out; then echo "ok: a snapshot saved"; \
	  else cat build/snap.out; echo "FAIL: snapshot"; exit 1; fi
	@./build/balloon --gc-every 50 --gc-verify --snapshot build/test.snapshot build/snap.image > build/snap.out; \
	  if grep -q "snapshot: resumed" build/snap.out && grep -qx "resumed: 42 ('kept' 265252859812191058636308480000000 )" build/snap.out; \
	  then echo "ok: resumed, with the class, the method and the global made before it"; \
	  else cat build/snap.out; echo "FAIL: resume"; exit 1; fi
	@$(PYTHON) -I -c "import sys; d = bytearray(open(sys.argv[1], 'rb').read()); d[40000] ^= 0xFF; open(sys.argv[2], 'wb').write(d)" build/test.snapshot build/bad.snapshot; \
	  ./build/balloon --snapshot build/bad.snapshot build/snap.image > build/snap.out; \
	  if grep -q "snapshot: damaged" build/snap.out && grep -qx "snapshot saved" build/snap.out; \
	  then echo "ok: a damaged snapshot is refused, and the image starts afresh"; \
	  else cat build/snap.out; echo "FAIL: damaged snapshot"; exit 1; fi
	@head -c 3000 build/test.snapshot > build/bad.snapshot; \
	  ./build/balloon --snapshot build/bad.snapshot build/snap.image > build/snap.out; \
	  if grep -q "snapshot: truncated" build/snap.out; then echo "ok: a truncated snapshot is refused"; \
	  else cat build/snap.out; echo "FAIL: truncated snapshot"; exit 1; fi
	@./build/balloon --snapshot build/test.snapshot build/kernel.image > build/snap.out; \
	  if grep -q "snapshot: of another image" build/snap.out; then echo "ok: a snapshot of another image is refused"; \
	  else cat build/snap.out; echo "FAIL: another image's snapshot"; exit 1; fi
	@echo "== files: Disk, FileStreams, file in and file out, in a directory"
	@$(PYTHON) -I tools/stc.py -o build/files.image --start FilesTest:run $(KERNEL_ST) tests/st/Files.st > /dev/null
	@rm -rf build/files; mkdir -p build/files
	@./build/balloon --files build/files build/files.image > build/files.out; \
	  grep "^ok: \|^FAIL" build/files.out; \
	  if grep -qx "files: all ok" build/files.out && test -f build/files/FiledIn.st; then echo "ok: the files"; \
	  else cat build/files.out; echo "FAIL: files"; exit 1; fi
	@echo "== sound: notes, a player in a process, the host told of each note"
	@$(PYTHON) -I tools/stc.py -o build/sound.image --start SoundTest:run $(KERNEL_ST) tests/st/Sound.st > /dev/null
	@./build/balloon build/sound.image > build/sound.out; \
	  grep "^ok: \|^FAIL" build/sound.out; \
	  if grep "^sound: " build/sound.out | diff tests/sound.expected - > build/sound.diff; then echo "ok: the notes the host was told of"; \
	  else cat build/sound.diff; echo "FAIL: sound"; exit 1; fi
	@echo "== MIDI files: read, and written and read back"
	@$(PYTHON) -I tools/stc.py -o build/midi.image --start MidiTest:run $(KERNEL_ST) tests/st/Midi.st > /dev/null
	@rm -rf build/midi; $(PYTHON) -I tools/mkmidi.py build/midi
	@./build/balloon --files build/midi build/midi.image > build/midi.out; \
	  grep "^ok: \|^FAIL" build/midi.out; \
	  if grep -qx "midi: all ok" build/midi.out && grep "^midi: [0-9]" build/midi.out | sed 's/^midi: //' | diff build/midi/ode-played.txt - > build/midi.diff; \
	  then echo "ok: the MIDI files"; else cat build/midi.out build/midi.diff; echo "FAIL: MIDI files"; exit 1; fi
	@echo "== the tutorial's examples"
	@$(PYTHON) -I tools/stc.py -o build/tutorial.image --start TutorialTest:run $(KERNEL_ST) docs/tutorial/Counter.st docs/tutorial/StarNote.st tests/st/Tutorial.st > /dev/null
	@./build/balloon build/tutorial.image > build/tutorial.out; \
	  if grep -qx "tutorial: all ok" build/tutorial.out; then echo "ok: the tutorial's examples"; \
	  else cat build/tutorial.out; echo "FAIL: the tutorial"; exit 1; fi
	@echo "== errors stop the machine with a message"
	@check() { printf '%s ==> x\n' "$$1" > build/error.txt; \
	  $(PYTHON) -I tools/stc.py -o build/error.image --eval build/error.txt $(KERNEL_ST) tests/st/TestRunner.st > /dev/null || exit 1; \
	  ./build/balloon build/error.image > build/error.out; status=$$?; \
	  if [ $$status = 1 ] && grep -q "$$2" build/error.out; then echo "ok: $$1  -->  $$2"; \
	  else cat build/error.out; echo "FAIL: $$1 should stop with $$2"; exit 1; fi; }; \
	check '3 foo' 'Error: 3 does not understand #foo' && \
	check '(Probe escape) value: 3' 'Error: a block cannot return' && \
	check '3 ifTrue: [4]' 'Error: 3 is not true or false' && \
	check '1 / 0' 'Error: division by zero' && \
	check '1.5 / 0' 'Error: division by zero' && \
	check '3 + nil' 'nil is not a number' && \
	check '#(1 2) at: 3' 'Error: index 3 is out of bounds' && \
	check '[:x | x] value' 'Error: a block of 1 arguments was given 0' && \
	check 'Semaphore new wait' 'every process is waiting'
	@echo "== object memory"
	./build/omtest
	@echo "== same, collecting every 100 allocations and verifying the memory each time"
	./build/omtest --gc-every 100 --gc-verify --steps 50000
	@echo "== a small heap and table: often full"
	./build/omtest --heap 6000 --objects 600 --steps 50000
	@echo "== a mark stack of 4 entries: marking overflows and rescans"
	./build/omtest --mark-stack 4 --gc-every 50 --gc-verify --steps 20000
	@echo "== BitBlt and the screen"
	./build/shot build/shot.ppm
	$(PYTHON) -I tools/ppm2png.py build/shot.ppm build/shot.png
	@echo "== the Star desktop"
	./build/shot --star build/star.ppm
	$(PYTHON) -I tools/ppm2png.py build/star.ppm build/star.png

stress: build/omtest
	./build/omtest --gc-every 1 --gc-verify --steps 100000

serve: web
	$(PYTHON) -I -m http.server $(PORT) --directory build/web

clean:
	rm -rf build
