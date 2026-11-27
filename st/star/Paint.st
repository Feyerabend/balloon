"Paintings (S4a): a picture of black and white pixels, painted with
tools from a palette, in patterns, as the bitmap painting programs of the
early 1980s had it, after the Alto's and the Star's own drawing. Our own
tools, palette and drawings throughout.

A StarPainting is a Form as wide as a page's text (288 by 200), so that
it goes into a document as a frame, and to the printer, as it is. Its
window has the tools on the left, two by two, and the patterns below
them; the red button paints with the tool chosen, in the pattern chosen.
UNDO takes back the last stroke; DELETE clears the picture.

The tools: the pencil (a pixel; black, or white where it begins on
black), the brush, the spray, the eraser, the line, the box and the
filled box, the oval and the filled oval, the fill (the region of one
colour under the click, in the pattern), and text (click, then type)."!

StarObject subclass: #StarPainting
	instanceVariableNames: 'form tool pattern undoForm seed'
	classVariableNames: 'ToolIcons'
	poolDictionaries: ''
	category: 'Star-Paint'!

View subclass: #StarPaintView
	instanceVariableNames: 'top textAt textBase textBuffer'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Paint'!

Controller subclass: #StarPaintController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Paint'!

!StarPainting class methodsFor: 'tools and patterns'!
tools
	^#('Pencil' 'Brush' 'Spray' 'Eraser' 'Line' 'Box' 'Filled box' 'Oval' 'Filled oval' 'Fill' 'Text')!
patterns
	^#('Black' 'Dark gray' 'Gray' 'Light gray' 'White' 'Stripes' 'Bars' 'Slant')!
pattern: aString
	aString = 'Black' ifTrue: [^Form black].
	aString = 'Dark gray' ifTrue: [^Form darkGray].
	aString = 'Gray' ifTrue: [^Form gray].
	aString = 'Light gray' ifTrue: [^Form lightGray].
	aString = 'White' ifTrue: [^Form white].
	aString = 'Stripes' ifTrue: [^Form halftone: #(16rFFFF 0 0 0)].
	aString = 'Bars' ifTrue: [^Form halftone: #(16rCCCC)].
	^Form halftone: #(16r1111 16r2222 16r4444 16r8888)!
iconFor: aString
	"The tool's picture in the palette, 20 by 18, drawn the first time."
	| f pen |
	ToolIcons == nil ifTrue: [ToolIcons := Dictionary new].
	^ToolIcons at: aString ifAbsent: [
		f := Form width: 20 height: 18.
		f fillWhite.
		pen := Pen on: f.
		pen defaultNib: 1.
		self draw: aString with: pen on: f.
		ToolIcons at: aString put: f.
		f]!
draw: aString with: pen on: f
	aString = 'Pencil' ifTrue: [
		pen place: 4 @ 15; goto: 15 @ 4; goto: 17 @ 6; goto: 6 @ 17; goto: 4 @ 15.
		^pen place: 4 @ 15; goto: 3 @ 17; goto: 6 @ 17].
	aString = 'Brush' ifTrue: [
		pen place: 16 @ 2; goto: 10 @ 9.
		^f fill: (4 @ 9 extent: 7 @ 6) mask: Form black].
	aString = 'Spray' ifTrue: [
		f fill: (3 @ 7 extent: 6 @ 9) mask: Form black.
		pen place: 5 @ 7; goto: 5 @ 4; goto: 8 @ 4.
		^#(11 13 15 17) do: [:x | #(4 7 10 13) do: [:y |
			(x + y) odd ifTrue: [f fill: (x @ y extent: 1 @ 1) mask: Form black]]]].
	aString = 'Eraser' ifTrue: [
		^pen place: 3 @ 12; goto: 9 @ 5; goto: 17 @ 5; goto: 11 @ 12; goto: 3 @ 12; goto: 3 @ 15; goto: 11 @ 15; goto: 11 @ 12].
	aString = 'Line' ifTrue: [^pen place: 3 @ 15; goto: 17 @ 3].
	aString = 'Box' ifTrue: [^pen place: 3 @ 4; goto: 17 @ 4; goto: 17 @ 14; goto: 3 @ 14; goto: 3 @ 4].
	aString = 'Filled box' ifTrue: [
		f fill: (3 @ 4 extent: 15 @ 11) mask: Form gray.
		^pen place: 3 @ 4; goto: 17 @ 4; goto: 17 @ 14; goto: 3 @ 14; goto: 3 @ 4].
	aString = 'Oval' ifTrue: [^self oval: (2 @ 3 corner: 18 @ 15) on: f filled: nil].
	aString = 'Filled oval' ifTrue: [^self oval: (2 @ 3 corner: 18 @ 15) on: f filled: Form gray].
	aString = 'Fill' ifTrue: [
		pen place: 4 @ 8; goto: 10 @ 2; goto: 16 @ 8; goto: 10 @ 14; goto: 4 @ 8.
		f fill: (8 @ 8 extent: 5 @ 5) mask: Form black.
		^f fill: (16 @ 11 extent: 2 @ 5) mask: Form black].
	aString = 'Text' ifTrue: [
		^StrikeFont bold displayString: 'Aa' on: f at: 4 @ 4 clippingBox: f boundingBox rule: Form paint]! !

