# Balloon

A Smalltalk-80 of your own, and a Star-like desktop, in a browser tab.

Balloon is a reconstruction in the spirit of the systems built at Xerox PARC
around 1980: the Smalltalk-80 environment, and the Star office workstation
with its desktop of documents and folders. A small virtual machine in C,
compiled to WebAssembly, follows the Blue Book (Goldberg & Robson,
*Smalltalk-80: The Language and its Implementation*, 1983); everything
above it is to be written in Smalltalk.

Dan Ingalls gives a great introduction and demonstration of Smalltalk-76
(with references to Smalltalk-72) running on a real Xerox Alto:
[https://www.youtube.com/watch?v=uknEhXyZgsg](https://www.youtube.com/watch?v=uknEhXyZgsg).
The video also features demonstrations of Smalltalk-78 and a modern JavaScript
implementation. In it, Ingalls recounts Steve Jobs's famous visit to Xerox PARC,
showing how easily he could modify the live system right in front of him.
This demonstration famously inspired Jobs and went on to shape the graphical
user interface and mouse-driven design of the Apple Lisa and Macintosh.
Many employees from Xerox moved to Apple at the time, which also affected the
transferred ideas.

The name Balloon is from the cover of *Byte*'s Smalltalk issue, August 1981: a
balloon leaving its island. [docs/HISTORY.md](docs/HISTORY.md) tells the
history and sets out, part by part, where Balloon follows the originals,
where it differs, and why.

It is a sibling of [Lantern](https://github.com/Feyerabend/lantern), a Lisp
Machine in a browser tab, and is built the same way.

Another commercially available product was the Xerox Star. Aimed at office use,
it introduced key concepts like the desktop metaphor and icons to represent
objects such as documents. I actually saw it firsthand at a computer fair in the
1980s alongside the IBM PC—and the Star impressed me far more than the IBM did. 
You can watch a 1982 introduction to the system here:
[https://www.youtube.com/watch?v=xJzYRgmnJrE](https://www.youtube.com/watch?v=xJzYRgmnJrE).

Balloon is not affiliated with Xerox or PARC and contains none of their code,
images, fonts or artwork.

## Status

Two editions of one machine, in one file each, kept between visits.

**Smalltalk-80** (`balloon.html`). The Blue Book's virtual machine (its
bytecode interpreter, object memory with the book's object table,
BitBlt, processes) runs an image built from `st/` by a bootstrap
compiler in Python; the image holds a compiler written in Smalltalk,
which at boot compiles every method again, itself included, and checks
that each is the same as the bootstrap compiler's. Then
Smalltalk-80's environment opens: windows, Model-View-Controller, the
red, yellow and blue buttons, the Transcript and workspaces, the System
Browser, the Inspector, the Debugger (proceed, step, send, restart,
abandon), a file list and a clock. Integers without limit, exact
Fractions, Floats. Processes run in the background while the windows
wait for the next frame.

![The System Browser: categories, classes, protocols, methods, and the source of the one chosen](docs/browser.png)

![The Debugger, after 3 foo: the frames, the source of the one chosen with the message it is in selected, its variables](docs/debugger.png)

**The Star** (`star.html`). The same machine, with the Star's desktop as
a layer of Smalltalk: icons of documents, folders, baskets and a printer,
the Star's keys (OPEN, PROPS, MOVE, COPY, DELETE, AGAIN, UNDO, STOP),
windows that do not overlap and property sheets. Documents are shown as
their pages and edited where they lie, in bold, italic, underlined and
large, their paragraphs aligned; with pictures in frames, and fields
worked out from formulas in Smalltalk (after VERK, the ABC 802's work
processor). Record files fill documents in, a document a record; a
printer prints them in the background, a page a second, and onto your
own printer if you like. Paintings with a palette of tools, card stacks
linked by buttons, and a calculator that counts exactly. Scores, after
Mockingbird, PARC's music editor: notes and chords put on a staff, or
the piano's two, with the mouse, in a key and a meter, played aloud and
printed; MIDI files dropped on the
page, seen and edited as a piano roll, notated, and written back
([docs/MOCKINGBIRD.md](docs/MOCKINGBIRD.md)).

![The Star desktop: icons, the keys on the left, and documents shown as their pages](docs/star.png)

![A quote whose fields work themselves out, and the calculator](docs/star-quote.png)

![The quote, filled in from a record file of customers, a quote each, in a folder](docs/star-records.png)

![A painting, a card stack being edited, and the map of its cards and links](docs/star-cards.png)

## Getting started

[docs/GUIDE.md](docs/GUIDE.md) is the first hour: the three mouse buttons
and their menus, text and the keys, trying things, changing the system in
the Browser (methods and classes), the notifier and the debugger,
processes, and keeping what you did. The same is in the System Workspace,
the window open when Balloon starts, as lines to do.
[docs/TUTORIAL.md](docs/TUTORIAL.md) is a tutorial in programming it: from
a first expression to a class, a window, and a new kind of thing on the
Star desktop, with its examples in `docs/tutorial/` to file in.

## Try it

In the browser, once published from `main` on GitHub Pages
(`.github/workflows/pages.yml`): https://feyerabend.github.io/balloon/
for Smalltalk-80, and https://feyerabend.github.io/balloon/star.html for
the Star desktop. Or build it:

```
make            # build the browser version into build/web/
make test       # native checks; writes build/shot.png and build/star.png
make run        # run the kernel image natively
make stress     # the object memory, collecting at every allocation
make serve      # http://localhost:8743/
```

Or open `build/web/balloon.html`: the whole machine in one file. The same
machine as the Star desktop is `build/web/star.html` (or `balloon.html?star`).

What you do is kept: a snapshot of the whole machine, its objects, its
windows, the methods that are running, is saved in the browser a little
after you stop, and the next time the page opens it goes on from there.
The background menu has save and forget saved image; `balloon.html?fresh`
starts afresh. Natively, `./build/balloon --snapshot FILE IMAGE`.

The screen is the window, in pixels of 2 by 2 by default, as in Lantern:
Cmd (or Ctrl) with + and - makes them larger or smaller, and the screen
smaller or larger with them; Cmd 0 goes back to 2. Smalltalk makes a new
Display whenever the size changes. While it starts, compiling itself, a
start screen shows how far it has come, and fades when the Display is
ready.

The mouse has Smalltalk's three buttons: red is the left, yellow the
right (or Control and the left, as a Mac's right click), blue the middle
(or Option and the left); the page's panel, bottom right, can swap yellow
and blue.
In a Workspace, Ctrl-D does the line or the selection and Ctrl-P prints its
value. The Transcript also goes to the browser's console.

Needs clang with the WebAssembly target and `wasm-ld` (on macOS:
`brew install llvm lld`), and Python 3 for the build tools.

## Layout

| Directory | Holds |
|-----------|-------|
| `vm/`     | the virtual machine, in C: object memory, interpreter, image loader, BitBlt, the screen and input |
| `host/`   | the browser page and `host.js` |
| `st/`     | the Smalltalk sources, in layers: kernel, graphics and mvc (now), star (to come) |
| `tests/`  | native checks, and Smalltalk expressions with their expected values |
| `tools/`  | build tools: the bootstrap compiler `stc.py`, the font, the single-file page, PNG output |
| `fonts/`  | the font: the ABC80's character ROM (abc80.txt), and Lantern's 5x9 |
