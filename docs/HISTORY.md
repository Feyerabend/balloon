# Balloon, Smalltalk-80 and the Star

A historical and technical reference: what Smalltalk-80 and the Xerox Star
were, how they worked, and how each part of this project lines up with them,
where it follows them, where it differs, and why.

> **On accuracy.** This chapter was written from memory in November 2026 and
> has not yet been checked line by line against the sources listed under
> [References](#references). Figures that are likely right but unverified
> are marked *approx.*; dates or names in doubt are marked *unconfirmed*.
> For anything you quote, go to the sources.

---

## 1. The name

The August 1981 issue of **Byte** was given over to Smalltalk-80. Its cover,
painted by Robert Tinney, shows a hot-air balloon labelled *Smalltalk*
rising from a small island with an ivory tower, out over the sea. The
island was PARC, where Smalltalk had been kept for ten years, and the issue
was its first public description: the language leaving the lab for the rest
of the world. The balloon became Smalltalk's unofficial emblem.

This project is that balloon, once more, leaving for a browser tab.

---

## 2. History in brief

| When | What |
|---|---|
| 1970 | Xerox founds the **Palo Alto Research Center** (PARC). Its Computer Science Laboratory and Systems Science Laboratory set out to build the "office of the future". |
| 1972 | Alan **Kay**'s paper *A Personal Computer for Children of All Ages* describes the **Dynabook**, a notebook-sized computer for anyone. Smalltalk is meant to be its language. |
| 1972 | **Smalltalk-72**: Kay's design, Dan **Ingalls**'s first implementation, on the Nova. Objects receive messages and parse them themselves; no classes in the later sense. |
| 1973 | The **Alto** (Chuck Thacker, Butler Lampson and others): a personal computer with a bit-mapped portrait display of 606x808, a mouse, a microcoded processor, and **Ethernet** (Bob Metcalfe, 1973). Some 2,000 are built and used inside Xerox and at universities (*approx.*). |
| 1974–75 | On the Alto: **Bravo**, the first WYSIWYG editor (Lampson, Charles Simonyi); **Gypsy**, its modeless successor (Larry Tesler, Tim Mott); the laser printer. Ingalls invents **BitBlt**, one operation that draws all text and graphics, with Diana Merry (*approx.* 1975). |
| 1976 | **Smalltalk-76** (Ingalls): classes and inheritance, a compiler to **bytecodes**, the syntax that Smalltalk-80 keeps, and the first browser of classes and methods. Overlapping windows and pop-up menus come from this environment. |
| 1978 | **Smalltalk-78** runs on the **NoteTaker**, a portable machine with an Intel 8086: Smalltalk on a commercial processor for the first time. |
| 1978–79 | Trygve **Reenskaug**, visiting from Norway, describes **Model-View-Controller** while working on Smalltalk-76 tools. MVC becomes the structure of Smalltalk-80's user interface. |
| December 1979 | Steve **Jobs** and a team from Apple see the Alto and Smalltalk. The Lisa and the Macintosh follow. |
| 1980 | **Smalltalk-80** is completed by the Learning Research Group under Adele **Goldberg**. Version 1 goes to four companies to implement and review: **Apple, DEC, Hewlett-Packard and Tektronix**. |
| April 1981 | The **Xerox 8010 Information System**, the **Star**, is announced: a desktop of icons for documents and folders, property sheets, WYSIWYG documents with graphics, Ethernet, file and print servers. It is written in **Mesa**, not Smalltalk, and runs on the **Dandelion**. A workstation costs about $16,000 (*approx.*), and a useful installation several times that. |
| August 1981 | The **Byte** Smalltalk issue. |
| 1982 | *Designing the Star User Interface* (Smith, Irby, Kimball, Verplank, Harslem) in Byte, April 1982, sets out the Star's principles: a familiar conceptual model, seeing and pointing rather than remembering and typing, WYSIWYG, universal commands, consistency, simplicity, modeless interaction, user tailorability. |
| 1983 | **Smalltalk-80 Version 2** is licensed more widely. The **Blue Book** (Goldberg and Robson, *Smalltalk-80: The Language and its Implementation*) gives the language, the class library and, in its last part, the whole virtual machine as an executable specification. The **Green Book** (Krasner, ed., *Bits of History, Words of Advice*) collects the four companies' experience implementing it. The Apple **Lisa** ships. |
| 1984 | The **Orange Book** (Goldberg, *Smalltalk-80: The Interactive Programming Environment*). **Tektronix 4404**, a workstation sold to run Smalltalk-80. Deutsch and Schiffman's *Efficient Implementation of the Smalltalk-80 System* (dynamic translation to machine code, contexts on a stack); Ungar's **Generation Scavenging** garbage collector. The **Macintosh**. |
| 1985 | **ViewPoint**, the Star's software renamed and moved to the 6085 workstation. Later **GlobalView**, on PCs. Perhaps 25,000 Star-family workstations are sold in all (*approx.*); a commercial failure that shaped every desktop since. |
| 1988 | **ParcPlace Systems** is spun off from PARC to sell Smalltalk-80 (later **VisualWorks**). |
| 1989–90 | Xerox sues Apple over the Lisa and Macintosh interfaces; most of the suit is dismissed in 1990, chiefly because it was brought too late. |
| 1996 | **Squeak**: Ingalls, Kay, Ted Kaehler, John Maloney and Scott Wallace at Apple start from Apple's Smalltalk-80 image and write the VM in a subset of Smalltalk, translated to C. Its code is later released under open licences, and **Pharo** (2008) grows from it. |
| 2010s | Smalltalk-78 is revived in the browser from a NoteTaker image (Ingalls and others, *approx.* 2014); **SqueakJS** (Bert Freudenberg, 2013–) runs Squeak images in JavaScript; Alto emulators (**ContrAlto**, Living Computers Museum) run Smalltalk-76 and Bravo. The Computer History Museum publishes Alto software and documents. |

---

## 3. What made Smalltalk-80 Smalltalk-80

1. **Everything is an object, and everything happens by message.** Numbers,
   classes, methods, the compiler, even the running stack frames
   (*contexts*), are objects of some class and can be inspected and changed.
2. **The system is written in itself.** Only a small virtual machine is
   below the line; the compiler, the window system, the browsers, the
   debugger are all Smalltalk, in the image, and can be edited while they run.
3. **The image.** The whole state of the system, objects and processes, is
   saved as one snapshot and resumed exactly where it was left.
4. **One graphics operation.** BitBlt draws text, lines, windows and the
   cursor alike, on 1-bit Forms.
5. **A modeless, mouse-driven environment.** Overlapping windows, three
   mouse buttons with fixed roles, pop-up menus, and the browser, workspace,
   inspector and debugger.

## 4. What made the Star the Star

1. **The desktop.** Documents, folders, in- and out-baskets, printers and
   the wastebasket are icons on a desktop; opening one gives a window.
2. **Nouns first.** You select an object, then press a key for what to do:
   the generic commands **Move, Copy, Delete, Show Properties, Again, Undo,
   Help** worked the same on text, a picture, a document or a folder.
3. **Property sheets.** Every object's attributes, a character's font or a
   folder's sort order, are shown and changed in a sheet of choices.
4. **Documents, not applications.** Text, graphics, tables and equations
   live together in one WYSIWYG document.
5. **The network as part of the desktop.** File drawers and printers on
   Ethernet are icons like any other.

---

## 5. Architecture, side by side

The analogy, as in Lantern:

| Smalltalk-80 | Balloon |
|---|---|
| hardware (Alto, Dorado, Dandelion, Tektronix 4404, …) | the browser's **WebAssembly** engine |
| the **virtual machine**, in microcode or assembler, after the Blue Book | the **C virtual machine**: `vm/` |
| the **image**, from Xerox | the **image**, built here from `st/` |
| the Star, a separate system in Mesa | a **layer of the same image**: `st/star` |

### 5.1 Object pointers

| | Blue Book | Balloon | Why |
|---|---|---|---|
| Pointer size | 16 bits | 32 bits | the book's 15 bits of object index allow 32,768 objects at most, however much memory the machine has; an environment with a Star desktop and a few documents open would run out |
| SmallInteger | 15 bits, −16384…16383, tagged by the low bit | 31 bits, tagged by the low bit | the same idea, with room for ordinary counts and sizes |
| Float | 32 bits, two words, Xerox's own format on the Alto | 64 bits, an IEEE double in four words; the Blue Book's primitives 40–54; reading and printing exact, in Smalltalk with LargeIntegers | today's machines have doubles in hardware, and 0.1 + 0.2 should print as it does everywhere else |
| Heap | up to 1M words in 16 segments of 64K words | one contiguous heap in wasm memory | segments were the Alto's addressing; wasm has a flat memory |
| Object table | yes: every pointer is an index into a table of entries (count, odd, pointer, free, segment, location) | **yes**, the same table: flags, a mark bit in place of the count, and one 32-bit address | `become:` is two swapped entries, as Smalltalk-80 expects when a collection grows; compaction moves objects without touching a single pointer; and pointers are indices, so a snapshot is a copy (as in Lantern) |

*Same:* the object table, and the object model: a header, a class, then
pointers, 16-bit words or bytes; SmallIntegers that are not objects in
memory; and the book's well-known pointers, nil = 2, false = 4, true = 6.
Later Smalltalks, Squeak among them, gave the table up for direct pointers
and paid for it in `become:`.
*Different:* Xerox's original images cannot be loaded. Balloon needs none.

### 5.2 Memory management

| | Blue Book | Balloon |
|---|---|---|
| Collector | **reference counting**, with a mark-sweep collector for cycles | a **tracing, compacting** collector (M1), as in Lantern |
| Later practice | Generation Scavenging (Ungar 1984); LOOM for objects on disk | — |

Reference counting reclaims contexts as soon as they return, which mattered
on the Alto. A tracing collector is simpler to get right, and, as in
Lantern, a compacted heap of indices is saved as a snapshot by copying.

### 5.3 Bytecodes and contexts

*Same:* the Blue Book's bytecode set, method format and literal frame, and
contexts that are real objects, so that the debugger can see and change them.
*Later, perhaps:* contexts kept on a stack until someone asks for them as
objects (Deutsch and Schiffman's trick), if speed calls for it.

*Different:* the method header. The book packs the argument and
temporary counts, a large-context flag, the literal count and a few
special cases into 16 bits, with an extension literal for primitives.
Balloon keeps the same fields in one 31-bit SmallInteger, wide enough that
no extension is needed. Assignment in the source is `:=`, not the book's
left arrow, which no keyboard has now.

### 5.4 The compiler

In Smalltalk-80 the compiler (Scanner, Parser, Encoder and the parse node
classes) is Smalltalk, in the image, and the image was first made by
compilers outside it: the Xerox system grew out of Smalltalk-76, and each
of the four companies in the Green Book began from a Xerox image.
Balloon begins from nothing, so it has a bootstrap compiler outside the
image, `tools/stc.py`, which makes the first one. The compiler inside,
`st/kernel/Compiler.st`, is the book's design (a Scanner, a Parser making
parse nodes, and code generation that inlines the control messages) and
it compiles the whole image again at boot. The two must agree byte for
byte; the boot checks that they do.

*Same:* large integers as the book has them, LargePositiveInteger and
LargeNegativeInteger of bytes, their arithmetic in Smalltalk, reached when
a SmallInteger primitive fails.

### 5.5 Primitives

*Same:* the book's primitive numbers and their meaning, so that the
book's class library protocols can be read alongside the source. Balloon
adds its own above 127, where the book leaves room for an
implementation's: 128 writes a String on the host's console.

### 5.6 BitBlt

*Same:* the 16 combination rules, the 16x16 halftone, clipping, and
copies that overlap themselves.
*Different:* the loop. The book's copyLoop shifts each word with a "skew"
and a "preload" and runs backwards when source and destination overlap.
`vm/bitblt.c` instead gathers each row's source bits, already aligned, into
a line buffer and only chooses the vertical direction. `make test` checks
the two definitions agree on 20,000 random operations.

### 5.7 Display, mouse and keyboard

| | Alto / Smalltalk-80 | Star | Balloon |
|---|---|---|---|
| Display | 606x808, portrait, 1 bit | 1024x808 (*approx.*), 1 bit | a 1-bit Form that Smalltalk makes and shows with `beDisplay`, 640x480, scaled up in the page |
| Cursor | 16x16, drawn by hardware | 16x16 | a 16x16 Form drawn over the Display |
| Mouse | three buttons: **red** (select), **yellow** (operate menu), **blue** (window menu) | two buttons | the three Smalltalk names; left, middle, right in the browser |
| Keys | the Alto keyboard | dedicated keys for Move, Copy, Delete, Props, Again, Undo, Help | function keys, to be assigned in S1 |
| Fonts | Xerox's fonts, as StrikeFonts | Xerox's | the Luxor ABC80's teletext characters (1978), 5x7 with descenders, made proportional, as a StrikeFont; the ten that the Swedish ASCII of the ABC80 gives to ÄÖÅ and the like come from Lantern's 5x9 |
| Input | event words through `inputSemaphore:` and processes | | polled: `Sensor` reads the mouse and the next key; `System yield` waits for the next frame (processes come later) |

### 5.8 Language of the system

| | Smalltalk-80 | Star | Balloon |
|---|---|---|---|
| Below the line | VM in microcode or assembly | Mesa, compiled | C, compiled to wasm |
| Above the line | Smalltalk | Mesa | Smalltalk, for both editions |

The Star as Smalltalk is the one deliberate counterfactual. It lets both
editions share the compiler, the inspector and the debugger, and lets a
Star document be opened in a browser of classes.

### 5.9 The user interface

*Same:* Model-View-Controller as Smalltalk-80 has it: models with
dependents (`changed:` and `update:`, kept for every object in
`DependentsFields`), views in windows with label bars, controllers that
take the mouse while it is in their view, a ControlManager that hands it
from window to window, and the three buttons' roles: red to select, yellow
for a menu of what to do with the selection, blue for a menu of what to do
with the window.

*Processes:* as in the Blue Book, and as in the Star, whose Mesa had
processes and monitors in the language: Process, Semaphore and the
ProcessorScheduler, primitives 85 to 88, priority before all. What differs
is the clock: the machine is driven by the host's frames, so `System
yield` waits on a Semaphore signalled at every frame, and Delay counts
the milliseconds a frame at a time.

*Different:* Smalltalk-80 runs the debugger in a process of its own while
the one that failed waits, suspended. Balloon does so for an error in any
process but the one that runs the windows; for that one, the debugger
runs a control loop of its own on top of the methods that were running,
which stay alive under it: proceed returns from the error, abandon goes
back to the outermost loop by a non-local return. The tools
are the book's, smaller: the System Browser's four panes, the Inspector,
the Debugger's frames, source and variables, and its proceed, restart,
step and send; there is no notifier before the debugger. Stepping, with no
process to suspend, is a trap in the interpreter: when the frame comes to
its next message, the interpreter sends the Debugger class `stepped:` on
top of it, and drops what that answers. The label bars carry the Star's stripes. Text has one fixed-width
font, where Smalltalk-80 had Paragraphs of proportional fonts and styles.

### 5.10 Persistence, files and network

The original saved the image to the Alto's disk, and the Star kept
documents on the workstation and on file servers over Ethernet.

*Same:* the snapshot, primitive 97: the whole memory, saved so that the
machine goes on, when resumed, from inside the very message that saved it,
which answers true there and false here.

*Different:* Balloon saves to the browser's storage (IndexedDB), as
Lantern does, and on its own a moment after the user stops; there is no
sources file and no changes file (sources live in the image), and no
network. Files are a flat directory of named Strings in IndexedDB, apart
from the image, read and written whole by primitives 150–155; files come
in by being dropped on the page and go out as downloads. FileStream is a
ReadWriteStream on a file's contents, written back on close; fileIn and
fileOut use the Blue Book's chunk format, as the Orange Book's File List
and Browser do.

---

## 6. Music: Mockingbird, before it and after

Balloon's scores (S5) follow Mockingbird, PARC's music editor. Nothing
of its code came down to later programs, and none of theirs is here,
but its ideas sit in a line that is worth knowing.

**Before.** Music was on the Alto almost from the start, in the
Learning Research Group's Smalltalk-72. Ted Kaehler made a real-time
piano roll in 1973: the music shown as it played, its notes edited and
moved about, with no special hardware. In 1975 came TWANG, an editor of
timbres for FM synthesis (John Chowning's method, from Stanford), with
eight voices in real time from Steve Saunders' microcode, and a
notation meant for children (Kay, *The Early History of Smalltalk*).
Away from PARC, Leland Smith began SCORE at Stanford's AI lab in 1967;
it drew its first music on a plotter in 1971, and in its later form for
the PC it set music for publishers for decades.

**Mockingbird.** John Maxwell and Severo Ornstein built it at PARC
about 1980, and the report is *Mockingbird: A Composer's Amanuensis*
(CSL-83-2, January 1983). It ran on the Dorado and was written in
**Mesa**, not Smalltalk; Maxwell wrote the program, Ornstein designed
it with him and made the interface to a Yamaha CP-30 synthesizer, whose
keys the Dorado could sense and play. Pages were drawn with the Cedar
graphics and printed on a laser printer, looking on the screen as they
would on paper. The composer played, and Mockingbird kept the playing
as a piano roll; struck a key on the first beat of each bar to mark the
bars; had notes struck together made into chords and put the notes
into voices; and then had Mockingbird guess the values, the chords and
the beams. The authors put those guesses at about 80% right, the rest
corrected by hand, and the composer, not the program, had the last
word. It was shown at the International Computer Music Conference in
1981; the video of it was, Maxwell said, the PARC video most asked for.
It was never sold. The Computer History Museum calls it far more
influential than widely used.

**After.** Donald Byrd's thesis, *Music Notation by Computer* (1984),
and later his Nightingale, for the Macintosh. The first notation
programs for the Macintosh, in the mid-1980s: Mark of the Unicorn's
Professional Composer, Electronic Arts' Deluxe Music Construction Set,
ConcertWare. Finale (1988, Phil Farrand and John Borowicz, for Coda),
which led the market through the 1990s and was discontinued in 2024.
Sibelius, by Ben and Jonathan Finn, first as Sibelius 7 for the Acorn
Archimedes (1993), then for Windows and the Mac. Dorico (2016), by the
former Sibelius team at Steinberg; and MuseScore, free. Mockingbird's
own idea, a performance turned into notation with the composer
deciding, comes back in Finale's transcription from MIDI and in
Sibelius's Flexi-time; whether through Mockingbird or not, the sources
do not say.

**Where Balloon differs.** It is Smalltalk, and a kind of document on
the Star desktop, which Mockingbird was not. Its performances come from
MIDI files (MIDI did not exist until 1983) and later from the browser.
Instead of beats struck by the composer, Notate follows the beat from
the notes themselves, and parts the hands at middle C where Mockingbird
let the composer put notes into voices; it has two voices and the
piano's two staves, where Mockingbird had as many as piano music
needed. Its symbols are drawn for it, after nothing of
Mockingbird's.

---

## 7. What Balloon does not copy

- **No code, images, fonts or artwork from Xerox.** The Blue Book is read
  and implemented; its text is not copied. Fonts and icons are drawn new.
- **No names that are trademarks.** "Smalltalk-80", "Star", "ViewPoint" and
  "PARC" are used here only to describe the history.

---

## 8. Glossary

- **BitBlt**: bit-block transfer, the one operation that draws everything.
- **Context**: an activation of a method, as an object: receiver,
  arguments, temporaries, the instruction pointer and the sender.
- **Form**: a rectangle of bits; the Display is a Form.
- **Halftone**: a 16x16 pattern ANDed with the source, for grays and textures.
- **Image**: the saved state of all objects.
- **MVC**: Model-View-Controller.
- **OOP**: object-oriented pointer, the Blue Book's word for a reference.
- **Property sheet**: the Star's window of an object's attributes.

---

## References

- Goldberg, A. and Robson, D. *Smalltalk-80: The Language and its
  Implementation*. Addison-Wesley, 1983 (the Blue Book).
- Goldberg, A. *Smalltalk-80: The Interactive Programming Environment*.
  Addison-Wesley, 1984 (the Orange Book).
- Krasner, G. (ed.) *Smalltalk-80: Bits of History, Words of Advice*.
  Addison-Wesley, 1983 (the Green Book).
- *Byte* 6(8), August 1981, the Smalltalk issue.
- Smith, D. C., Irby, C., Kimball, R., Verplank, B. and Harslem, E.
  "Designing the Star User Interface". *Byte* 7(4), April 1982.
- Johnson, J. et al. "The Xerox Star: A Retrospective". *IEEE Computer*
  22(9), 1989.
- Thacker, C. P. et al. "Alto: A Personal Computer". In *Computer
  Structures: Principles and Examples*, 1982.
- Kay, A. C. "The Early History of Smalltalk". *HOPL II*, 1993.
- Ingalls, D. "The Evolution of Smalltalk: From Smalltalk-72 through
  Squeak". *HOPL IV*, 2020.
- Reenskaug, T. Notes on Model-View-Controller, Xerox PARC, 1978–79.
- Deutsch, L. P. and Schiffman, A. M. "Efficient Implementation of the
  Smalltalk-80 System". *POPL*, 1984.
- Ungar, D. "Generation Scavenging". *SDE*, 1984.
- Ingalls, D., Kaehler, T., Maloney, J., Wallace, S. and Kay, A. "Back to
  the Future: The Story of Squeak". *OOPSLA*, 1997.
- Maxwell, J. T. and Ornstein, S. M. *Mockingbird: A Composer's
  Amanuensis*. Xerox PARC CSL-83-2, January 1983.
- Garcia, C. "Rediscovering Mockingbird: A Composer's Amanuensis".
  Computer History Museum, 2017.
- Byrd, D. *Music Notation by Computer*. PhD thesis, Indiana
  University, 1984.
- Freudenberg, B., Ingalls, D., Felgentreff, T., Pape, T. and Hirschfeld, R.
  "SqueakJS: A Modern and Practical Smalltalk that Runs in Any Browser".
  *DLS*, 2014.