!StarPainting class methodsFor: 'drawing'!
oval: aRectangle on: aForm filled: aPatternOrNil
	"An ellipse in aRectangle: its rows filled with the pattern, if one is
	given, and its outline in black."
	| c a b dx w |
	c := aRectangle center.
	a := aRectangle width // 2 max: 1.
	b := aRectangle height // 2 max: 1.
	aPatternOrNil == nil ifFalse: [
		b negated to: b do: [:dy |
			w := self half: a of: b at: dy.
			aForm fill: ((c x - w) @ (c y + dy) extent: (w * 2 + 1) @ 1) rule: Form store mask: aPatternOrNil]].
	"the outline, by rows and by columns, so that it has no gaps"
	b negated to: b do: [:dy |
		w := self half: a of: b at: dy.
		aForm fill: ((c x - w) @ (c y + dy) extent: 1 @ 1) rule: Form store mask: Form black.
		aForm fill: ((c x + w) @ (c y + dy) extent: 1 @ 1) rule: Form store mask: Form black].
	a negated to: a do: [:dx2 |
		dx := self half: b of: a at: dx2.
		aForm fill: ((c x + dx2) @ (c y - dx) extent: 1 @ 1) rule: Form store mask: Form black.
		aForm fill: ((c x + dx2) @ (c y + dx) extent: 1 @ 1) rule: Form store mask: Form black]!
