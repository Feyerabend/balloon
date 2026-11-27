# Getting started with Balloon

Balloon is Smalltalk-80 as the Blue Book and the Orange Book describe it,
in a browser tab. This guide is for the first hour: how to get about, how
to try things, how to change the system while it runs. Everything it
shows is also in the **System Workspace**, the window that is open when
Balloon starts, as lines you can do.

## Opening it

Open `build/web/balloon.html` (or run `make serve` and go to
http://localhost:8743/). A start screen shows how far the compiler has
come compiling the system; then the Transcript and the System Workspace
open on a gray screen. What you do is saved a little after you stop, and
comes back the next time; `balloon.html?fresh` starts afresh.

The screen is the window, in pixels of 2 by 2. Bring the mouse to the
bottom right corner of the page for its controls: **pixels 1× to 4×**
(1× gives the most screen, 2× is the start's) and **full screen**, with
the size of the machine's screen between them. Cmd (or Ctrl) with `+`
and `-` makes the pixels larger or smaller too, a device pixel at a
time; Cmd `0` goes back to 2×. The size is remembered.

![Smalltalk-80 at the start: the Transcript, the System Workspace and the clock](desktop.png)

## The mouse

Smalltalk-80's mouse had three buttons, named by colour:

| Button | Which | What it does |
|---|---|---|
| red | left | select: put the caret, drag a selection, choose in a list, drag a window by its label |
| yellow | right, or **Ctrl**-click | a menu of what to do with the selection |
| blue | middle, or **Option**-click | a menu of what to do with the window |

The panel at the bottom right of the page (**right**: yellow or blue)
swaps yellow and blue, if you would rather have the window's menu on the
right button; the choice is kept.

The window in front has its label reversed, white on black. A click in
another window brings it to the front.

A menu appears where the button was pressed. Hold the button down, move
to an item and let go, as in Smalltalk-80; or click once, and the menu
stays until a second click chooses (or a click outside it, nothing).

**The blue menu** (on a window): **move** (the window follows the mouse
until you click), **frame** (press where its top left is to be, drag to
its bottom right), **collapse** (only the label stays; the blue menu then
has **expand**), **under** (behind the others), **close**.

**On the gray**, the yellow or blue button gives: open browser, open
workspace, open transcript, open file list, open clock, system
workspace, restore display, save, forget saved image.

**The clock**, at the top right, shows the time where you are. A
process in the background draws it again every second, behind the
windows in front of it; close it, and the process ends.

**Scroll bars** appear to the left of a text or a list when the mouse goes
into it and there is more than shows: click above the gray marker to go
back a page, below it to go on a page, or drag the marker. The wheel
scrolls too.

## Text

Type, and the text goes in where the caret is, or over the selection.
Double-click selects a word, or what is between brackets or quotes when
you double-click just inside them. The arrow keys move the caret.

**The yellow menu** in text, in Smalltalk-80's order:

| Item | |
|---|---|
| again | find what you last replaced, and replace it the same way |
| undo | undo the last change (a run of typing is one) |
| copy, cut, paste | |
| do it | evaluate the selection, or with none, the line the caret is in |
| print it | the same, and put what it answers in the text, selected |
| inspect it | the same, and open an Inspector on what it answers |
| accept | keep the text: in a browser, compile it |
| cancel | go back to the text as it was |

From the keyboard: **Ctrl-D** do it, **Ctrl-P** print it, **Ctrl-Z**
undo, Ctrl-C, Ctrl-X, Ctrl-V, and **Escape** selects all.

## Trying things

In the System Workspace (or a new Workspace), put the caret in a line and
do it, or print it:

```smalltalk
3 + 4
100 factorial
(1/3) + (1/6)
2 sqrt
#(3 1 2) asSortedArray
'hello' asUppercase reversed
Transcript show: 'Hello from Balloon'; cr
Time now
(3 @ 4) inspect
```

## Numbers

Integers have no limit: `100 factorial` is exact. A division that does
not come out even gives a **Fraction**, `(1/3)`, kept reduced, and
Fractions add, compare and print exactly. A number with a point is a
**Float**, a 64-bit double: `0.1 + 0.2`, `2 sqrt`, `1.5e3`, `Float pi`.
Numbers of different kinds meet as Smalltalk-80 has them meet: the less
general one is made like the other (Integer, then Fraction, then Float),
so `(1/2) + 0.25` is `0.75`. A Float prints as the shortest decimal that
reads back as the same Float.

## Changing the system: the Browser

`Browser open` (or open browser, on the gray) opens the **System
Browser**. Its four lists are, left to right, the categories of classes,
the classes of the category chosen, the protocols of the class chosen,
and the methods of the protocol chosen; below them is the text of the
method chosen, or of the class's definition.

To **change a method**: choose it, edit its text, and accept (the yellow
menu). It is compiled at once, and the next message uses it.

To **add a method**: choose a class and a protocol, write the method over
the template, and accept. A new protocol comes from **add protocol**, on
the yellow menu of the protocols.

To **define a class**: choose a category and no class (choose the class
chosen again to unchoose it), and fill in the definition shown, for
instance

```smalltalk
Object subclass: #Counter
	instanceVariableNames: 'count'
	classVariableNames: ''
	category: 'My Classes'
```

and accept it. Then choose it, choose **add protocol**, and accept
methods into it:

```smalltalk
increment
	count := (count == nil ifTrue: [0] ifFalse: [count]) + 1.
	^count
```

In a workspace, `c := Counter new. c increment; increment` prints 2 (a
temporary of the workspace's line: write `| c |` before it, on the same
line).

The yellow menu of the methods has **senders** and **implementors** of
the one chosen, each a list of methods with their source, and **remove**;
the menu of the classes has **instance** and **class** (to see the class's
own methods), and **references**.

## Errors and the debugger

`3 zork` opens a **notifier**: the error, and the methods that were
running. Its yellow menu: **proceed** (go on, as if the method that
failed had answered nil), **debug**, **abandon**.

**debug** opens the **Debugger**: the methods that were running (choose
one), its source with the message it stands at selected, its variables
(self, the receiver's fields, its temporaries) and the value of the one
chosen. Its yellow menu: proceed, abandon, **step** (on to the next
message this method sends), **send** (into the next method), **restart**
(begin this method again), inspect receiver, inspect field. Edit a
method's text in it and accept, then restart, to try a fix.

![A notifier, after 3 foo: proceed, debug or abandon](notifier.png)

![A step: the debugger has stopped at the next message](step.png)

## Processes

```smalltalk
[5 timesRepeat: [Transcript show: 'tick'; cr. (Delay forMilliseconds: 500) wait]] forkAt: 3
```

runs in the background while the windows go on. Processes are the Blue
Book's: `fork`, `forkAt:`, Semaphores, `Processor yield`, `Delay`,
`SharedQueue`. An error in a background process stops it, and opens a
notifier on it.

![An error in a background process: the debugger shows its stack, down to where it was forked](process.png)

## Keeping what you did

A snapshot of the whole machine (its objects, its windows, the methods
running) is saved in the browser when you have done something (clicked,
typed) and then stopped for five seconds, but not more often than every
thirty seconds, and whenever the page is hidden or closed; the next
visit goes on from it. `Smalltalk snapshot` saves at once;
`Smalltalk forgetSnapshot` (or forget saved image, on the gray) makes the
next start a fresh one.

## Files

Balloon's files are kept in the browser too, apart from the saved image:
forget saved image leaves them. **Drop a file on the page** and it is
one of them; **open file list**, on the gray, shows them, with the text
of the one chosen below (edit it and accept to write it). The list's
yellow menu: **file in** (evaluate it, in the chunks of Smalltalk-80's
file-in format), **export** (download it), rename, remove, new file,
update.

The Browser's yellow menu **file out** writes a class (on the classes) or
a category (on the categories) to a file of its name and `.st`, which
another Balloon can file in. The sources in `st/` are in the same format.

```smalltalk
Disk fileNames
Disk at: 'note.txt' put: 'Hello'
Disk contentsOf: 'note.txt'
(FileStream fileNamed: 'log.txt') nextPutAll: 'one line'; cr; close
Disk fileIn: 'Counter.st'
```

## The Star desktop

![The Star desktop](star.png)

`star.html` (or `balloon.html?star`) starts the same machine as the
Star desktop: documents, folders, the baskets and a printer as
pictures, the Star's keys down the left, and a line at the top that
says what is going on. Click a thing to select it, then press a key
(or F1 to F8): **OPEN**, **PROPS**, **MOVE** and **COPY** (then click
where: a folder, a basket, the printer, a place on the desktop, or a
folder's window), **DELETE**, **AGAIN**, **UNDO**, **STOP**. Return
opens, Backspace deletes, Escape stops.

Windows open on the right, one above another, as the Star's did: they
do not overlap, and the oldest of three closes for a fourth. Their
commands are in the header. The window you last used has a black
header: the keys, and what you type, go to it until you click the
desktop. A document keeps its text as you type it; in it, AGAIN, UNDO
and DELETE work on the text. In a folder, choose a line, then OPEN,
PROPS, DELETE, or MOVE or COPY it out onto the desktop. **PROPS** opens
a property sheet: type in its box, click a choice (a document's font,
a folder's order, the printer's paper), then **Done** (or Return),
**Apply**, or **Cancel** (or Escape); UNDO takes it back.

**Documents** show as their pages, as they would print, and are edited
where they lie: click to put the caret, drag to select, double-click a
word; type, and Return begins a paragraph. Select some text and press
**PROPS** for its looks: bold, italic, underlined, large, and how its
paragraphs are aligned (left, centred, right, justified). With nothing
selected, the looks are for what you type next. **AGAIN** makes the last
change again where the selection is now (the same typing, the same
looks); **UNDO** takes back the last change. The document's name and
size are PROPS on its icon.

**Fields** show the value of a formula: **new field** on a document's
yellow menu puts one in and opens its sheet, where you give it a name, a
formula and a format (`######.##`). A formula is Smalltalk, in which the
names of the other fields are their values: `lamps * price`, `net / 4`.
Change one, and the fields that use it follow. Click a field to select
it, again for its sheet. Open the **Quote** on the desktop to try it.

**Record files** keep records of named fields: open **Customers** for
its table. Click a record to choose it, again for its sheet; **New**
makes one. With none chosen, PROPS gives the file's sheet: its fields,
how it is sorted, and which records it shows (a condition in Smalltalk,
such as `lamps * price > 15000`); **Select** makes the records shown a
file of their own. COPY a document to a record file, and it is filled
in from each record, its fields named as the file's: a folder of them
comes by the file, and goes to the printer.

**Card stacks** are cards of text linked by buttons: open **History**.
A button goes to the card it names, or runs its script; `<` and `>` in
the header go through the cards, and **Map** lists them with their
links. **Edit** lets you change it: a click selects a button, again for
its sheet (its name, the card it goes to, a script in Smalltalk, with
`stack` and `card`), and **new button** is on the yellow menu.

**Paintings** are pictures of pixels: open the **Sketch**. Choose a tool
at the left (pencil, brush, spray, eraser, line, box, filled box, oval,
filled oval, fill, text) and a pattern below them, and paint with the
left button. UNDO takes back the last stroke; Clear clears it. COPY a
painting to a document, and a copy of it is at the end, in a frame; to
the printer, and it prints.

**Frames** are pictures in the text: **new frame** on a document's
yellow menu makes one where the caret is. Click it to select it, click
it again to draw in it with the red button; PROPS gives its tool (pen,
line, box, eraser), its size and its border; DELETE clears it; click
outside it, or Escape, to stop. A frame moves with the text and prints
with it.

**The calculator** on the desktop: OPEN it, and click its keys or type
(Return is =, Backspace takes back a digit, Escape clears). It counts
exactly, as Balloon does: 1 / 3 * 3 is 1. PROPS: results as decimals or
as fractions.

**The printer** prints as PARC's laser printers did: MOVE or COPY a
document to it, and it prints in the background, a page a second, while
you go on; the line at the top says how far it has come. OPEN it for the
tray: choose a page, then **Open** to see it, **Export** to download it
as a .png, or **Print** to print it on your own printer. The yellow or blue button on the
desktop gives the Smalltalk-80 menu, so the browser and the rest are
there too; the desktop is made of Smalltalk objects (category Star).
Each edition keeps its own saved image; the files are shared.

## Programming

[TUTORIAL.md](TUTORIAL.md) is a tutorial: from your first expression to
a class of your own, a window, and a new kind of thing on the Star
desktop.

## How it differs from Smalltalk-80

- One font: the characters of the Luxor ABC80 (teletext's, 5 by 7),
  made proportional, with bold, italic and double-size faces made from
  it; Smalltalk-80 and the Star had Xerox's fonts, in several sizes and
  faces.
- Files are one flat directory, read and written whole. There are no
  sources and changes files: the sources are in the image.
- New windows open where Balloon places them; Smalltalk-80 had you draw
  each one's frame.
- [docs/HISTORY.md](HISTORY.md) sets out the rest, part by part.
