# PLAN — Balloon, a Smalltalk-80 and Star–spirited machine in C + WebAssembly

See [docs/HISTORY.md](docs/HISTORY.md) for the history and for every choice
below set against the originals.

## The shape of it

One virtual machine, one image built from layers of Smalltalk source, and
several **editions** that differ only in which layers they load and what
they start:

```
  editions      smalltalk.html        star.html          (later: others)
                Browser, Workspace    the desktop:       ...
                Transcript, ...       icons, documents,
                                      property sheets
  ─────────────────────────────────────────────────────────────────────
  st/star       ·                     the Star layer
  st/mvc        the Smalltalk-80 environment (MVC, browsers, debugger)
  st/graphics   Form, BitBlt, Pen, Rectangle, text and fonts
  st/kernel     Object, Behavior, numbers, collections, streams, processes
  ─────────────────────────────────────────────────────────────────────
  vm/           object memory, interpreter, primitives, BitBlt, Display  (C)
  host/         the browser (host.js) and native test hosts
```

Everything above `vm/` is Smalltalk and can be read and changed while it
runs. Choosing the Star as a *layer in Smalltalk* rather than a program of
its own is deliberate: the real Star was written in Mesa, so this is a
"what if", but it means every edition shares the compiler, the debugger and
the inspector, and a Star document can be opened in a Smalltalk browser.

## Decisions

- **The Blue Book is the specification** for the bytecodes, the primitives
  and their numbers, BitBlt, and the class library's protocols (Goldberg &
  Robson, *Smalltalk-80: The Language and its Implementation*, 1983).
- **Our own object memory.** The book's 16-bit object pointers allow 32K
  objects, which was already tight in 1983. Balloon keeps the book's object
  model (header, class, pointer and byte objects, SmallIntegers tagged in
  the pointer) but with 32-bit pointers. It will therefore not load the
  original Xerox images, and needs none: the image is built from `st/`.
- **No Xerox code, bitmaps or names.** Our own sources, fonts and icons, in
  the spirit of the originals. The book is read and implemented, not copied.
- **The same toolchain as Lantern:** clang `--target=wasm32` and `wasm-ld`,
  no Emscripten, no libc; a native build of the same C for the tests.

## Milestones

- **M0 — done (2026-11-26).** The skeleton.
  - `make` builds `build/web/` and `build/web/balloon.html`, the whole machine
    in one file; `make serve` serves it on http://localhost:8743/.
  - `vm/bitblt.c`: BitBlt with all 16 combination rules, halftones,
    clipping and self-overlapping copies. `make test` checks 20000 random
    BitBlts against a bit-at-a-time model of the book's definition and
    writes `build/shot.png`.
  - The Display is a 1-bit Form; the cursor is a 16x16 Form drawn over it.
  - `vm/demo.c`, a placeholder until M4: a gray desktop and a window
    dragged by its title bar, all drawn with BitBlt.
- **M1 — object memory.** Object table or direct pointers (to decide),
  allocation, a compacting garbage collector, SmallIntegers, and the
  checks that go with them (GC stress with heap verification, as in Lantern).
- **M2 — the interpreter.** The Blue Book bytecodes, contexts, method
  lookup with a cache, the arithmetic and control primitives.
  `tools/stc.py` is a bootstrap compiler from Smalltalk source (in chunk
  format) to a first image; `3 + 4` prints 7.
- **M3 — the compiler in Smalltalk.** Scanner, Parser, Encoder, written in
  `st/kernel`, compile themselves at boot and take over from `tools/stc.py`.
- **M4 — graphics in Smalltalk.** Form, BitBlt (the primitive), Pen,
  Rectangle, Point, a font of our own and CharacterScanner. `vm/demo.c` goes.
- **M5 — the Smalltalk-80 environment.** MVC: ScheduledControllers,
  StandardSystemView, the yellow- and blue-button menus, Workspace,
  Transcript, the System Browser, the Inspector, the Debugger.
  **The `smalltalk` edition.**
- **M6 — snapshots.** Save and resume the image (IndexedDB in the browser,
  a file natively), with a fingerprint and checksum as in Lantern.
- **S1 — the Star desktop.** Icons for documents, folders and the
  wastebasket; the generic keys Move, Copy, Delete, Props, Again, Undo
  (on function keys); property sheets. **The `star` edition.**
- **S2 — documents.** A WYSIWYG text editor with fonts and paragraphs,
  and frames for graphics in the text.
- **S3 — and then.** A record file, or the Star's graphics editor, or
  something of the period that is not from PARC at all, as a further layer.
