# Programming Balloon: a tutorial

This tutorial takes you from your first expression to a thing of your
own on the Star desktop, in about an hour. Each part builds on the one
before, and everything you type is real Smalltalk-80, run by Balloon's
own compiler on Balloon's own virtual machine. [GUIDE.md](GUIDE.md)
describes the screen, the mouse and the tools; this tutorial is about
programming.

Open `balloon.html` (the Smalltalk-80 edition) for parts 1 to 8, and
`star.html` for part 9.

**The mouse.** Smalltalk has three buttons, named by colour. **Red** is
the left button: it selects. **Yellow** is the right button (or
Control-click): a menu of what to do with the selection. **Blue** is the
middle button (or Option-click): a menu of what to do with the window.
The panel at the bottom right of the page can swap yellow and blue.

## 1. Evaluating

Open a workspace: the yellow button on the gray background, then
**open workspace**. Type

```smalltalk
3 + 4
```

put the caret in the line, and choose **print it** from the yellow menu
(or press Ctrl-P). ` 7` appears after it, selected; press Backspace to
remove it. **do it** (Ctrl-D) evaluates without printing, and
**inspect it** opens an Inspector on the answer.

Try these, a line at a time:

```smalltalk
100 factorial
(1/3) + (1/6)
2 sqrt
'hello' reversed asUppercase
#(3 1 4 1 5) asSortedArray
Time now
Transcript show: 'Hello'; cr
```

Integers have no limit, a division that does not come out even is a
Fraction, kept exact, and a number with a point is a Float.

## 2. Smalltalk in five minutes

Everything is an object, and everything happens by sending a message to
an object. There are three kinds of message:

| kind | example | receiver, message |
|---|---|---|
| unary | `100 factorial` | 100, `factorial` |
| binary | `3 + 4` | 3, `+ 4` |
| keyword | `'hello' copyFrom: 2 to: 4` | 'hello', `copyFrom: 2 to: 4` |

Unary messages bind tighter than binary ones, and binary tighter than
keyword ones; binary messages go left to right, with no precedence of
`*` over `+`: `2 + 3 * 4` is 20. Parentheses say otherwise:
`2 + (3 * 4)`.

A **cascade**, with `;`, sends several messages to the same receiver:

```smalltalk
Transcript show: 'one'; show: ' two'; cr
```

**Variables** are declared between bars, and assigned with `:=`. In a
workspace, select the lines together and print them:

```smalltalk
| total |
total := 0.
1 to: 10 do: [:i | total := total + (i * i)].
total
```

The last line is the answer: 385. `[:i | ...]` is a **block**: code that
is run later, here once for each `i`. Blocks are how Smalltalk says
"if" and "while" too; they are messages, not syntax:

```smalltalk
3 > 2 ifTrue: ['yes'] ifFalse: ['no']
| n | n := 27. [n > 1] whileTrue: [n := n even ifTrue: [n // 2] ifFalse: [3 * n + 1]]. n
```

**Collections** take blocks to do things to their elements:

```smalltalk
#(1 2 3 4 5) collect: [:x | x * x]
#(1 2 3 4 5) select: [:x | x odd]
#(1 2 3 4 5) detect: [:x | x > 3]
'balloon' asUppercase
```

`^` returns a value from a method, and `self` is the object a method is
running for. That is nearly all the syntax there is.

## 3. A class of your own

Open a browser: **open browser** on the gray. Its four lists, left to
right, are categories, classes, protocols and methods; below them is the
text of what is chosen.

To **define a class**, choose any category (say the last), then choose
the class that is chosen again, so that none is; the text shows a
template. Replace it with

```smalltalk
Object subclass: #Counter
	instanceVariableNames: 'count'
	classVariableNames: ''
	category: 'Tutorial'
```

and **accept** (yellow menu). The category Tutorial appears, with
Counter in it.

To **add a method**, choose Counter, choose **add protocol** on the
yellow menu of the protocols, and call it `counting`. Choose it; replace
the template with

```smalltalk
count
	count == nil ifTrue: [count := 0].
	^count
```

and accept. Then, the same way:

```smalltalk
increment
	count := self count + 1.
	self changed: #lines
```

In a workspace:

```smalltalk
| c | c := Counter new. c increment; increment. c count
```

prints 2. A method is compiled the moment it is accepted, and the next
message uses it; there is no build, and no restart.

## 4. Errors, and the debugger

Make a mistake on purpose:

```smalltalk
Counter new incremint
```

A **notifier** opens: `a Counter does not understand #incremint`, and
the methods that were running. Its yellow menu: **debug** opens the
**Debugger**. The top list shows the methods running, innermost first;
choose one, and its source shows with the message it stands at
selected, and its variables below. **step** goes on to the next message
in this method, **send** goes into the message, **restart** begins the
method again. You can edit a method's text in the debugger and accept
it, then restart: the fix runs at once, in the program that failed.
**abandon** closes it.

## 5. A window

Smalltalk-80's windows are Model-View-Controller: a **model** holds the
data and says when it changes (`self changed: #lines`), a **view**
shows it, and a **controller** reads the mouse for the view. Balloon's
views take the messages to send the model, so the model is an ordinary
object. Add to Counter, in a protocol `window`:

```smalltalk
lines
	^Array with: 'count: ' , self count printString

index
	^0

index: anInteger
	^self

menu
	^#(('increment' #increment) ('reset' #reset))

reset
	count := 0.
	self changed: #lines

open
	| v |
	v := StandardSystemView label: 'Counter' frame: (100 @ 100 extent: 220 @ 60).
	v addSubView: (ListView on: self list: #lines selected: #index changeSelected: #index: menu: #menu).
	ScheduledControllers openView: v
```

