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
- **M2 — done (2026-11-26).** The interpreter and the first image:
  - `vm/interp.c`: the Blue Book's bytecodes (all of 0–255 that the book
    uses), contexts as objects for every send and block, BlockContexts that
    share their home's temporaries (not closures, not re-entrant, as in
    Smalltalk-80), non-local return with `cannotReturn:`, `mustBeBoolean`,
    `doesNotUnderstand:` with a Message, `super`, and a method cache.
    SmallInteger arithmetic and `==`, `class` run inline.
  - Primitives by the book's numbers: SmallInteger 1–17, `at:` `at:put:`
    `size` 60–64, `objectAt:` 68–69, `new` `new:` 70–71, `become:` 72,
    `instVarAt:` 73–74, `identityHash` 75, `newMethod:header:` 79,
    `blockCopy:` 80, `value…` 81–82, `perform:` 83–84, `flushCache` 89,
    `==` 110, `class` 111, quit 113, halt 114; and 128, our own, which
    writes a String on the host's console (the Transcript, for now).
  - Our own method header, a SmallInteger with the book's fields made
    wider: primitive (10 bits), arguments, temporaries, large context,
    literals (8 bits).
  - `vm/image.c` loads an image: the objects in oop order. The special
    objects Array (oop 8) is a root, and through it Smalltalk and every
    global.
  - `tools/stc.py`, the bootstrap compiler: chunk-format sources, a parser
    for Smalltalk-80 (with `:=` for the book's left arrow), code generation
    with `ifTrue:` `and:` `whileTrue:` and the like inlined as the book's
    compiler does, and the image writer, with method dictionaries hashed
    the way the interpreter and `Set>>findIndex:` probe them.
  - `st/kernel`, about 310 methods: Object, Boolean, classes and
    metaclasses, Magnitude, Number, Integer, SmallInteger, Character,
    Point, Collection down to Array, String and Symbol (interned through
    `SymbolTable`), Set and Dictionary (which grow with `become:`),
    Association, CompiledMethod, the contexts, Message, the Transcript and
    `System startUp`.
  - `make run` runs the kernel image natively (`build/balloon`); the
    browser runs the same image, embedded in `vm.wasm`, and writes the
    Transcript to the console. About 30 million bytecodes a second natively.
  - **Tests:** `tests/st/eval.txt`, 145 expressions and the printString of
    their values, checked in Smalltalk by `TestRunner`: arithmetic and
    precedence, characters, strings, symbols, literal arrays, blocks,
    inlined control, non-local return, recursion 2000 deep, `super`, class
    variables, the metaclass loop, `perform:`, dictionaries, `become:`.
    They run plainly, under ASan/UBSan, collecting every 50 allocations
    with the memory verified each time, and in a heap so small that it
    fills 24 times. Six errors (`doesNotUnderstand:`, `cannotReturn:`,
    `mustBeBoolean`, SmallInteger overflow, a bad index, a block's
    argument count) must each stop the machine with its message.
    `--trace` prints every send.
  - Found on the way: the special objects were not a root; `blockCopy:`
    had no method to hold its primitive; and printing the smallest
    SmallInteger negated it, which overflowed.
  - **Not yet:** LargeIntegers, Floats and Fractions (the primitives fail
    and say so), processes, and the debugger: an error stops the machine.
- **M3 — done (2026-11-26).** The compiler in Smalltalk, and LargeIntegers:
  - `st/kernel/Compiler.st`: Scanner, Parser, parse nodes (Variable,
    Literal, Assignment, Message, Cascade, Block, Return, Method) and
    Compiler, which makes CompiledMethods with `newMethod:header:`. It
    follows `tools/stc.py` step for step: the same literal frame, in the
    same order and with the same sharing, the same jumps, the same frame
    size.
  - **It compiles itself.** At boot, `Compiler recompileAll` compiles
    every method in the image again from its source, checks each against
    the method `stc.py` made (header, literals, bytecodes), and installs
    it; from then on the image runs on its own compiler's code, that
    compiler included. All 496 methods of the kernel are the same, byte
    for byte. A deliberately changed compiler is caught (72 methods
    differ when every method gets one more `return self`).
  - `Behavior>>compile:` compiles and installs a method and keeps its
    source; `Compiler evaluate:` runs a string of statements.
  - The methods' sources are in the image: each class keeps them in a
    Dictionary, in the slot the book gives to its organization, until
    there is a sources file.
  - `SymbolTable` is an Array of Symbols placed by `stringHash`, which
    `stc.py` computes the same way; `String>>asSymbol` interns through it.
  - **LargePositiveInteger and LargeNegativeInteger**, bytes of magnitude,
    with their arithmetic in Smalltalk in Integer, which every SmallInteger
    method falls back on when its primitive fails, as in the book:
    `+ - * quo: rem: // \\ / < = bitShift:`, printing, and normalising back
    to SmallIntegers. `100 factorial` works. The bootstrap compiler writes
    large literals too.
  - OrderedCollection; MethodDictionary `at:put:`, growing with `become:`.
  - Boot takes some 24 million bytecodes: 0.8 s natively, 0.9 s in the
    browser, spread over some 50 frames.
  - **Tests:** `TestRunner` first recompiles everything and checks it,
    then evaluates every case twice, as compiled by `stc.py` and from its
    source by `Compiler evaluate:` (191 cases, 382 evaluations), now with
    LargeIntegers in both directions and the compiler itself (scanning,
    parsing, `compile:` on both sides, a changed method seen through
    `super`, sources kept).
  - Found on the way: a stateful test that a second evaluation counted
    on; SmallInteger `rem:` falling into the long division that relies on
    it; and `stringHash` overflowing a SmallInteger.
  - **Not yet:** Floats and Fractions; the compiler reports errors by
    stopping the machine.
- **M4 — done (2026-11-26).** Graphics in Smalltalk:
  - `st/graphics/Graphics.st`: Rectangle, Bitmap, Form (with halftones and
    the combination rules by name), BitBlt over the book's fields, Pen
    (lines by Bresenham's steps, any nib), Cursor, DisplayScreen,
    StrikeFont and InputSensor.
  - Primitives by the book's numbers: `mousePoint` 90, `copyBits` 96,
    `beCursor` 101, `beDisplay` 102; and our own: the screen's extent 130,
    the mouse buttons 131 (red 4, yellow 2, blue 1, as in the book), the
    next key typed 132, the clock 133, and `System yield` 134, which ends
    the frame so that a loop waiting for the mouse costs nothing.
  - The machine shows whichever Form Smalltalk made the Display with
    `beDisplay`, at 640 by 480, scaled up by a whole number in the page;
    the cursor is a 16 by 16 Form drawn over it, as on the Alto.
    `vm/screen.c` holds the Display, the cursor and the input queue;
    `vm/demo.c` is gone.
  - The font is Lantern's 5x9 (fonts/5x9.txt), made into a StrikeFont by
    `tools/mkfont.py`: 95 glyphs in cells of 6 by 11, in one strip.
  - `st/graphics/Desktop.st`, the world until M5: a gray desktop with
    three windows, the Transcript (HostTranscript now keeps its lines), the
    font and a BitBlt drawing; the red button brings a window to the front
    and drags it by its title bar. Without a screen (natively) the start
    ends after the compiler's check, as before.
  - **Tests:** 27 more expressions on Forms, BitBlt, pens, the font and
    rectangles, natively, with no screen (218 in all, each through both
    compilers); `tests/shot.c` boots the machine with a screen, waits for
    the desktop, drags the Transcript window by its title bar with the
    mouse, a frame at a time, checks where it went and writes the picture
    (`docs/desktop.png`).
  - **Not yet:** the keyboard is read (`Sensor keyboard`) but nothing
    edits text yet; menus, scrolling and MVC are M5.
- **M5a — done (2026-11-26).** MVC, windows, menus, a Workspace:
  - `st/mvc/MVC.st`: StringHolder; View, StandardSystemView (a window
    with a label bar: white on black, with the Star's stripes) and
    TextView; Controller, StandardSystemController, TextController and
    ScreenController; PopUpMenu; ControlManager, the global
    `ScheduledControllers`.
  - The red button selects and drags a window by its label; the yellow
    button's menu in text: do it, print it, cut, copy, paste, accept,
    cancel; the blue button's menu on a window: move, under, close; on the
    gray background: open workspace, open transcript, restore display.
    Option-click is the yellow button and Control-click the blue, for
    trackpads; Ctrl-D does it and Ctrl-P prints it.
  - The text editor: a caret and a selection, typing, backspace, line
    feeds, wrapping at the view's width, scrolling to the caret.
  - The Transcript is a window on `Transcript`, a model whose dependents
    are told when it changes (`changed:`/`update:`, kept in
    `DependentsFields`, as in the book).
  - **Errors no longer stop the machine** when there are windows: the
    Transcript says what happened and where (the six innermost methods,
    `Class(Superclass)>>selector`), and the ControlManager abandons what
    was being done, by a non-local return from the block it ran it in.
    Without windows (natively) an error still stops the machine.
  - `st/graphics/Desktop.st`, the stand-in of M4, is gone.
  - **Tests:** 11 more expressions (229, each through both compilers);
    `tests/shot.c` now drags the Transcript, clicks into the Workspace,
    types an expression and does it with Ctrl-D, makes an error and sees
    the windows go on, uses the yellow button's menu, and prints a value
    into the text.
  - Found on the way: the text editor's lazily taken text, whose taking
    computed the lines in the middle of computing them.
- **The page (2026-11-26).** The screen is the window divided by a zoom
  of whole device pixels, 2 CSS pixels by default, as in Lantern;
  Cmd/Ctrl + - 0 change it, and it is remembered. The VM is told the new
  size (`vm_resize`), and the ControlManager, seeing `DisplayScreen
  screenExtent` differ from the Display's, makes a new Display and keeps
  every window's label on it; the opening windows shrink to fit a screen
  smaller than 640 by 480. A start screen (a balloon of our own drawing,
  black on white) covers the canvas while the compiler compiles the
  image: `System progress:of:` (primitive 135) tells the page how far it
  has come, and the start screen fades when Smalltalk makes its Display.
  Meanwhile the cursor is `Cursor wait`, the hourglass, as in Smalltalk-80
  during long work; `Cursor showWhile:` and `Cursor current` came with it.
- **M5b — done (2026-11-26).** The tools. **The `smalltalk` edition.**
  - `st/mvc/Tools.st`: the **System Browser**, with the four panes of
    Smalltalk-80 (categories, classes, protocols, methods; a menu for the
    class side) and the text of the method, or the class's definition,
    below; accept compiles into the chosen protocol. The **Inspector**,
    on the fields of any object, named and indexed; accept stores the
    value of the text in the field. The **Debugger**, which replaces the
    error report.
  - The debugger, without processes: an error opens it *on top of* the
    methods that were running, in a control loop of its own
    (`ScheduledControllers runUntil:`), so that the stack is alive and can
    be looked at. Its panes: the frames (`Class(Superclass)>>selector`,
    starting past `doesNotUnderstand:`), the source of the chosen one, and
    its variables (self, the receiver's fields, the temporaries by the
    names the compiler gave them) with the value of the one chosen. Its
    menu: proceed (the method that raised the error answers nil, and the
    work goes on), abandon (back to the windows), inspect receiver,
    inspect field. Accept in it compiles the method again. Errors inside
    a debugger open another, up to four deep.
  - Pluggable views: `ListView on:list:selected:changeSelected:menu:` and
    `TextView on:aspect:change:`; windows of several panes
    (`addSubView:in:`, in hundredths); the mouse wheel scrolls lists and
    text (as the characters 30 and 31).
  - Code is evaluated with self bound to the model's object, the doIt not
    installed anywhere: `Compiler evaluate:for:` and primitive 136,
    `executeMethod:`. The text menu has inspect it. Syntax errors are
    reported in the Transcript (`Compiler failWith:during:`).
  - The image keeps each method's protocol (from `methodsFor:`) in its
    class's ClassOrganizer, with its source, and the classes' categories
    in `SystemOrganization`.
  - **Tests:** 16 more expressions on the tools as models, without
    windows (245); `tests/shot.c` now raises an error and sees the
    debugger open, proceeds, raises another and abandons, and opens the
    System Browser from the background's menu and clicks down to a
    method (`docs/debugger.png`, `docs/browser.png`).
  - Then (2026-11-26):
    - **Classes made at run time.** `subclass:instanceVariableNames:
      classVariableNames:category:` and its variable, byte and word
      kinds (with or without `poolDictionaries:`) make a Metaclass and
      its Class, put them in `Smalltalk` and `SystemOrganization`, and
      change the category and class variables of a class that exists, but
      not its shape. The Browser shows a definition to fill in when a
      category is chosen and no class, and accepting it makes the class.
    - **The debugger shows where each frame stands**: parse nodes keep
      where they are in the source, the compiler keeps, for every send,
      the bytecode after it and the source of the message, and the
      debugger compiles the frame's method again, looks up its
      instruction pointer and selects that message. (The bytecodes are
      the same as before: the check against `stc.py` still holds.)
    - **restart** (primitive 137): the frames above the chosen one are
      given up, and its method begins again, its arguments kept.
    - **step** and **send** (primitive 138): the interpreter is told to
      stop when the chosen frame is about to send its next message (step;
      if it returns first, its sender's next), or at the beginning of the
      next method activated from there (send). It stops by sending
      `stepped:` to the Debugger class, on top of that frame, as if the
      frame had sent it, and throws away the answer; a debugger opens
      there, labelled Step.
    - **Tabs** go to the next tab stop, every fourth column, in text;
      the caret, the selection and the mouse follow the columns.
    - Found on the way: a closed window's panes went on taking the mouse
      while it stayed where they had been, so that a debugger's loop did
      not give back control until the mouse moved.
    - **Tests:** 268 expressions (restart from the method and from a
      block in it, a step and a send with where they stopped, classes and
      subclasses made at run time, tab columns); the screen test steps
      from the first debugger into a second (`docs/step.png`).
  - **Not yet:** changing the shape of a class with instances; processes.
- **M6 — done (2026-11-26).** Snapshots:
  - `Smalltalk snapshot` (primitive 97, as in the book) collects and
    compacts, then saves the object table and the heap as they are
    (`vm/snapshot.c`): pointers are indices, so it is a copy, with the
    active context's stack answering true. It answers false when saved,
    true when resumed, nil where the host keeps none. Resumed, Smalltalk
    makes a Display to fit the screen, shows the cursor and redraws the
    windows, which are where they were, with what was in them.
  - A header guards it: a fingerprint of the image the machine started
    from and of the VM's sizes (a snapshot of another image or build is
    refused), and a checksum of the table and heap; the memory is also
    verified as it comes back. A snapshot refused, the machine starts
    afresh from its image, and says why.
  - The page keeps the snapshot in IndexedDB. It saves when the user has
    done something and then left the machine alone for 2.5 seconds; the
    background menu has save and forget saved image; `?fresh` in the
    address starts afresh without forgetting. The start screen says it is
    resuming, and does not wait for the compiler. Natively,
    `--snapshot FILE`.
  - **Tests:** `make test` saves a snapshot of an image that has made a
    class, a method and a global, resumes it (collecting every 50
    allocations, verifying the memory each time) and finds them; refuses
    a damaged one, a truncated one, and one of another image. In the
    browser: saved after a doIt, refused after a rebuild, and after a
    reload `Smalltalk at: #Hello` was still 42.
  - Found on the way, in the browser: do it, with no selection, did the
    line as wrapped on the screen, not the whole line.

- **The windows, tried by hand (2026-11-26).** In the browser, a drag
  could be lost, or the window jump: Smalltalk read the mouse's buttons
  once a frame, so a press and its release between two frames were never
  seen, and a drag began from wherever the mouse was when it was noticed.
  Lantern queues its events, and Smalltalk-80 read its input as a stream
  of events too; now the VM queues the mouse's events and the Sensor
  takes them a step a frame (moves up to the next change of the buttons,
  or that change alone), so that every press and release is seen, in
  order, where it happened. Also: a window behind others is drawn again
  when what it shows changes, and the windows in front of it after it
  (it was left stale); a pane's border is the window's own inner line,
  not a second line beside it; a Workspace opens at the top of its text.
  `tests/shot.c` drags a window with the press, the moves and the release
  all between two frames. And: a window's controllers take the mouse only
  while it is in front, so that a window opened by a doIt (an Inspector)
  is not drawn over by the Workspace it came from, whose text, edited
  while behind, is drawn behind; new windows are moved to be wholly on
  the screen. The screen test opens an Inspector so.
- **M7 — done (2026-11-26).** Processes, as in the Blue Book:
  - `st/kernel/Processes.st`: Link, LinkedList, Process, Semaphore,
    ProcessorScheduler (eight priorities, as Smalltalk-80 named them),
    and the global `Processor`, made with the first image, whose active
    process runs the start. `fork`, `forkAt:`, `newProcess`, `resume`,
    `suspend`, `terminate`, `Processor yield` (the book's way: a new
    process signals a Semaphore this one waits on), `Semaphore
    critical:`, `Delay` and `SharedQueue`.
  - In the VM (`vm/interp.c`): primitives 85 signal, 86 wait, 87 resume
    and 88 suspend, with the book's rule that a process of higher
    priority, made ready, runs at once; 142 ends the active process.
  - `System yield` waits on a Semaphore the machine signals at the start
    of every slice (every frame, in the browser; primitive 141 registers
    it): the windows wait for the next frame there, and meanwhile the
    processes of lower priority run. When every process waits, the
    machine waits for the next slice; when no slice could wake one, it
    says so (`every process is waiting, and nothing will wake one`).
    Natively the clock is real time, for `Delay`.
  - The debugger: an error in a process other than the one that runs the
    windows stops that process and has the windows open a debugger on it
    (`docs/process.png`), as in Smalltalk-80: proceed resumes it, abandon
    ends it, step and send resume it with the trap set, restart sets its
    method to begin again (primitive 140). An error in the windows' own
    process keeps the debugger's loop of its own, as before.
  - **Tests:** 16 more expressions (286): ordering of fork and wait,
    priorities that preempt and that wait, `Processor yield`, excess
    signals, `critical:`, a SharedQueue each way, a Delay, terminate, the
    state of processes; the deadlock reported. The screen test runs a
    process that ticks in the Transcript while the windows take keys, and
    an error in a background process whose debugger proceeds it to its
    end. In the browser too: ticks in the Transcript behind, while typing
    in the Workspace.
  - **Not yet:** input as a Semaphore signalled by the machine (the
    Sensor still takes the mouse a frame at a time); a doIt's source, in
    the debugger, is the last doIt's.
- **M8 — done (2026-11-26).** Smalltalk-80 as it looked and worked:
  - **A proportional font**, made from Lantern's 5x9 by `tools/mkfont.py`:
    each glyph cut to the columns it inks, with a column of space, in a
    strip with the Blue Book's `xTable`; a **bold** face made in Smalltalk
    as Smalltalk-80 made its bold faces. Text is laid out in pixels: it
    wraps at the view's width, tabs go to stops every 24 pixels, and the
    caret and the mouse follow.
  - **Windows** with a **label tab** at the top left, reversed for the
    window in front; **scroll bars** to the left of a text or a list while
    the mouse is in it (a page back or on, or drag the marker); the blue
    menu's **move, frame** (draw a new size; the panes keep their parts),
    **collapse / expand**, under, close.
  - **The editor** (ParagraphEditor's): double-click selects a word, or
    what is between brackets or quotes; **undo** (a run of typing is one
    change) and **again**; the arrow keys; the yellow menu in
    Smalltalk-80's order: again, undo, copy, cut, paste, do it, print it,
    inspect it, accept, cancel.
  - **Tools**: the Browser's methods have **senders, implementors** (a
    MessageSet of methods with their source) and **remove**, its classes
    **references**, its protocols **add protocol**; a **notifier** before
    the debugger (proceed, debug, abandon); a **Prompter** (FillInTheBlank)
    and a confirmer (a menu with a question above it).
  - **The System Workspace**, open at the start: what to try, and how;
    and **docs/GUIDE.md**, the first hour.
  - Menus open with the mouse just above their first item: held and let
    go on an item, as in Smalltalk-80, or clicked, and they stay until a
    second click chooses (for trackpads). Text wraps at spaces. While the
    start screen shows, the page runs the machine in timed slices besides
    the frames, so that the start is quick where frames are few.
  - **Tests:** 309 expressions (widths of the font, laid-out text, words
    and brackets, undo and again, the caret, panes kept in their parts
    on a new frame, collapsing, finding senders and implementors, removing
    a method); the screen test goes through the notifier into the
    debugger. Found on the way: a scroll bar put back what had been under
    it after its window closed; a list kept dragging the selection back
    into sight when scrolled.
- **The ABC80's font.** The characters of the Luxor ABC80's ROM (1978,
  teletext's 5x7, with descenders for g, j, p, q, y and the comma), from
  the ABC80 emulators, made into fonts/abc80.txt by tools/abc80font.py
  and proportional by tools/mkfont.py as before. The ABC80's ASCII is
  Swedish: its @ [ \ ] ^ ` { | } ~ and $ are É Ä Ö Å Ü é ä ö å ü and ¤,
  so those eleven are Lantern's. Found on the way: the test of a damaged
  snapshot wrote an X where there was one already; it flips the byte now.
- **Fractions and Floats.** The Blue Book's generalities and
  `retry:coercing:`: SmallInteger 20, LargeInteger 40, Fraction 60, Float
  80, the less general made like the more. Integer>>/ answers a reduced
  Fraction when it is not exact. Float is an IEEE double in four words,
  with the primitives 40–54 (SmallInteger arguments taken as they are);
  literals (`3.5`, `1.5e3`, `2.5e-7`) in both compilers, read as the
  nearest Float exactly (with LargeIntegers in Smalltalk, `float()` in
  stc, the same bits); printing the shortest decimal that reads back
  (Steele and White, free-format); `sqrt` correctly rounded, by the
  integer root of the mantissa. `raisedTo:` squares, so `bitShift:` on
  LargeIntegers is one multiplication. **Tests:** 60 expressions more,
  and `1 / 0`, `1.5 / 0` stop with division by zero.
- **Files.** A flat directory of named Strings, kept by the host: in
  the browser in IndexedDB (a store beside the snapshot's, apart from
  it), natively in the directory given by `--files`. One entry point,
  `host_file`, and primitives 150–155: names, read, write, delete,
  rename, export. Streams (ReadStream, WriteStream, ReadWriteStream) and
  the chunk format; `Disk` (a FileDirectory), FileStream, `fileIn`,
  `methodsFor:` and ClassCategoryReader, `fileOut` of a class or a
  category; a **File List** (open file list, on the gray); files dropped
  on the page are added, export downloads one. **Tests:** a files test
  on a directory (written, listed, renamed, removed, a FileStream, chunks
  with their marks doubled, a class filed in from text, out, and in
  again), and 7 expressions on Streams. The test in a small heap needs
  250,000 words now.
- **A clock.** An analog clock in a window of its own, opened at the
  start at the top right and from the gray's menu: sixty marks, the
  hours longer, three hands; a process at userBackgroundPriority draws
  it again when the second changes, while its window is open, behind
  the windows in front as the Transcript is drawn. **Time** (hours,
  minutes, seconds; `Time now`), from primitive 156, the local time of
  day that the host sets before each frame (`vm_set_time`); the screen
  test fixes it at 10:08:30. As Lantern's clock, with the time of day
  instead of the time since the start.
- **The page's controls.** Outside the machine, in the bottom right
  corner when the mouse comes near: pixels 1× to 4× (page pixels to a
  pixel of the machine) and full screen, with the screen's size; the
  status line moves above it.
- **S1a — the Star desktop.** **The `star` edition**: the same machine
  and image, started by `star.html` (or `?star`), which `System edition`
  (primitive 157, set by the host with `vm_set_edition`) tells
  `System startUp`; each edition saves its own image, and they share the
  files. `st/star/Star.st`: StarManager, a ControlManager whose
  background is the desktop (the windows, the browser and the debugger
  work over it as before; the yellow or blue button on the desktop gives
  the Smalltalk-80 menu); StarDesktop with DesktopIcons of StarDocuments,
  StarFolders, the in- and out-baskets and a StarPrinter, in icons of our
  own drawing; a message line at the top; the Star's keys down the left
  (OPEN, PROPS, MOVE, COPY, DELETE, AGAIN, UNDO, STOP), clickable, and
  on F1 to F8 (128 to 135 to the machine), with Return, Backspace and
  Escape. Select, then a key: MOVE and COPY ask where, and go into a
  folder or basket, to the printer, or to a place on the desktop; DELETE
  and UNDO; AGAIN repeats the last command on the new selection; OPEN
  opens a document as editable text and a folder as a list (open, to
  the desktop); PROPS renames (the sheet came in S1b). No wastebasket:
  the Star had none (DELETE deletes). **Tests:** a screen test of the
  Star edition (select, DELETE, UNDO, MOVE into a folder and UNDO, COPY,
  MOVE to the printer, OPEN from the keys), into build/star.png.
- **S1b — windows and property sheets.** **StarWindows**: windows on
  Star things do not overlap, as Star 1's did not, but share the right of
  the screen one above another (at most three; a fourth closes the
  oldest), and cannot be moved or framed. The header holds the name and
  the commands in boxes (a document: Again, Undo, Props, Close; a folder:
  Open, Props, Undo, Close); the blue button gives the same. **Focus**:
  the window last used has its header reversed, and the keys on the
  left, F1 to F8 and what is typed go to it, until the desktop is
  clicked. A thing whose window is open is shown gray on the desktop; OPEN
  on it again gives its window the focus. **Documents** keep their text
  as it is typed (no accept); AGAIN, UNDO and DELETE work on the text.
  **Folders**: choose a line, then OPEN, PROPS, DELETE (UNDO and AGAIN
  too), or MOVE and COPY it out onto the desktop (a MOVE then asks where,
  as on the desktop); with a MOVE or COPY waiting, a click in a folder's
  window puts the thing in it. **Property sheets** (StarPropertySheet,
  in a StarWindow): a row a property, a box to type in, boxes to choose
  from, or what it is; Done (or Return), Apply, Cancel (or Escape);
  UNDO puts the old values back. Documents have Name, Font (Regular,
  Bold, as shown in their window) and Size; folders and baskets Name,
  Order (as filed, by name) and Holds; the printer Name, Paper and
  Printed. **Tests:** the Star screen test goes on: DELETE in a folder
  and UNDO from the key on the left, typing and UNDO in a document, a
  property sheet that renames by typing and Return, and UNDO of it.
- **S2a — documents.** **Faces**: `StrikeFont emphasis:` derives from
  the ABC80 font, as Smalltalk-80 derived its faces, bold (as before),
  italic (each row moved right a pixel for every four above the bottom)
  and large (each pixel two by two), and their sums; underline is drawn.
  **StarText** (`st/star/Text.st`): a String and a look for each
  character (1 bold, 2 italic, 4 large, 8 underlined); a paragraph's
  alignment (left, centred, right, justified) is kept in the look of the
  line feed that ends it, as Bravo and Word kept it in the paragraph
  mark; every StarText ends with one. **The editor**
  (StarDocumentView, StarDocumentController): the document as pages of
  336 by 432 with margins of 24, on a gray ground with a shadow, laid
  out as it would print (words wrapped in their faces, lines as high as
  their largest character, a line that does not fit at a page's foot
  begins the next page, justified lines widened at their spaces); the
  caret and the selection with the mouse (a double click selects a
  word), typing in the look of the character before the caret, Return
  a new paragraph aligned as the last, the arrows, scrolling and its
  bar, copy, cut and paste with the looks, and the yellow menu. AGAIN
  does the last typing, looks, DELETE or paste again at the selection;
  UNDO takes back the last change (a run of typing is one), and again
  puts it back. **PROPS** in a document's window opens the sheet of the
  looks of the text selected (Bold, Italic, Underline, Size, Paragraph),
  or with none, of what is typed next; Done changes them at once, one
  thing to undo, and the window has the focus again. The document's own
  sheet (Name, Size) is PROPS on its icon. The Welcome document is
  written in its looks. **Tests:** the Star test types into Notes,
  selects all, makes it bold from the sheet, UNDOes and AGAINs it.
- **S2b — the printer.** As PARC printed on its laser printers (Gary
  Starkweather's, from the early 1970s; the Dover at about a page a
  second): MOVE or COPY a document to the printer, and a copy of it as
  it is waits in the printer's queue; a process at
  userBackgroundPriority lays each one out as on the screen, draws each
  page into a Form as it would be on paper (no selection, no ground),
  and puts it in the tray, a page a second (the printer's sheet has
  Pace: a page a second, or at once). The printer says what it is doing
  on the message line, by posting it to the desktop, which shows it when
  the windows next look (only their process draws). OPEN on the printer:
  a window of what waits and of the tray; choose a page, then Open (a
  window with the page on a gray ground, scrolled with the wheel),
  Export (the page as a PBM among the files, and from the browser as a
  .png download: the host turns a .pbm into one) or Print (on the
  computer's own printer: primitive 158, FILE_PRINT, which the browser
  does with its print dialog on the page alone, a page to the sheet);
  DELETE takes a page out of the tray. `Form asPBM`, `Disk print:`.
  **Tests:** the Star test prints Welcome, opens the printer and its
  first page, exports it, and checks the image: 336 by 432, with ink.
- **The calculator.** As the Star had one on its desktop: a
  StarCalculator, an icon of our drawing; OPEN gives a window with a
  display in large figures and keys (C, +/-, back, / * - +, the digits,
  the point, =), clicked or typed (Return is =, Backspace takes back a
  digit, Escape or c clears). Its numbers are Balloon's, exact: what is
  typed is an Integer over a power of ten, so 1 / 3 * 3 is 1; a result
  shows as the shortest decimal Float, or with Results: Fraction on its
  sheet, as 1/3. = says the result on the message line. **Tests:** the
  Star test types 1/3*3=, 2/3= and 1.5+2.25=.
- **Saving, seldom.** A snapshot is the whole memory, collected and
  copied out: saving it at every pause interrupted the work, and the
  mouse only moving over the active window counted as something done.
  Now the VM counts buttons pressed and keys typed (`Sensor eventCount`,
  primitive 159), and the windows save when that count has changed and
  then stayed for five seconds, and not within thirty seconds of the last
  save; and at once when the host asks (`System saveRequested`,
  primitive 160, `vm_request_save`), as the browser does when the page is
  hidden or closed, running a few slices there and then since no more
  frames will come. Control loops ask too, so a mouse resting in a
  window does not keep it from saving. **Tests:** the screen test moves
  the mouse about for ten seconds (no save), types a key (saved after
  five seconds, not before), types again (not saved within thirty), and
  asks (saved).
- **S2c — frames.** A **StarFrame** is a picture in the text, a Form
  of 120 by 80, 200 by 120 or 288 by 180, anchored by a character of
  value 1 whose look is 256 times its place among the text's frames. It
  is laid out as one large character, sitting on the line's baseline:
  it moves with the text, is centred with its paragraph, goes to the
  next page if it does not fit, and prints with the page. Copying the
  text copies its frames, so UNDO (which keeps a copy) takes back
  drawing too. **New frame** is on a document's yellow menu (AGAIN makes
  another). Click a frame to select it, again to draw in it (a thick
  border shows it): the red button draws with its tool, a pen, a line, a
  box or an eraser; DELETE clears it; Escape or a click outside stops.
  PROPS on a frame gives its sheet: Tool, Size (the picture kept from
  its top left), Border. The Welcome document has a frame: a drawing of
  a workstation. **Tests:** the Star test makes a frame in Notes, draws
  a stroke in it, changes its tool from the sheet, and UNDOes that.
- **S3a — fields with formulas: VERK in Star.** After VERK, the ABC
  802's work processor (text and calculation in one, after Jef
  Raskin's Canon Cat): a **StarField** in a document is anchored as a
  frame is, with a name, a formula and a format (as ######.##: places,
  and places after the point), and shows its value, right-aligned in
  the format's width so that the paragraph does not break again when it
  changes; on the screen between brackets, which do not print. A
  formula is a Smalltalk expression in which the names of the
  document's other fields are their values: compiled once as a block of
  the names it uses, and run with `ifError:` (new: `BlockContext
  ifError:`, the global ErrorBlock, which `Object>>error:` hands the
  error to), so a division by zero or a message not understood is an
  error in the field, `?`, with what is wrong on its sheet. The fields
  are worked out at each layout, as they are needed, so in the order
  they depend on each other; a field that needs itself, round about, is
  an error. A field with no formula shows another of its name. **New
  field** on a document's yellow menu puts one in and opens its sheet;
  click a field to select it, again (or PROPS) for its sheet: Name,
  Formula, Format, and its Value or error. **The Quote** on the desktop
  is VERK's OFFERT.VRK: lamps, price, discount, net, VAT and total.
  **Tests:** eval.txt works out the Quote, a field that needs itself, a
  division by zero, a format, an overflow (stars) and a syntax error,
  and `ifError:`; the Star test opens the Quote, opens the price's sheet
  and changes its formula.
- **Scroll bars after a frame.** A scroll bar keeps what is under it, to
  put back when the mouse leaves; when the window was framed again (or
  the screen drawn again under it, as by the clock), it put back a strip
  of the old screen. The ControlManager now counts its drawings of the
  screen beyond the front window (restore, redisplay:); a bar that sees
  the count changed forgets what it kept and shows itself again where
  its view now is. **Tests:** the screen test frames the System
  Workspace, larger and back, with its bar showing, and compares the
  screen with one drawn afresh.
- **Menus in front; the right button.** A menu held open while a
  process drew in the background (the clock, and the windows in front
  of it) was drawn over; now the ControlManager holds such drawing while
  a menu is up (`holdDrawing`, `resumeDrawing`), and draws the screen
  again once it has gone if anything was held. The right button is
  yellow, as in Squeak (the selection's menu, the one most used), and the
  middle blue; on a Mac, Control-click is the right button and
  Option-click the middle; the page's panel can swap yellow and blue,
  and keeps the choice. **Tests:** the screen test holds the gray's menu
  open over the clock while ten seconds go by: nothing under it
  changes, and the clock shows the new time after.
- **S3b — record files.** (`st/star/Records.st`) A **StarRecordFile**:
  the names of its fields, and records, each an Array of Strings, a
  value as it was typed; where a number is wanted, one that reads as a
  number is that number, exactly. OPEN gives a **table** (the field
  names in bold over a line, a row a record, numbers to the right, the
  chosen row reversed, scrolled with the wheel); click a row to choose
  it, again (or OPEN, PROPS) for the **record's sheet**, a row a field.
  With none chosen, PROPS is the **file's sheet**: Name, Fields (names
  separated by commas; the records keep their values by place), Sort
  (a choice of the fields), Select (a condition in Smalltalk, the field
  names the record's values: `lamps * price > 15000`, compiled as a
  field's formula is, its errors kept), and how many it shows; one
  thing for UNDO, records and all. **New** makes a record and opens its
  sheet; DELETE deletes the chosen one (UNDO, AGAIN); **Select** makes
  the records shown a record file of their own. **Merge**: COPY or MOVE
  a document to a record file, and it is filled in from each record
  shown, its fields named as the file's taking the record's values as
  literals, its formulas working out the rest; the documents, named by
  the first field, come in a folder by the file (the document goes back
  where it was, as at the printer: `keepsWhatItReceives`). The
  **printer** takes a folder, and prints each document in it. The
  desktop has **Customers** (customer, city, lamps, price), and the
  Quote has customer and city fields. Names in formulas are now found
  outside strings, comments, symbols and characters. **Tests:**
  eval.txt reads values, sorts, selects, finds a condition's error, and
  merges the Quote with a record; the Star test opens Customers, COPYs
  the Quote to it, and MOVEs the folder of quotes to the printer.
- **S4a — paintings.** (`st/star/Paint.st`) A **StarPainting** is a
  Form as wide as a page's text, 288 by 200, so that it goes into a
  document as a frame, and to the printer, as it is. Its window: the
  tools at the left, three to a row, and eight patterns below them
  (black, three grays, white, stripes, bars, slant); the red button
  paints with the tool in the pattern: the pencil (black, or white where
  it begins on black), the brush, the spray, the eraser, the line, the
  box and the filled box, the oval and the filled oval (an ellipse by
  rows and columns, its half-widths by an integer square root: a Float's
  is exact in Balloon, and was a thousand times slower), the fill (a
  span at a time, from a copy of the picture and a mask of what is
  done), and text (click, then type; Backspace and Return). Lines,
  boxes and ovals show their outline reversed while dragged. UNDO takes
  back the last stroke; DELETE or Clear clears it; PROPS chooses the
  tool and the pattern too. COPY or MOVE a painting to a **document**,
  and a copy of it is a frame in a paragraph of its own at the end (the
  painting goes back where it was); to the **printer**, and it prints
  on a page. The desktop has a **Sketch**. Our own tools, icons and
  patterns. **Tests:** the Star test opens the Sketch, chooses the
  filled box and black, paints, checks the pixels, UNDOes, and copies it
  into Notes.
- **S4b — card stacks.** (`st/star/Cards.st`) After the hypertext of
  the time: NoteCards (Xerox PARC, 1984), cards and the links between
  them with a browser of the whole, and the stacks of cards with buttons
  that came after. A **StarCardStack** holds **StarCards**, each a
  document (the same editor, looks, fields, frames and paintings). A
  **StarButton** is anchored in a card's text as a frame is, a word in a
  box with a shadow; pressed, it goes to the card it names, or runs its
  script, Smalltalk in which `stack` and `card` are bound (compiled as a
  field's formula is, its errors said). The window shows one card, its
  header `<`, `>`, New card, Map, Edit; in **Edit**, a click selects a
  button and the next opens its sheet (Name, Go to, Script), and **new
  button** is on the yellow menu of any document; else a click presses
  it. PROPS with nothing selected is the card's sheet (its name). **Map**
  is a window listing each card and the cards its buttons go to;
  choosing one goes there. The desktop has **History**: the Alto,
  Smalltalk-80, the Star and Balloon, linked. Also: `Object>>copy`
  (`shallowCopy`, by the fields), which COPY of a thing needed and did
  not have. **Tests:** the Star test opens History, goes on with `>`,
  presses a button, opens the map and chooses a card in it, and turns
  Edit on.
- **The tutorial.** [docs/TUTORIAL.md](docs/TUTORIAL.md): evaluating,
  Smalltalk in five minutes, a class of your own in the browser, the
  debugger, a window (MVC), graphics, processes, filing out and in, a
  new kind of thing on the Star desktop (a note, with its icon, sheet
  and window), and where Smalltalk is taken in the Star (formulas,
  conditions, scripts). Its examples are in `docs/tutorial/` as files
  to drop on the page and file in. **Tests:** they are compiled with the
  kernel and run (TutorialTest), so the tutorial says what Balloon does.
- **Later.** The Star's graphics editor, or something of the period
  that is not from PARC at all, as a further layer.
