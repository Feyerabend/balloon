"The desktop until there is MVC (M5): a gray screen, windows on it that
the red (left) button brings to the front and drags by the title bar, and
in them the Transcript, the font and a drawing. All of it is Smalltalk,
drawn with BitBlt on Forms."!

Object subclass: #Desktop
	instanceVariableNames: 'windows'
	classVariableNames: 'Current'
	poolDictionaries: ''
	category: 'Graphics-Desktop'!

Object subclass: #DesktopWindow
	instanceVariableNames: 'origin title form'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Desktop'!

!Desktop class methodsFor: 'instance creation'!
open
	"Open the desktop on the Display, if there is one, and run it. It
	never returns: it waits for the mouse, a frame at a time."
	DisplayScreen open == nil ifTrue: [^nil].
	Current := self new.
	^Current open!
current
	^Current! !

!Desktop methodsFor: 'running'!
open
	windows := OrderedCollection new.
	self addWindow: (self transcriptWindow moveTo: 24 @ 28).
	self addWindow: (self fontWindow moveTo: 250 @ 210).
	self addWindow: (self drawingWindow moveTo: 380 @ 40).
	Cursor normal beCursor.
	self redraw.
	Transcript show: 'Balloon: the desktop is open'; cr.
	^self run!
run
	[true] whileTrue: [
		Sensor redButtonPressed ifTrue: [self redButtonActivity].
		System yield]!
redButtonActivity
	| p w |
	p := Sensor mousePoint.
	w := self windowAt: p.
	w == nil ifTrue: [^Sensor waitNoButton].
	windows last == w ifFalse: [
		windows := (windows reject: [:each | each == w]) asOrderedCollection.
		windows add: w.
		self redraw].
	(w titleBarContains: p) ifFalse: [^Sensor waitNoButton].
	self drag: w from: p!
drag: aWindow from: startPoint
	| start q |
	start := aWindow origin.
	Cursor hand beCursor.
	[Sensor redButtonPressed] whileTrue: [
		q := Sensor mousePoint.
		start + (q - startPoint) = aWindow origin ifFalse: [
			aWindow moveTo: start + (q - startPoint).
			self redraw].
		System yield].
	Cursor normal beCursor! !

!Desktop methodsFor: 'displaying'!
redraw
	Display fill: Display boundingBox mask: Form gray.
	windows do: [:w | w displayOn: Display]!
windowAt: aPoint
	windows reverseDo: [:w | (w frame containsPoint: aPoint) ifTrue: [^w]].
	^nil!
addWindow: aWindow
	windows add: aWindow.
	^aWindow! !

!Desktop methodsFor: 'windows'!
transcriptWindow
	| w lines y |
	w := DesktopWindow title: 'Transcript' extent: 330 @ 150.
	lines := Transcript lines.
	lines size > 11 ifTrue: [lines := lines copyFrom: lines size - 10 to: lines size].
	y := w contentsOrigin y + 2.
	lines do: [:line |
		(line size > 52 ifTrue: [(line copyFrom: 1 to: 51) , '>'] ifFalse: [line])
			displayOn: w form at: w contentsOrigin x + 4 @ y.
		y := y + StrikeFont default height].
	^w!
fontWindow
	| w x y font |
	w := DesktopWindow title: 'Balloon 5x9' extent: 330 @ 120.
	font := StrikeFont default.
	x := w contentsOrigin x + 6.
	y := w contentsOrigin y + 4.
	#(' !!"#$%&''()*+,-./0123456789:;<=>?' '@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\]^_' '`abcdefghijklmnopqrstuvwxyz{|}~')
		do: [:line |
			line displayOn: w form at: x @ y.
			y := y + font height].
	y := y + 6.
	#('Smalltalk-80, as the Blue Book has it:' '  3 + 4 printString, 30 factorial,' '  BitBlt, Forms, and this font.')
		do: [:line |
			line displayOn: w form at: x @ y.
			y := y + font height].
	^w!
drawingWindow
	"Lines by Bresenham's steps, a curve of their envelope, and the
	halftones under the combination rules."
	| w box pen n step |
	w := DesktopWindow title: 'BitBlt' extent: 230 @ 210.
	box := w contentsBox insetBy: 8.
	pen := Pen on: w form.
	n := 16.
	step := box width // n.
	0 to: n do: [:i |
		pen place: box left + (i * step) @ box top.
		pen goto: box left + (n * step) @ (box top + (i * step))].
	pen defaultNib: 2.
	pen place: box left @ box top.
	pen goto: box left @ (box top + (n * step)); goto: box left + (n * step) @ (box top + (n * step)).
	(Array with: Form lightGray with: Form gray with: Form darkGray with: Form black) doWithIndex: [:tone :i |
		w form fill: (box left + 6 + (i - 1 * 26) @ (box bottom - 50) extent: 22 @ 22) mask: tone].
	0 to: 15 do: [:rule |
		w form fill: (box left + 6 + (rule * 8) @ (box bottom - 22) extent: 6 @ 18) rule: rule mask: Form gray].
	^w! !

!DesktopWindow class methodsFor: 'instance creation'!
title: aString extent: aPoint
	^self new setTitle: aString extent: aPoint! !

!DesktopWindow methodsFor: 'accessing'!
origin
	^origin!
form
	^form!
frame
	^origin extent: form extent!
contentsOrigin
	^2 @ (self titleHeight + 1)!
contentsBox
	^self contentsOrigin corner: form extent - 2!
titleHeight
	^StrikeFont default height + 4!
titleBarContains: aPoint
	^(origin extent: form width @ self titleHeight) containsPoint: aPoint! !

!DesktopWindow methodsFor: 'displaying'!
moveTo: aPoint
	origin := aPoint!
displayOn: aForm
	form displayOn: aForm at: origin.
	"a shadow, to the right and below"
	aForm fillBlack: (origin x + form width @ (origin y + 4) extent: 4 @ form height).
	aForm fillBlack: (origin x + 4 @ (origin y + form height) extent: form width @ 4)! !

!DesktopWindow methodsFor: 'private'!
setTitle: aString extent: aPoint
	| bar |
	title := aString.
	origin := 0 @ 0.
	form := Form extent: aPoint.
	form fillWhite.
	form border: form boundingBox width: 2.
	bar := 0 @ 0 extent: aPoint x @ self titleHeight.
	form fillBlack: bar.
	"the title, white on the black bar: erase where the glyphs have ink"
	StrikeFont default displayString: title on: form at: 8 @ 2 rule: Form erase.
	"stripes, after the title, as on the Star's windows"
	4 to: self titleHeight - 5 by: 3 do: [:y |
		form fill: ((8 + (StrikeFont default widthOf: title) + 8) @ y corner: (aPoint x - 8) @ (y + 1))
			rule: Form erase mask: Form black]! !
