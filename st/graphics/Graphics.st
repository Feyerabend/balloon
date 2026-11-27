"Graphics: rectangles, Forms, BitBlt, pens, cursors, fonts, the Display
and the mouse and keyboard. As in the Blue Book (chapters 18-20), every
picture is a Form of bits and everything is drawn with BitBlt; the
machine only shows the Form that was made the Display."!

Object subclass: #Rectangle
	instanceVariableNames: 'origin corner'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Primitives'!

ArrayedCollection variableWordSubclass: #Bitmap
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Support'!

Object subclass: #Form
	instanceVariableNames: 'bits width height offset'
	classVariableNames: 'Black White Gray LightGray DarkGray'
	poolDictionaries: ''
	category: 'Graphics-Display Objects'!

Form subclass: #Cursor
	instanceVariableNames: ''
	classVariableNames: 'Normal Hand Wait Current CrossHair'
	poolDictionaries: ''
	category: 'Graphics-Display Objects'!

Form subclass: #DisplayScreen
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Display Objects'!

Object subclass: #BitBlt
	instanceVariableNames: 'destForm sourceForm halftoneForm combinationRule destX destY width height sourceX sourceY clipX clipY clipWidth clipHeight'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Support'!

BitBlt subclass: #Pen
	instanceVariableNames: 'location penDown'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Primitives'!

Object subclass: #StrikeFont
	instanceVariableNames: 'glyphs xTable height ascent first'
	classVariableNames: 'Default Bold Faces'
	poolDictionaries: ''
	category: 'Graphics-Text'!

Object subclass: #InputSensor
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Support'!

Smalltalk at: #Display put: nil!
Smalltalk at: #Sensor put: InputSensor new!

!Point methodsFor: 'converting'!
corner: aPoint
	^Rectangle origin: self corner: aPoint!
extent: aPoint
	^Rectangle origin: self extent: aPoint!
asPoint
	^self! !

!Point methodsFor: 'comparing'!
< aPoint
	^x < aPoint x and: [y < aPoint y]!
> aPoint
	^x > aPoint x and: [y > aPoint y]!
<= aPoint
	^x <= aPoint x and: [y <= aPoint y]!
>= aPoint
	^x >= aPoint x and: [y >= aPoint y]!
max: aPoint
	^(x max: aPoint x) @ (y max: aPoint y)!
min: aPoint
	^(x min: aPoint x) @ (y min: aPoint y)! !

