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
- **The book's object memory, with wider pointers.** Balloon keeps the
  book's **object table**: a pointer is an index into the table, never an
  address, so `become:` swaps two entries and compaction moves objects
  without touching any pointer. It keeps the object model too (a header, a
  class, then pointers, 16-bit words or bytes; SmallIntegers tagged in the
  pointer; nil, false and true at 2, 4 and 6). But pointers are 32 bits, not
  16: the book's 32K objects were already tight in 1983. Reference counting
  gives way to a mark-compact collector. Balloon therefore cannot load the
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
- **M1 — done (2026-11-26).** The object memory, `vm/om.c`:
  - The Blue Book's **object table**: an oop is a SmallInteger (low bit 1,
    31 bits) or 2 × a table index. nil, false and true are 2, 4 and 6.
  - Four formats: pointers, 16-bit words, bytes, and methods (pointer
    fields, then bytes). In the heap: size, class, a word leading back to
    the entry, then the body.
  - **Mark-compact** collection: marking with an explicit stack (rescanning
    the marked objects when it overflows), then sliding the live objects
    down. Only table entries change; no pointer is ever rewritten.
  - **`become:`** swaps two entries.
  - C variables holding oops are registered as roots, as a shadow stack.
    Oops never go stale when objects move; roots only keep them alive.
  - `vm_init()` starts a 32 MiB heap with room for 1M objects.
  - **Tests** (`tests/om.c`): fixed checks, then a random torture of
    200,000 steps against a model that tracks identity and contents apart,
    with `become:` among the steps. Run plainly, collecting every 100
    allocations with the whole memory verified before and after each
    collection, with a tiny heap that fills up, and with a mark stack of 4.
    `make stress` collects at every allocation (100,000 steps, about 90,000
    collections, 6 s). Deliberately broken versions of `become:`,
    compaction and root marking are all caught. The stress run found one
    real bug: a collection during `om_init()` marked nil before it existed.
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