half: a of: b at: d
	"Half the width of an ellipse of half-axes a and b, at d from its
	middle the other way: the square root of a^2 (b^2 - d^2) / b^2, in
	small integers (a Float's square root is exact here, and slow)."
	^self sqrt: a * a * (b * b - (d * d)) + (b * b // 2) // (b * b)!
sqrt: n
	"The integer nearest the square root of n, by Newton's steps."
	| x y |
	n <= 0 ifTrue: [^0].
	x := n.
	y := x + 1 // 2.
	[y < x] whileTrue: [
		x := y.
		y := x + (n // x) // 2].
	(x + 1) * (x + 1) - n < (n - (x * x)) ifTrue: [^x + 1].
	^x! !

!StarPainting methodsFor: 'accessing'!
form
	form == nil ifTrue: [
		form := Form width: 288 height: 200.
		form fillWhite].
	^form!
form: aForm
	form := aForm!
iconKind
	^#Painting!
kindName
	^'painting'!
tool
	tool == nil ifTrue: [^'Pencil'].
	^tool!
tool: aString
	tool := aString.
	self changed: #palette!
pattern
	pattern == nil ifTrue: [^'Black'].
	^pattern!
pattern: aString
	pattern := aString.
	self changed: #palette!
patternForm
	^StarPainting pattern: self pattern! !

!StarPainting methodsFor: 'properties'!
properties
	^Array
		with: #('Name' #name #text)
		with: #('Kind' #kindName #info)
		with: (Array with: 'Tool' with: #tool with: #choice with: (StarPainting tools copyFrom: 1 to: 6))
		with: (Array with: '' with: #tool with: #choice with: (StarPainting tools copyFrom: 7 to: 11))
		with: (Array with: 'Pattern' with: #pattern with: #choice with: (StarPainting patterns copyFrom: 1 to: 4))
		with: (Array with: '' with: #pattern with: #choice with: (StarPainting patterns copyFrom: 5 to: 8))! !

!StarPainting methodsFor: 'painting'!
remember
	"Before a stroke: the picture as it was, for UNDO."
	undoForm := self copyOf: self form!
copyOf: aForm
	| f |
	f := Form width: aForm width height: aForm height.
	f copy: f boundingBox from: 0 @ 0 in: aForm rule: Form store.
	^f!
pen
	"A pen for the tool, on the picture."
	| pen |
	pen := Pen on: self form.
	self tool = 'Brush' ifTrue: [pen defaultNib: 6. pen halftoneForm: self patternForm. ^pen].
	self tool = 'Eraser' ifTrue: [pen defaultNib: 10. pen combinationRule: Form erase. ^pen].
	pen defaultNib: 1.
	^pen!
nibOffset
	"Where a pen's nib is put, for a stroke through a point: its middle."
	self tool = 'Brush' ifTrue: [^3 @ 3].
	self tool = 'Eraser' ifTrue: [^5 @ 5].
	^0 @ 0!
spray: aPoint
	"A few pixels at random about aPoint, in the pattern."
	| p pat |
	pat := self patternForm.
	seed == nil ifTrue: [seed := 1].
	6 timesRepeat: [
		seed := seed * 75 + 74 \\ 65537.
		p := aPoint + (((seed \\ 17) - 8) @ ((seed // 17 \\ 17) - 8)).
		((p x - aPoint x) * (p x - aPoint x)) + ((p y - aPoint y) * (p y - aPoint y)) <= 64 ifTrue: [
			self form fill: (p extent: 1 @ 1) rule: Form store mask: ((pat valueAt: (p x \\ 16) @ (p y \\ 16)) = 1
				ifTrue: [Form black] ifFalse: [Form white])]]!
shape: aSymbol from: p to: q
	"A line, a box or an oval, from p to q, on the picture."
	| r pen |
	r := (p min: q) corner: (p max: q) + 1.
	pen := Pen on: self form.
	pen defaultNib: 1.
	aSymbol = 'Line' ifTrue: [^pen place: p; goto: q].
	(aSymbol = 'Box' or: [aSymbol = 'Filled box']) ifTrue: [
		aSymbol = 'Filled box' ifTrue: [self form fill: r rule: Form store mask: self patternForm].
		^pen place: r origin; goto: (r right - 1) @ r top; goto: r corner - 1; goto: r left @ (r bottom - 1); goto: r origin].
	StarPainting oval: r on: self form filled: (aSymbol = 'Filled oval' ifTrue: [self patternForm] ifFalse: [nil])!
fillAt: aPoint
	"The region of the colour at aPoint, as far as it goes up, down and
	to the sides, in the pattern: a span at a time."
	| old mask target stack p x0 x1 y |
	(self form boundingBox containsPoint: aPoint) ifFalse: [^self].
	old := self copyOf: self form.
	mask := Form width: old width height: old height.
	mask fillWhite.
	target := old valueAt: aPoint.
	stack := OrderedCollection with: aPoint.
	[stack isEmpty] whileFalse: [
		p := stack removeLast.
		y := p y.
		((old valueAt: p) = target and: [(mask valueAt: p) = 0]) ifTrue: [
			x0 := p x.
			[x0 > 0 and: [(old valueAt: (x0 - 1) @ y) = target and: [(mask valueAt: (x0 - 1) @ y) = 0]]] whileTrue: [x0 := x0 - 1].
			x1 := p x.
			[x1 < (old width - 1) and: [(old valueAt: (x1 + 1) @ y) = target and: [(mask valueAt: (x1 + 1) @ y) = 0]]] whileTrue: [x1 := x1 + 1].
			mask fill: (x0 @ y extent: (x1 - x0 + 1) @ 1) mask: Form black.
			self form fill: (x0 @ y extent: (x1 - x0 + 1) @ 1) rule: Form store mask: self patternForm.
			x0 to: x1 do: [:x |
				y > 0 ifTrue: [stack addLast: x @ (y - 1)].
				y < (old height - 1) ifTrue: [stack addLast: x @ (y + 1)]]]]! !

!StarPainting methodsFor: 'windows'!
window
	| v |
	v := StarWindow on: self commands: #(('Undo' #undo) ('Clear' #clear:) ('Props' #props) ('Close' #close)).
	v addSubView: (StarPaintView new model: self; yourself).
	^v!
clear: aController
	self starDeleteIn: aController! !

!StarPainting methodsFor: 'commands in windows'!
starUndoIn: aController
	"The picture as it was before the last stroke; UNDO again, as it was
	after."
	| f |
	undoForm == nil ifTrue: [^self desktop say: 'There is nothing to undo in ' , name , '.'].
	f := form.
	form := undoForm.
	undoForm := f.
	self changed: #picture.
	self desktop say: 'Took back the last stroke in ' , name , '.'!
starDeleteIn: aController
	self remember.
	self form fillWhite.
	self changed: #picture.
	self desktop say: 'Cleared ' , name , '. UNDO brings it back.'!
starAgainIn: aController
	self desktop say: 'There is nothing to do again in a painting.'! !

!StarPainting methodsFor: 'copying'!
duplicate
	^(StarPainting named: name) form: (self copyOf: self form); tool: self tool; pattern: self pattern; yourself! !

!StarPaintView methodsFor: 'accessing'!
defaultControllerClass
	^StarPaintController!
top
	top == nil ifTrue: [top := 0].
	^top!
scroll: pixels
	top := ((self top + pixels) min: model form height - (frame height - 12)) max: 0.
	self display! !

!StarPaintView methodsFor: 'layout'!
toolBox: i
	"The tools, three to a row, at the left."
	^((frame left + 4 + (i - 1 \\ 3 * 25)) @ (frame top + 4 + (i - 1 // 3 * 21))) extent: 24 @ 20!
patternBox: i
	"The patterns, four to a row, below the tools."
	^((frame left + 4 + (i - 1 \\ 4 * 19)) @ (frame top + 92 + (i - 1 // 4 * 14))) extent: 18 @ 12!
canvasOrigin
	^(frame left + 84) @ (frame top + 6 - self top)!
canvasBox
	^self canvasOrigin extent: model form extent!
toolAt: aPoint
	1 to: StarPainting tools size do: [:i | ((self toolBox: i) containsPoint: aPoint) ifTrue: [^i]].
	^0!
patternAt: aPoint
	1 to: StarPainting patterns size do: [:i | ((self patternBox: i) containsPoint: aPoint) ifTrue: [^i]].
	^0!
canvasPoint: aPoint
	^aPoint - self canvasOrigin! !

!StarPaintView methodsFor: 'displaying'!
displayView
	"The palette, then the picture on a gray ground with a border."
	| box r |
	box := self insideFrame.
	Display fill: box mask: Form lightGray.
	self displayPalette.
	r := self canvasBox.
	(r intersects: box) ifTrue: [
		Display copy: (r intersect: box) from: (r intersect: box) origin - r origin in: model form rule: Form store].
	self frame: (r expandBy: 1) in: box!
displayPalette
	| r |
	Display fillWhite: ((frame left + 1) @ (frame top + 1) extent: 79 @ (frame height - 2)).
	Display fillBlack: ((frame left + 80) @ (frame top + 1) extent: 1 @ (frame height - 2)).
	StarPainting tools doWithIndex: [:t :i |
		r := self toolBox: i.
		(StarPainting iconFor: t) displayOn: Display at: r origin + (2 @ 1) rule: Form store.
		Display border: r width: 1.
		t = model tool ifTrue: [Display reverse: (r insetBy: 1)]].
	StarPainting patterns doWithIndex: [:p :i |
		r := self patternBox: i.
		Display fill: r mask: (StarPainting pattern: p).
		Display border: r width: 1.
		p = model pattern ifTrue: [
			Display border: (r expandBy: 1) width: 2]]!
frame: r in: box
	| e |
	#(1 2 3 4) do: [:k |
		e := k = 1 ifTrue: [r origin extent: r width @ 1] ifFalse: [
			k = 2 ifTrue: [r left @ (r bottom - 1) extent: r width @ 1] ifFalse: [
			k = 3 ifTrue: [r origin extent: 1 @ r height] ifFalse: [(r right - 1) @ r top extent: 1 @ r height]]].
		(e intersects: box) ifTrue: [Display fillBlack: (e intersect: box)]]!
showPicture
	"The picture alone, drawn again, as a stroke goes on."
	| box r |
	box := self insideFrame.
	r := self canvasBox.
	(r intersects: box) ifTrue: [
		Display copy: (r intersect: box) from: (r intersect: box) origin - r origin in: model form rule: Form store]! !

!StarPaintView methodsFor: 'text'!
startTextAt: aPoint
	model remember.
	textAt := aPoint.
	textBase := model copyOf: model form.
	textBuffer := ''!
endText
	textAt := nil.
	textBase := nil.
	textBuffer := nil!
isTyping
	^textAt notNil!
type: aCharacter
	"A character at the text's place; Backspace takes one back; Return
	goes down a line."
	| y x lines in |
	aCharacter value = 8
		ifTrue: [textBuffer isEmpty ifFalse: [textBuffer := textBuffer copyFrom: 1 to: textBuffer size - 1]]
		ifFalse: [textBuffer := textBuffer , (String with: (aCharacter value = 13 ifTrue: [Character lf] ifFalse: [aCharacter]))].
	model form copy: model form boundingBox from: 0 @ 0 in: textBase rule: Form store.
	y := textAt y.
	x := textAt x.
	lines := OrderedCollection new.
	in := ReadStream on: textBuffer.
	[in atEnd] whileFalse: [lines add: in nextLine].
	(textBuffer isEmpty not and: [(textBuffer at: textBuffer size) value = 10]) ifTrue: [lines add: ''].
	lines do: [:line |
		StrikeFont default displayString: line on: model form at: x @ y clippingBox: model form boundingBox rule: Form paint.
		y := y + StrikeFont default height].
	self showPicture! !

!StarPaintView methodsFor: 'updating'!
update: aParameter
	frame == nil ifTrue: [^self].
	(aParameter == #picture or: [aParameter == #palette]) ifTrue: [self display]! !

!StarPaintController methodsFor: 'control'!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor anyButtonPressed ifTrue: [^Sensor waitNoButton].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
redButtonActivity
	"In the palette, choose; on the picture, paint."
	| p i |
	p := Sensor mousePoint.
	i := view toolAt: p.
	i > 0 ifTrue: [view endText. model tool: (StarPainting tools at: i). ^Sensor waitNoButton].
	i := view patternAt: p.
	i > 0 ifTrue: [model pattern: (StarPainting patterns at: i). ^Sensor waitNoButton].
	(view canvasBox containsPoint: p) ifFalse: [^Sensor waitNoButton].
	view endText.
	model tool = 'Text' ifTrue: [
		view startTextAt: (view canvasPoint: p).
		^Sensor waitNoButton].
	model remember.
	model tool = 'Fill' ifTrue: [
		Cursor wait show.
		model fillAt: (view canvasPoint: p).
		Cursor normal show.
		view showPicture.
		^Sensor waitNoButton].
	(#('Pencil' 'Brush' 'Eraser' 'Spray') includes: model tool) ifTrue: [^self stroke].
	self drag!
stroke
	"Freehand: the pencil, the brush, the eraser, the spray, while the
	button is down. The pencil draws white where it begins on black."
	| pen p q off |
	pen := model pen.
	off := model nibOffset.
	p := view canvasPoint: Sensor mousePoint.
	(model tool = 'Pencil' and: [(model form boundingBox containsPoint: p) and: [(model form valueAt: p) = 1]])
		ifTrue: [pen combinationRule: Form erase].
	model tool = 'Spray'
		ifTrue: [model spray: p]
		ifFalse: [pen place: p - off; goto: p - off].
	view showPicture.
	[Sensor redButtonPressed] whileTrue: [
		q := view canvasPoint: Sensor mousePoint.
		model tool = 'Spray'
			ifTrue: [model spray: q. view showPicture]
			ifFalse: [
				q = p ifFalse: [
					pen goto: q - off.
					p := q.
					view showPicture]].
		System yield]!
drag
	"A line, a box or an oval: dragged from where the button went down,
	its outline shown reversed on the screen, and painted when let go."
	| start p q pen |
	start := Sensor mousePoint.
	p := start.
	self outline: start to: p.
	[Sensor redButtonPressed] whileTrue: [
		q := Sensor mousePoint.
		q = p ifFalse: [
			self outline: start to: p.
			p := q.
			self outline: start to: p].
		System yield].
	self outline: start to: p.
	model shape: model tool from: (view canvasPoint: start) to: (view canvasPoint: p).
	view showPicture!
outline: p to: q
	"Reversed on the Display: the line, or the box the shape fills."
	| pen r |
	pen := Pen on: Display.
	pen defaultNib: 1.
	pen combinationRule: Form reverse.
	pen clipRect: view canvasBox.
	model tool = 'Line' ifTrue: [^pen place: p; goto: q].
	r := (p min: q) corner: (p max: q).
	pen place: r origin; goto: r right @ r top; goto: r corner; goto: r left @ r bottom; goto: r origin + (0 @ 1)!
typed: aCharacter
	| code |
	code := aCharacter value.
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code].
	view topView controller takeFocus.
	code = 17 ifTrue: [^view scroll: -20].
	code = 18 ifTrue: [^view scroll: 20].
	view isTyping ifTrue: [
		(code >= 32 and: [code < 127]) ifTrue: [^view type: aCharacter].
		(code = 8 or: [code = 13]) ifTrue: [^view type: aCharacter].
		code = 27 ifTrue: [^view endText]]! !

!StarPainting methodsFor: 'printing'!
asText
	"The picture as a page's text: a frame, centred."
	| t |
	t := StarText fromString: 'x'.
	t replaceFrom: 1 to: 1 with: (StarText withFrame: (StarFrame on: (self copyOf: self form))).
	t lookAt: 2 put: 16.
	^t! !