!Point methodsFor: 'arithmetic'!
// arg
	arg isNumber ifTrue: [^(x // arg) @ (y // arg)].
	^(x // arg x) @ (y // arg y)!
abs
	^x abs @ y abs! !

!Number methodsFor: 'converting'!
asPoint
	^self @ self! !

!Rectangle class methodsFor: 'instance creation'!
origin: originPoint corner: cornerPoint
	^self new setOrigin: originPoint corner: cornerPoint!
origin: originPoint extent: extentPoint
	^self new setOrigin: originPoint corner: originPoint + extentPoint!
left: left right: right top: top bottom: bottom
	^self origin: left @ top corner: right @ bottom! !

!Rectangle methodsFor: 'accessing'!
origin
	^origin!
corner
	^corner!
topLeft
	^origin!
bottomRight
	^corner!
left
	^origin x!
top
	^origin y!
right
	^corner x!
bottom
	^corner y!
width
	^corner x - origin x!
height
	^corner y - origin y!
extent
	^corner - origin!
center
	^(origin + corner) // 2! !

!Rectangle methodsFor: 'testing'!
containsPoint: aPoint
	^origin <= aPoint and: [aPoint < corner]!
intersects: aRectangle
	^(origin max: aRectangle origin) < (corner min: aRectangle corner)!
isEmpty
	^(origin < corner) not! !

!Rectangle methodsFor: 'transforming'!
translateBy: delta
	^Rectangle origin: origin + delta corner: corner + delta!
insetBy: delta
	^Rectangle origin: origin + delta corner: corner - delta!
expandBy: delta
	^Rectangle origin: origin - delta corner: corner + delta!
intersect: aRectangle
	^Rectangle origin: (origin max: aRectangle origin) corner: (corner min: aRectangle corner)!
merge: aRectangle
	^Rectangle origin: (origin min: aRectangle origin) corner: (corner max: aRectangle corner)! !

!Rectangle methodsFor: 'comparing'!
= aRectangle
	(aRectangle isKindOf: Rectangle) ifFalse: [^false].
	^origin = aRectangle origin and: [corner = aRectangle corner]!
hash
	^origin hash bitXor: corner hash! !

!Rectangle methodsFor: 'printing'!
printString
	^origin printString , ' corner: ' , corner printString! !

!Rectangle methodsFor: 'private'!
setOrigin: originPoint corner: cornerPoint
	origin := originPoint.
	corner := cornerPoint! !

!Form class methodsFor: 'instance creation'!
extent: aPoint
	^self width: aPoint x height: aPoint y!
width: w height: h
	^self basicNew setWidth: w height: h bits: (Bitmap new: w + 15 // 16 * h)!
width: w height: h fromArray: anArray
	"A Form whose rows are the 16-bit words of anArray."
	| f |
	f := self width: w height: h.
	1 to: anArray size do: [:i | f bits at: i put: (anArray at: i)].
	^f! !

!Form class methodsFor: 'halftones'!
black
	Black == nil ifTrue: [Black := self halftone: #(16rFFFF 16rFFFF)].
	^Black!
white
	White == nil ifTrue: [White := self halftone: #(0 0)].
	^White!
gray
	Gray == nil ifTrue: [Gray := self halftone: #(16rAAAA 16r5555)].
	^Gray!
lightGray
	LightGray == nil ifTrue: [LightGray := self halftone: #(16r8888 0 16r2222 0)].
	^LightGray!
darkGray
	DarkGray == nil ifTrue: [DarkGray := self halftone: #(16r7777 16rFFFF 16rDDDD 16rFFFF)].
	^DarkGray!
halftone: rows
	"A 16 by 16 Form of the rows, repeated."
	| f |
	f := self width: 16 height: 16.
	1 to: 16 do: [:i | f bits at: i put: (rows at: i - 1 \\ rows size + 1)].
	^f! !

!Form class methodsFor: 'combination rules'!
over
	"Paint the source's black over the destination."
	^7!
paint
	^7!
store
	^3!
reverse
	^6!
erase
	^4!
and
	^1! !

!Form methodsFor: 'accessing'!
bits
	^bits!
width
	^width!
height
	^height!
extent
	^width @ height!
boundingBox
	^0 @ 0 extent: width @ height!
offset
	offset == nil ifTrue: [^0 @ 0].
	^offset!
offset: aPoint
	offset := aPoint!
valueAt: aPoint
	"The pixel at aPoint: 1 for black, 0 for white."
	| word |
	word := bits at: aPoint y * (width + 15 // 16) + (aPoint x // 16) + 1.
	^(word bitShift: aPoint x \\ 16 - 15) bitAnd: 1!
valueAt: aPoint put: aBit
	(BitBlt toForm: self)
		halftoneForm: (aBit = 1 ifTrue: [Form black] ifFalse: [Form white]);
		destRect: (aPoint extent: 1 @ 1);
		copyBits! !

!Form methodsFor: 'converting'!
asPBM
	"The receiver as a PBM file (P4): a header, then each row as bytes,
	black 1, the leftmost pixel the high bit; as a String."
	| out wordsPerRow word |
	out := WriteStream on: (String new: width + 7 // 8 * height + 20).
	out nextPutAll: 'P4'; cr; print: width; space; print: height; cr.
	wordsPerRow := width + 15 // 16.
	0 to: height - 1 do: [:y |
		1 to: width + 7 // 8 do: [:b |
			word := bits at: y * wordsPerRow + (b + 1 // 2).
			out nextPut: (Character value: (b odd ifTrue: [word bitShift: -8] ifFalse: [word bitAnd: 255]))]].
	^out contents! !

!Form methodsFor: 'displaying'!
fill: aRectangle mask: aHalftone
	self fill: aRectangle rule: Form store mask: aHalftone!
fill: aRectangle rule: rule mask: aHalftone
	(BitBlt toForm: self)
		combinationRule: rule;
		halftoneForm: aHalftone;
		destRect: aRectangle;
		copyBits!
fillWhite
	self fill: self boundingBox mask: Form white!
fillBlack
	self fill: self boundingBox mask: Form black!
fillWhite: aRectangle
	self fill: aRectangle mask: Form white!
fillBlack: aRectangle
	self fill: aRectangle mask: Form black!
reverse: aRectangle
	self fill: aRectangle rule: Form reverse mask: Form black!
border: aRectangle width: borderWidth
	self fillBlack: (aRectangle origin extent: aRectangle width @ borderWidth).
	self fillBlack: (aRectangle left @ (aRectangle bottom - borderWidth) extent: aRectangle width @ borderWidth).
	self fillBlack: (aRectangle origin extent: borderWidth @ aRectangle height).
	self fillBlack: ((aRectangle right - borderWidth) @ aRectangle top extent: borderWidth @ aRectangle height)!
copy: destRectangle from: sourcePoint in: sourceForm rule: rule
	(BitBlt toForm: self)
		sourceForm: sourceForm;
		combinationRule: rule;
		destRect: destRectangle;
		sourceOrigin: sourcePoint;
		copyBits!
displayOn: aForm at: aPoint
	self displayOn: aForm at: aPoint rule: Form store!
displayOn: aForm at: aPoint rule: rule
	aForm copy: (aPoint extent: self extent) from: 0 @ 0 in: self rule: rule!
displayAt: aPoint
	self displayOn: Display at: aPoint! !

!Form methodsFor: 'printing'!
printString
	^'a Form ' , self extent printString! !

!Form methodsFor: 'private'!
setWidth: w height: h bits: aBitmap
	width := w.
	height := h.
	bits := aBitmap! !

!Cursor class methodsFor: 'constants'!
normal
	Normal == nil ifTrue: [
		Normal := self width: 16 height: 16 fromArray: #(
			16r8000 16rC000 16rE000 16rF000 16rF800 16rFC00 16rFE00 16rF800
			16rD800 16r8C00 16r0C00 16r0600 16r0600 16r0300 16r0300 0)].
	^Normal!
hand
	Hand == nil ifTrue: [
		Hand := self width: 16 height: 16 fromArray: #(
			16r0100 16r0280 16r0280 16r0280 16r02B0 16r02AC 16r1AAA 16r2AAA
			16r2002 16r1002 16r1002 16r0802 16r0404 16r0204 16r0204 16r03FC)].
	^Hand!
wait
	Wait == nil ifTrue: [
		Wait := self width: 16 height: 16 fromArray: #(
			16rFFFF 16r8001 16r4002 16r2004 16r13C8 16r0FF0 16r07E0 16r03C0
			16r03C0 16r0660 16r0C30 16r1998 16r33CC 16r67E6 16rFFFF 16rFFFF)].
	^Wait! !

!Cursor class methodsFor: 'constants'!
crossHair
	CrossHair == nil ifTrue: [
		CrossHair := self width: 16 height: 16 fromArray: #(
			16r0100 16r0100 16r0100 16r0100 16r0100 16r0100 16r0100 16rFFFE
			16r0100 16r0100 16r0100 16r0100 16r0100 16r0100 16r0100 0)].
	^CrossHair! !

!Cursor class methodsFor: 'accessing'!
current
	Current == nil ifTrue: [^self normal].
	^Current! !

!Cursor methodsFor: 'displaying'!
beCursor
	"Make the receiver, 16 by 16, the shape of the mouse's cursor."
	<primitive: 101>
	^self primitiveFailed!
show
	Current := self.
	self beCursor!
showWhile: aBlock
	"Show the receiver while aBlock runs, then the cursor there was."
	| old result |
	old := Cursor current.
	self show.
	result := aBlock value.
	old show.
	^result! !

!DisplayScreen class methodsFor: 'instance creation'!
screenExtent
	"The host's screen, or nil if it has none."
	<primitive: 130>
	^nil!
open
	"Make a Display as large as the screen, and show it."
	| extent |
	extent := self screenExtent.
	extent == nil ifTrue: [^nil].
	Display := self extent: extent.
	Display fillWhite.
	Display beDisplay.
	^Display! !

!DisplayScreen methodsFor: 'displaying'!
beDisplay
	"Make the receiver the Form the machine shows."
	<primitive: 102>
	^self primitiveFailed! !

!BitBlt class methodsFor: 'instance creation'!
toForm: aForm
	"A BitBlt storing into the whole of aForm, with no source and no
	halftone yet."
	^self basicNew setDestForm: aForm! !

!BitBlt methodsFor: 'accessing'!
destForm
	^destForm!
sourceForm: aForm
	sourceForm := aForm!
halftoneForm: aForm
	halftoneForm := aForm!
combinationRule: anInteger
	combinationRule := anInteger!
destOrigin: aPoint
	destX := aPoint x.
	destY := aPoint y!
destRect: aRectangle
	destX := aRectangle left.
	destY := aRectangle top.
	width := aRectangle width.
	height := aRectangle height!
sourceOrigin: aPoint
	sourceX := aPoint x.
	sourceY := aPoint y!
width: w height: h
	width := w.
	height := h!
clipRect
	^clipX @ clipY extent: clipWidth @ clipHeight!
clipRect: aRectangle
	clipX := aRectangle left.
	clipY := aRectangle top.
	clipWidth := aRectangle width.
	clipHeight := aRectangle height! !

!BitBlt methodsFor: 'copying'!
copyBits
	"Combine the source, through the halftone, into the destination
	rectangle, clipped, under the combination rule (Blue Book chapter 18)."
	<primitive: 96>
	^self primitiveFailed! !

!BitBlt methodsFor: 'line drawing'!
drawFrom: startPoint to: stopPoint
	"Copy the source (the pen's nib) at every point of the line, by
	Bresenham's steps."
	| x y x2 y2 dx dy sx sy err e2 |
	x := startPoint x.
	y := startPoint y.
	x2 := stopPoint x.
	y2 := stopPoint y.
	dx := (x2 - x) abs.
	dy := (y2 - y) abs negated.
	sx := x < x2 ifTrue: [1] ifFalse: [-1].
	sy := y < y2 ifTrue: [1] ifFalse: [-1].
	err := dx + dy.
	[destX := x.
	 destY := y.
	 self copyBits.
	 x = x2 and: [y = y2]] whileFalse: [
		e2 := err * 2.
		e2 >= dy ifTrue: [err := err + dy. x := x + sx].
		e2 <= dx ifTrue: [err := err + dx. y := y + sy]]! !

!BitBlt methodsFor: 'private'!
setDestForm: aForm
	destForm := aForm.
	sourceForm := nil.
	halftoneForm := nil.
	combinationRule := Form store.
	destX := 0.
	destY := 0.
	width := aForm width.
	height := aForm height.
	sourceX := 0.
	sourceY := 0.
	clipX := 0.
	clipY := 0.
	clipWidth := aForm width.
	clipHeight := aForm height! !

!Pen class methodsFor: 'instance creation'!
on: aForm
	^(self toForm: aForm) setPen!
new
	^self on: Display! !

!Pen methodsFor: 'drawing'!
place: aPoint
	location := aPoint!
location
	^location!
up
	penDown := false!
down
	penDown := true!
goto: aPoint
	penDown ifTrue: [self drawFrom: location to: aPoint].
	location := aPoint!
defaultNib: size
	"A square nib, size pixels on a side."
	sourceForm := Form width: size height: size.
	sourceForm fillBlack.
	width := size.
	height := size! !

!Pen methodsFor: 'private'!
setPen
	location := 0 @ 0.
	penDown := true.
	combinationRule := Form paint.
	self defaultNib: 1! !

!StrikeFont class methodsFor: 'instance creation'!
fromWords: anArray width: w height: h xTable: xs ascent: a first: firstCode
	^self new setGlyphs: (Form width: w height: h fromArray: anArray)
		xTable: xs height: h ascent: a first: firstCode!
default
	"Balloon's font: proportional, from Lantern's 5 by 9."
	Default == nil ifTrue: [Default := self balloon].
	^Default!
bold
	"The default font, made bold as Smalltalk-80 made its bold faces: each
	glyph over itself one pixel to the right, a column wider."
	Bold == nil ifTrue: [Bold := self default emboldened].
	^Bold!
emphasis: code
	"The default font in a face: code is the sum of 1 for bold, 2 for
	italic and 4 for large (twice the size); made from the default the
	first time each is wanted, as Smalltalk-80 derived its faces."
	| f |
	Faces == nil ifTrue: [Faces := Array new: 8].
	(Faces at: code + 1) == nil ifFalse: [^Faces at: code + 1].
	f := self default.
	(code bitAnd: 1) = 0 ifFalse: [f := self bold].
	(code bitAnd: 2) = 0 ifFalse: [f := f italicized].
	(code bitAnd: 4) = 0 ifFalse: [f := f magnified].
	Faces at: code + 1 put: f.
	^f! !

!StrikeFont methodsFor: 'accessing'!
height
	^height!
ascent
	^ascent!
glyphs
	^glyphs!
xTable
	^xTable!
characterWidth
	"The width of a typical character (an n), where one is wanted."
	^self widthOfCharacter: $n!
widthOfCharacter: aCharacter
	| i |
	i := aCharacter value - first + 1.
	(i < 1 or: [i >= xTable size]) ifTrue: [i := 63 - first + 1].
	^(xTable at: i + 1) - (xTable at: i)!
widthOf: aString
	| w |
	w := 0.
	aString do: [:c | w := w + (self widthOfCharacter: c)].
	^w! !

!StrikeFont methodsFor: 'displaying'!
displayString: aString on: aForm at: aPoint
	"Answer the point after the last character."
	^self displayString: aString on: aForm at: aPoint rule: Form store!
displayString: aString on: aForm at: aPoint rule: rule
	^self displayString: aString on: aForm at: aPoint clippingBox: aForm boundingBox rule: rule!
displayString: aString on: aForm at: aPoint clippingBox: aRectangle rule: rule
	"Copy each character's glyph from the font's strip, inside aRectangle;
	characters it has no glyph for show as a question mark, and a tab as a
	space."
	| bb i x w |
	bb := (BitBlt toForm: aForm)
		sourceForm: glyphs;
		combinationRule: rule;
		clipRect: aRectangle.
	x := aPoint x.
	aString do: [:c |
		i := c value = 9 ifTrue: [32 - first + 1] ifFalse: [c value - first + 1].
		(i < 1 or: [i >= xTable size]) ifTrue: [i := 63 - first + 1].
		w := (xTable at: i + 1) - (xTable at: i).
		bb sourceOrigin: (xTable at: i) @ 0;
			destOrigin: x @ aPoint y;
			width: w height: height;
			copyBits.
		x := x + w].
	^x @ aPoint y! !

!StrikeFont methodsFor: 'emphasis'!
emboldened
	"A copy whose glyphs are each ORed over themselves a pixel to the
	right: each one column wider."
	| xs strip x w |
	xs := Array new: xTable size.
	xs at: 1 put: 0.
	1 to: xTable size - 1 do: [:i |
		xs at: i + 1 put: (xs at: i) + (xTable at: i + 1) - (xTable at: i) + 1].
	strip := Form width: (xs at: xs size) height: height.
	1 to: xTable size - 1 do: [:i |
		x := xs at: i.
		w := (xTable at: i + 1) - (xTable at: i).
		strip copy: (x @ 0 extent: w @ height) from: (xTable at: i) @ 0 in: glyphs rule: Form paint.
		strip copy: (x + 1 @ 0 extent: w @ height) from: (xTable at: i) @ 0 in: glyphs rule: Form paint].
	^StrikeFont new setGlyphs: strip xTable: xs height: height ascent: ascent first: first!
italicized
	"A copy whose glyphs lean: each row moved right by a pixel for every
	four it is above the bottom, so two columns wider."
	| xs strip x w |
	xs := Array new: xTable size.
	xs at: 1 put: 0.
	1 to: xTable size - 1 do: [:i |
		xs at: i + 1 put: (xs at: i) + (xTable at: i + 1) - (xTable at: i) + 2].
	strip := Form width: (xs at: xs size) height: height.
	1 to: xTable size - 1 do: [:i |
		x := xs at: i.
		w := (xTable at: i + 1) - (xTable at: i).
		0 to: height - 1 do: [:row |
			strip copy: ((x + (height - 1 - row // 4)) @ row extent: w @ 1)
				from: (xTable at: i) @ row in: glyphs rule: Form paint]].
	^StrikeFont new setGlyphs: strip xTable: xs height: height ascent: ascent first: first!
magnified
	"A copy twice the size: each pixel two by two."
	| wide strip w |
	w := glyphs width.
	wide := Form width: w * 2 height: height.
	0 to: w - 1 do: [:c |
		wide copy: ((c * 2) @ 0 extent: 1 @ height) from: c @ 0 in: glyphs rule: Form paint.
		wide copy: ((c * 2 + 1) @ 0 extent: 1 @ height) from: c @ 0 in: glyphs rule: Form paint].
	strip := Form width: w * 2 height: height * 2.
	0 to: height - 1 do: [:r |
		strip copy: (0 @ (r * 2) extent: (w * 2) @ 1) from: 0 @ r in: wide rule: Form paint.
		strip copy: (0 @ (r * 2 + 1) extent: (w * 2) @ 1) from: 0 @ r in: wide rule: Form paint].
	^StrikeFont new setGlyphs: strip xTable: (xTable collect: [:x | x * 2]) height: height * 2 ascent: ascent * 2 first: first! !

!StrikeFont methodsFor: 'private'!
setGlyphs: aForm xTable: xs height: h ascent: a first: firstCode
	glyphs := aForm.
	xTable := xs.
	height := h.
	ascent := a.
	first := firstCode! !

!String methodsFor: 'displaying'!
displayOn: aForm at: aPoint
	^StrikeFont default displayString: self on: aForm at: aPoint!
displayAt: aPoint
	^self displayOn: Display at: aPoint! !

!InputSensor methodsFor: 'mouse'!
mousePoint
	<primitive: 90>
	^0 @ 0!
buttons
	"The book's bits: red (the left button) 4, yellow 2, blue 1."
	<primitive: 131>
	^0!
redButtonPressed
	^(self buttons bitAnd: 4) ~= 0!
yellowButtonPressed
	^(self buttons bitAnd: 2) ~= 0!
blueButtonPressed
	^(self buttons bitAnd: 1) ~= 0!
anyButtonPressed
	^self buttons ~= 0!
noButtonPressed
	^self buttons = 0!
waitNoButton
	[self anyButtonPressed] whileTrue: [System yield]! !

!InputSensor methodsFor: 'keyboard'!
keyboard
	"The next character typed, or nil."
	<primitive: 132>
	^nil!
eventCount
	"How many buttons have been pressed and keys typed, since the
	machine started: what the windows look at, to know whether anything
	has been done."
	<primitive: 159>
	^0! !

!InputSensor methodsFor: 'printing'!
printString
	^'an InputSensor'! !