(each method accepted on its own), then `Counter new open`. The window
shows `count: 0`; its yellow menu has **increment** and **reset**, and
the line changes, because `increment` says `self changed: #lines` and
the ListView, a dependent of the counter, shows the list again.

The whole class is in [tutorial/Counter.st](tutorial/Counter.st): drop
the file on Balloon's page, open the **file list** (on the gray), choose
it and **file in**, instead of typing it.

## 6. Graphics

The screen is `Display`, a Form, and `Pen` draws on Forms:

```smalltalk
| p x y d | p := Pen new. x := 300. y := 200. d := 4. p place: x @ y. 1 to: 40 do: [:i | i \\ 4 = 1 ifTrue: [x := x + d]. i \\ 4 = 2 ifTrue: [y := y + d]. i \\ 4 = 3 ifTrue: [x := x - d]. i \\ 4 = 0 ifTrue: [y := y - d]. p goto: x @ y. d := d + 4]
Display reverse: (0 @ 0 extent: 200 @ 100)
ScheduledControllers restore
```

`restore` draws the windows again over whatever you did. Forms,
Rectangles and Points (`3 @ 4`) are ordinary objects:
`(10 @ 10 extent: 50 @ 20) center`.

## 7. Processes

`fork` runs a block in a process of its own, alongside the windows:

```smalltalk
[5 timesRepeat: [Transcript show: 'tick'; cr. (Delay forMilliseconds: 500) wait]] forkAt: 3
```

The windows go on while it ticks. The clock at the top right is such a
process (see `ClockView>>startTicking` in the browser).

## 8. Keeping and sharing your work

What you do is saved in the browser, a little after you stop, and when
the page is hidden; the next visit goes on from there. To give code to
someone else, **file out**: the yellow menu of the browser's classes (a
class) or categories (a category) writes it to a file, `Counter.st` or
`Tutorial.st`, in the file list, whose **export** downloads it. Another
Balloon files it in. The format is the Blue Book's chunks, the same as
Balloon's own sources in `st/`: you can read the whole system that way.

## 9. A thing on the Star desktop

The Star edition (`star.html`) is the same machine, with the desktop
made of Smalltalk objects: every icon is a **StarObject**, and the
desktop asks each thing what it needs. To make a new kind of thing, a
note, you say:

- its **icon**: `iconKind` answers a name, and `StarObject class>>drawNote:`
  draws the 48 by 48 picture with a Pen;
- its **kind**, for messages and sheets: `kindName`;
- its **property sheet**: `properties`, rows of a label, a message and
  `#text` (it can be typed), `#info` (it is shown) or `#choice` (with the
  choices);
- its **window**: `window`, a StarWindow with commands in its header,
  and the views in it.

```smalltalk
StarObject subclass: #StarNote
	instanceVariableNames: 'text'
	classVariableNames: ''
	category: 'Tutorial'
```

```smalltalk
text
	text == nil ifTrue: [^''].
	^text

text: aString
	text := aString.
	self changed: #text

iconKind
	^#Note

kindName
	^'note'

properties
	^#(('Name' #name #text) ('Kind' #kindName #info) ('Text' #text #text))

window
	| v |
	v := StarWindow on: self commands: #(('Props' #props) ('Close' #close)).
	v addSubView: (TextView on: self aspect: #text change: #text:).
	^v
```

and, choosing **class** in the browser and then StarObject, in its
protocol `icons`:

```smalltalk
drawNote: pen
	pen defaultNib: 2.
	pen place: 8 @ 8; goto: 40 @ 8; goto: 40 @ 32; goto: 28 @ 44; goto: 8 @ 44; goto: 8 @ 8.
	pen defaultNib: 1.
	pen place: 40 @ 32; goto: 28 @ 32; goto: 28 @ 44
```

Then, in a workspace (the yellow button on the desktop gives the
Smalltalk-80 menu):

```smalltalk
ScheduledControllers desktop add: ((StarNote named: 'Hello') text: 'A note of my own.'; yourself) at: 400 @ 300. ScheduledControllers restore
```

Your note is on the desktop. Select it: the keys on the left work on it
already, as on everything else: OPEN shows its window, PROPS its sheet,
MOVE puts it in a folder, COPY copies it (`duplicate`, inherited),
DELETE deletes it, and UNDO brings it back. Nothing in the desktop knew
about notes: it sent the note messages, and the note answered them. The
whole of it is in [tutorial/StarNote.st](tutorial/StarNote.st).

## 10. Smalltalk inside the Star

Three places in the Star layer take Smalltalk from you, with names
bound to values:

- a **field's formula** in a document: the names of the other fields
  are their values (`lamps * price * (100 - discount) / 100`; open the
  Quote);
- a **record file's condition**, on its sheet: the field names are the
  record's values (`city = 'Lund'`, `lamps * price > 15000`);
- a **button's script**, on a card: `stack` and `card` are the stack and
  the card it is on (`stack go: 'Index'`).

Each is compiled as a block of those names, and run so that an error is
kept and shown rather than stopping you.

## Where to go from here

- Read the system: every class is in the browser, with its source.
  `ControlManager` runs the windows; `StarDesktop` and `StarManager` the
  Star; `Compiler` compiles you.
- [GUIDE.md](GUIDE.md): the tools, one by one.
- [HISTORY.md](HISTORY.md): Smalltalk-80 and the Star, and how Balloon
  follows them and where it does not.
- The sources, in `st/`: the kernel, the graphics, MVC and the tools,
  and the Star.
