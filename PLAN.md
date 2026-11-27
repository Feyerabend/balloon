# PLAN — Balloon, a Smalltalk-80 and Star–spirited machine in C + WebAssembly

See [docs/HISTORY.md](docs/HISTORY.md) for the history and for every choice
below set against the originals.

## The shape of it

One virtual machine, one image built from layers of Smalltalk source, and
several **editions** that differ only in which layers they load and what
they start:

```
  editions      balloon.html          star.html
                Browser, Workspace    the desktop:       ...
                Transcript, ...       icons, documents,
                                      property sheets
  ─────────────────────────────────────────────────────────────────────
  st/star       ·                     the Star layer: desktop, documents,
                                      records, paintings, cards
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

## What was built

The work went in milestones, each tested before the next; the commit
history has the detail. In order:

**The machine (M0–M7).**

- **M0–M1.** The skeleton, and the object memory: the book's object
  table with 32-bit pointers, a mark-compact collector, `become:`.
- **M2.** The Blue Book's interpreter, its primitives, and a first image
  built from `st/` by a bootstrap compiler in Python (`tools/stc.py`).
- **M3.** A compiler in Smalltalk, which at boot compiles every method
  again and checks each against the bootstrap compiler's; LargeIntegers.
- **M4.** Graphics in Smalltalk: Form, BitBlt (checked against a model,
  rule by rule), Pen, Rectangle, a proportional font.
- **M5.** MVC, windows, menus, the Transcript and workspaces; the tools:
  the System Browser, the Inspector, the Debugger.
- **M6.** Snapshots of the whole machine, kept in the browser.
- **M7.** Processes as in the Blue Book: Semaphores, Delays, `fork`, and
  errors in background processes opening debuggers.

**Smalltalk-80, as it looked and worked (M8 and after).** Windows with
label tabs; the red, yellow and blue buttons; the ABC80's characters as
the font (with bold, italic and double-size faces made from it);
Fractions and Floats, exact and correctly printed; files kept beside the
image, with file in and file out; an analog clock in a process of its
own; the page's own controls (pixel size, full screen, which button is
yellow). Fixes found by use: no flicker from half-drawn screens, no
strips left by scroll bars, menus kept in front of background drawing,
the clock going on after a snapshot, and saving only after real input,
seldom.

**The Star (S1–S4),** as a layer of Smalltalk in the same image:

- **S1.** The `star` edition: the desktop and its icons, the Star's keys
  (OPEN, PROPS, MOVE, COPY, DELETE, AGAIN, UNDO, STOP), a message line;
  windows that do not overlap, with commands in their headers; property
  sheets with Done, Apply and Cancel.
- **S2.** Documents shown as their pages and edited where they lie
  (looks for each character, paragraphs aligned, pages broken); a
  printer that prints in the background, a page a second, into a tray,
  and onto the computer's own printer; frames, pictures in the text; a
  calculator that counts exactly.
- **S3.** Fields with formulas in Smalltalk, after VERK, the ABC 802's
  work processor (a quote that works itself out); record files, sorted
  and selected by a condition, filling documents in, a document a
  record.
- **S4.** Paintings, with a palette of tools and patterns; card stacks
  linked by buttons, with a map, after NoteCards and the card stacks
  of the time.

**Documentation.** [docs/GUIDE.md](docs/GUIDE.md), the first hour;
[docs/TUTORIAL.md](docs/TUTORIAL.md), programming it, with examples
that the tests compile and run; [docs/HISTORY.md](docs/HISTORY.md), the
originals and how Balloon follows them.

## Tests

`make test` runs everything natively, in about ten minutes: the object
memory under stress, BitBlt against a model, some 400 expressions
compiled by both compilers, snapshots (and damaged ones refused), files,
the tutorial's examples, and two screen tests that drive the machine
with events and look at its pixels and its Transcript: the Smalltalk-80
edition (windows, menus, the debugger, processes, framing, the clock,
saving) and the Star (every part above, from the desktop to the card
stacks). They write `build/shot.png` and `build/star.png`. CI runs them
on Linux and macOS; Pages publishes `build/web/`.

## Later

The Star's graphics editor (structured drawings rather than pixels);
paintings edited in place in a document's frames; mail between two
Balloons, so that the out-basket sends. Or something of the period that
is not from PARC at all, as a further layer.
