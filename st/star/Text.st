"Star documents (S2a): text with looks, laid out on pages as it would
print, and edited where it lies, as the Star's documents were.

A StarText is a String and, for each character, its look: the sum of 1
for bold, 2 for italic, 4 for large and 8 for underlined. A paragraph
ends with a line feed, and its alignment (0 left, 1 centred, 2 right, 3
justified, times 16) is kept in the look of that line feed, as Bravo and
Word kept a paragraph's properties in its mark. Every StarText ends with
a line feed: the mark of its last paragraph.

A StarDocumentController shows a StarText as pages, 336 by 432 pixels,
on a gray ground, and edits it: the caret and the selection, typing in
the look of the character before the caret, AGAIN, UNDO, DELETE, copy,
cut and paste; PROPS gives the looks of the selection (see
StarTextLooks).

A frame (S2c) is a picture in the text: a StarFrame, anchored by a
character of value 1 whose look is 256 times its place among the
text's frames. It is laid out as one large character, so it moves with
the text, is centred with its paragraph, and goes to the next page if it
does not fit. Click it to select it; click it again to draw in it.

A field (S3a, after VERK, the ABC 802's work processor, and the Canon
Cat before it) is anchored the same way: a StarField, with a name, a
formula and a format, showing its value. A formula is a Smalltalk
expression in which the names of the document's other fields are their
values, so a quote works itself out again when its price changes; the
numbers are Balloon's, exact."!

Object subclass: #StarText
	instanceVariableNames: 'string looks frames'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Text'!

Object subclass: #StarFrame
	instanceVariableNames: 'form tool border size'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Text'!

Object subclass: #StarField
	instanceVariableNames: 'name formula format value block blockKey'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Text'!

Object subclass: #StarFieldError
	instanceVariableNames: 'message'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Text'!

Object subclass: #StarTextLine
	instanceVariableNames: 'start stop end top height ascent left space extra'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Text'!

View subclass: #StarDocumentView
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Text'!

Controller subclass: #StarDocumentController
	instanceVariableNames: 'text start stop top lines pages undoText undoStart undoStop typing typingLook lastAction lastClick lastClickIndex medium printTop drawing'
	classVariableNames: 'Clipboard'
	poolDictionaries: ''
	category: 'Star-Text'!

!StarDocumentController class methodsFor: 'printing'!
pagesOf: aStarText
	"The pages of aStarText as they print, each a Form."
	| c pages |
	c := self new setText: aStarText.
	pages := OrderedCollection new.
	1 to: c pages do: [:p | pages add: (c pageImage: p)].
	^pages asArray! !

!StarText class methodsFor: 'instance creation'!
fromString: aString
	"aString in the plain look, its paragraphs to the left."
	| s |
	s := aString.
	(s isEmpty or: [(s at: s size) value ~= 10]) ifTrue: [s := s , (String with: Character lf)].
	^self string: s looks: (self looks: 0 size: s size)!
string: aString looks: anArray
	^self new setString: aString looks: anArray!
empty
	^self string: (String new: 0) looks: (Array new: 0)!
withFrame: aStarFrame
	"A text of one character: the anchor of aStarFrame, or of a
	StarField."
	^(self string: (String with: (Character value: 1)) looks: (Array with: 256))
		setFrames: (OrderedCollection with: aStarFrame)!
fromParagraphs: anArray
	"A text of paragraphs, each an Array of its words, its look and its
	alignment; in the words, what is between asterisks is bold too."
	| out looks bold look |
	out := WriteStream on: (String new: 1000).
	looks := WriteStream on: (Array new: 1000).
	anArray do: [:para |
		look := para at: 2.
		bold := 0.
		(para at: 1) do: [:c |
			c == $*
				ifTrue: [bold := 1 - bold]
				ifFalse: [out nextPut: c. looks nextPut: ((look bitOr: bold))]].
		out nextPut: Character lf.
		looks nextPut: look + ((para at: 3) * 16)].
	^self string: out contents looks: looks contents!
looks: aLook size: n
	| a |
	a := Array new: n.
	1 to: n do: [:i | a at: i put: aLook].
	^a! !

!StarText methodsFor: 'accessing'!
string
	^string!
looks
	^looks!
size
	^string size!
at: i
	^string at: i!
lookAt: i
	^looks at: i!
lookAt: i put: aLook
	^looks at: i put: aLook!
faceAt: i
	"The font character i is shown in."
	^StrikeFont emphasis: ((looks at: i) bitAnd: 7)!
isUnderlinedAt: i
	^((looks at: i) bitAnd: 8) ~= 0!
frames
	frames == nil ifTrue: [frames := OrderedCollection new].
	^frames!
isFrameAt: i
	^(string at: i) value = 1!
frameAt: i
	"The frame anchored at character i."
	^self frames at: (looks at: i) // 256!
paragraphEndFrom: i
	"The line feed that ends the paragraph i is in."
	| j |
	j := i.
	[(string at: j) value = 10] whileFalse: [j := j + 1].
	^j!
alignAt: i
	"0 left, 1 centred, 2 right, 3 justified: the paragraph i is in."
	^(looks at: (self paragraphEndFrom: i)) // 16 \\ 4! !

!StarText methodsFor: 'fields'!
anchored
	"The frames and fields anchored in the text, in its order."
	| out |
	out := OrderedCollection new.
	1 to: string size do: [:i | (string at: i) value = 1 ifTrue: [out add: (self frameAt: i)]].
	^out!
fields
	^self anchored select: [:o | o isField]!
recalculate
	"Each field's value, from its formula, in which the names of the
	other fields are their values: worked out as they are needed, so in
	the order they depend on each other; one that needs itself, round
	about, is an error. A field with no formula shows the value of one of
	its name that has."
	| cells values |
	cells := Dictionary new.
	self fields do: [:f |
		(f formula isEmpty or: [cells includesKey: f name]) ifFalse: [cells at: f name put: f]].
	values := Dictionary new.
	self fields do: [:f | f setValue: (self valueOf: f name in: cells values: values)]!
valueOf: aName in: cells values: values
	| f args result |
	(values includesKey: aName) ifTrue: [
		result := values at: aName.
		result == #working ifTrue: [^StarFieldError on: aName , ' needs itself'].
		^result].
	f := cells at: aName ifAbsent: [nil].
	f == nil ifTrue: [^nil].
	values at: aName put: #working.
	args := (f namesIn: cells) collect: [:n | self valueOf: n in: cells values: values].
	result := args detect: [:v | v isFieldError] ifNone: [nil].
	result == nil
		ifTrue: [result := f evaluateWith: args names: (f namesIn: cells)]
		ifFalse: ["the error of a field it uses, which says what is wrong" ^values at: aName put: result].
	values at: aName put: result.
	^result! !

!StarText methodsFor: 'copying'!
copy
	"A copy with copies of its frames: drawing in one is not drawing in
	the other."
	^(StarText string: string copy looks: looks copy) setFrames: self framesCopy!
copyFrom: first to: last
	^(StarText string: (string copyFrom: first to: last) looks: (looks copyFrom: first to: last))
		setFrames: self framesCopy!
framesCopy
	^(self frames collect: [:f | f duplicate]) asOrderedCollection! !

!StarText methodsFor: 'editing'!
replaceFrom: first to: last with: aStarText
	"Characters first to last (none, if last is first - 1) give way to
	aStarText."
	| new |
	new := aStarText looks copy.
	"its frames become the receiver's: anchored by their new places"
	1 to: new size do: [:i |
		(aStarText isFrameAt: i) ifTrue: [
			self frames addLast: (aStarText frameAt: i) duplicate.
			new at: i put: ((new at: i) bitAnd: 255) + (self frames size * 256)]].
	string := (string copyFrom: 1 to: first - 1) , aStarText string , (string copyFrom: last + 1 to: string size).
	looks := (looks copyFrom: 1 to: first - 1) , new , (looks copyFrom: last + 1 to: looks size)!
setString: aString looks: anArray
	string := aString.
	looks := anArray!
setFrames: aCollection
	frames := aCollection!
become: aStarText
	"Take on what aStarText holds: for UNDO, as the document keeps its
	text."
	string := aStarText string.
	looks := aStarText looks.
	frames := aStarText frames! !

!StarText methodsFor: 'printing'!
printString
	^'a StarText ' , string printString! !

!StarFrame class methodsFor: 'instance creation'!
new
	^super new setSize: 'Medium'!
on: aForm
	"A frame of a picture of its own size (a painting's)."
	^super new setForm: aForm! !

!StarFrame methodsFor: 'accessing'!
form
	^form!
width
	^form width!
height
	^form height!
extent
	^form extent!
tool
	"What the red button draws with: 'Pen', 'Line', 'Box' or 'Eraser'."
	tool == nil ifTrue: [^'Pen'].
	^tool!
tool: aString
	tool := aString!
border
	border == nil ifTrue: [^'On'].
	^border!
border: aString
	border := aString!
size
	"'Small', 'Medium' or 'Large': as wide as the text."
	^size!
size: aString
	self setSize: aString! !

!StarFrame methodsFor: 'in the text'!
isField
	^false!
isFrame
	^true!
lineAscent
	"It sits on the line's baseline."
	^form height!
lineHeight
	^form height + 3!
displayIn: aForm at: aPoint clippingBox: box screen: onScreen
	self displayOn: aForm at: aPoint clippingBox: box! !

!StarFrame methodsFor: 'drawing'!
pen
	"A pen on the picture, for the tool."
	| pen |
	pen := Pen on: form.
	self tool = 'Eraser'
		ifTrue: [pen defaultNib: 6. pen combinationRule: Form erase]
		ifFalse: [pen defaultNib: 1].
	^pen!
clear
	form fillWhite!
displayOn: aForm at: aPoint clippingBox: box
	"The picture, and its border if it has one."
	| r e |
	r := aPoint extent: form extent.
	(r intersects: box) ifFalse: [^self].
	aForm copy: (r intersect: box) from: (r intersect: box) origin - aPoint in: form rule: Form store.
	self border = 'On' ifTrue: [
		#(0 1 2 3) do: [:side |
			e := side = 0 ifTrue: [r origin extent: r width @ 1] ifFalse: [
				side = 1 ifTrue: [r left @ (r bottom - 1) extent: r width @ 1] ifFalse: [
				side = 2 ifTrue: [r origin extent: 1 @ r height] ifFalse: [(r right - 1) @ r top extent: 1 @ r height]]].
			(e intersects: box) ifTrue: [aForm fillBlack: (e intersect: box)]]]! !

!StarFrame methodsFor: 'copying'!
duplicate
	| f |
	f := StarFrame new.
	f tool: self tool; border: self border; setSize: size.
	f form copy: f form boundingBox from: 0 @ 0 in: form rule: Form store.
	^f! !

!StarFrame methodsFor: 'private'!
setForm: aForm
	form := aForm.
	size := 'Large'!
setSize: aString
	"A new size: the picture as it was, from its top left, cut or with
	white beside it."
	| old |
	old := form.
	size := aString.
	form := aString = 'Small' ifTrue: [Form width: 120 height: 80] ifFalse: [
		aString = 'Large' ifTrue: [Form width: 288 height: 180] ifFalse: [Form width: 200 height: 120]].
	form fillWhite.
	old == nil ifFalse: [form copy: form boundingBox from: 0 @ 0 in: old rule: Form store]! !

!StarField class methodsFor: 'instance creation'!
named: aString formula: formulaString format: formatString
	^self new name: aString; formula: formulaString; format: formatString; yourself! !

!StarField methodsFor: 'accessing'!
isField
	^true!
name
	name == nil ifTrue: [^''].
	^name!
name: aString
	name := aString!
formula
	"A Smalltalk expression; the names of other fields are their values.
	Empty: the field shows another of its name."
	formula == nil ifTrue: [^''].
	^formula!
formula: aString
	formula := aString.
	block := nil!
format
	"As ######.##: as many places, and as many after the point; or empty,
	for the value as it prints."
	format == nil ifTrue: [^''].
	^format!
format: aString
	format := aString!
value
	^value!
setValue: anObject
	value := anObject!
valueString
	"The value as it shows: in its format, a question mark for an error,
	stars if it does not fit."
	value isFieldError ifTrue: [^'?'].
	^self formatted: value!
valueDescription
	"For the property sheet: the value, or what is wrong."
	value isFieldError ifTrue: [^value message].
	^self valueString! !

!StarField methodsFor: 'evaluating'!
namesIn: cells
	"The names of fields that the formula uses: the words in it that are
	names in cells."
	"Not in a string, a comment, a symbol (#price) or a character ($p)."
	| names word in skip c |
	names := OrderedCollection new.
	word := WriteStream on: (String new: 16).
	in := nil.
	skip := false.
	(self formula , ' ') do: [:ch |
		c := ch.
		in notNil
			ifTrue: [c = in ifTrue: [in := nil]]
			ifFalse: [
				(c isLetter or: [c isDigit and: [word size > 0]])
					ifTrue: [word nextPut: c]
					ifFalse: [
						(word size > 0 and: [skip not and: [(cells includesKey: word contents) and: [(names includes: word contents) not]]])
							ifTrue: [names add: word contents].
						word := WriteStream on: (String new: 16).
						skip := c = $#.
						(c = $' or: [c = $"]) ifTrue: [in := c]]]].
	^names asArray!
evaluateWith: args names: names
	"The formula's value, the names in it bound to args: compiled once,
	as a block of those names, and run with an error answered rather
	than reported."
	| key source |
	key := self formula.
	names do: [:n | key := key , ' ' , n].
	(block == nil or: [blockKey ~= key]) ifTrue: [
		source := WriteStream on: (String new: 100).
		source nextPut: $[.
		names do: [:n | source nextPut: $:; nextPutAll: n; space].
		names isEmpty ifFalse: [source nextPut: $|].
		source space; nextPutAll: self formula; nextPut: $].
		block := Compiler failWith: [:msg | ^StarFieldError on: 'the formula: ' , msg]
			during: [Compiler evaluate: source contents].
		blockKey := key].
	^[block valueWithArguments: args asArray] ifError: [:msg | StarFieldError on: msg]! !

!StarField methodsFor: 'formatting'!
formatted: anObject
	| w d n s |
	anObject == nil ifTrue: [^''].
	anObject isString ifTrue: [^anObject].
	anObject isNumber ifFalse: [^anObject printString].
	self format isEmpty ifTrue: [
		anObject isInteger ifTrue: [^anObject printString].
		^anObject asFloat printString].
	w := self format size.
	d := (self format includes: $.)
		ifTrue: [self format size - (self format indexOf: $.)]
		ifFalse: [0].
	n := (anObject * (10 raisedTo: d)) rounded.
	s := n abs printString.
	[s size <= d] whileTrue: [s := '0' , s].
	d > 0 ifTrue: [s := (s copyFrom: 1 to: s size - d) , '.' , (s copyFrom: s size - d + 1 to: s size)].
	n < 0 ifTrue: [s := '-' , s].
	s size > w ifTrue: [^self repeat: $* times: w].
	^(self repeat: Character space times: w - s size) , s!
repeat: aCharacter times: n
	| s |
	s := String new: (n max: 0).
	1 to: s size do: [:i | s at: i put: aCharacter].
	^s! !

!StarField methodsFor: 'in the text'!
font
	^StrikeFont default!
width
	"As wide as its format, so that the paragraph does not break again
	when the value changes; or as its value."
	| w |
	w := self font widthOf: self valueString.
	self format isEmpty ifFalse: [w := w max: self format size * (self font widthOfCharacter: $0)].
	^w + 6!
extent
	^self width @ self lineHeight!
lineAscent
	^self font ascent + 1!
lineHeight
	^self font height + 2!
displayIn: aForm at: aPoint clippingBox: box screen: onScreen
	"The value, to the right; on the screen, between brackets, which do
	not print."
	| s x r |
	s := self valueString.
	x := aPoint x + self width - 3 - (self font widthOf: s).
	self font displayString: s on: aForm at: x @ (aPoint y + 1) clippingBox: box rule: Form paint.
	onScreen ifFalse: [^self].
	r := aPoint extent: self extent.
	#(1 2 3 4 5 6) do: [:k |
		self fill: aForm with: (k = 1 ifTrue: [r origin extent: 1 @ r height] ifFalse: [
			k = 2 ifTrue: [r origin extent: 3 @ 1] ifFalse: [
			k = 3 ifTrue: [r left @ (r bottom - 1) extent: 3 @ 1] ifFalse: [
			k = 4 ifTrue: [(r right - 1) @ r top extent: 1 @ r height] ifFalse: [
			k = 5 ifTrue: [(r right - 3) @ r top extent: 3 @ 1] ifFalse: [
			(r right - 3) @ (r bottom - 1) extent: 3 @ 1]]]]]) in: box]!
fill: aForm with: aRectangle in: box
	(aRectangle intersects: box) ifTrue: [aForm fillBlack: (aRectangle intersect: box)]! !

!StarField methodsFor: 'copying'!
duplicate
	^StarField named: self name formula: self formula format: self format! !

!StarFieldError class methodsFor: 'instance creation'!
on: aString
	^self new setMessage: aString! !

!StarFieldError methodsFor: 'accessing'!
message
	^message!
isFieldError
	^true!
printString
	^'error: ' , message! !

!StarFieldError methodsFor: 'private'!
setMessage: aString
	message := aString! !

!Object methodsFor: 'testing'!
isFieldError
	^false!
isFrame
	^false!
isButton
	^false! !

!StarTextLine methodsFor: 'accessing'!
start
	^start!
stop
	"The last character: a line feed, a space it broke after, or the
	last that fitted."
	^stop!
end
	"The last character that shows: not the spaces or line feed after it."
	^end!
top
	^top!
top: anInteger
	top := anInteger!
height
	^height!
ascent
	^ascent!
left
	"How far in from the left margin it begins: for a centred or a
	right-aligned line."
	^left!
space
	"The pixels added to each space, to justify the line."
	^space!
extra
	"How many of the spaces, from the left, get one more."
	^extra! !

!StarTextLine methodsFor: 'private'!
setStart: s stop: e end: last height: h ascent: a left: l space: sp extra: x
	start := s.
	stop := e.
	end := last.
	height := h.
	ascent := a.
	left := l.
	space := sp.
	extra := x! !

!StarDocumentView methodsFor: 'accessing'!
defaultControllerClass
	^StarDocumentController! !

!StarDocumentView methodsFor: 'displaying'!
displayView
	self controller displayView! !

!StarDocumentController methodsFor: 'accessing'!
text
	text == nil ifTrue: [
		text := model richText.
		start := stop := 1.
		top := 0].
	^text!
selectionText
	^self text copyFrom: start to: stop - 1!
setText: aStarText
	"For printing, with no view: the text to lay out."
	text := aStarText.
	start := stop := 1.
	top := 0!
selectFrom: first to: last
	self text.
	start := first.
	stop := last + 1.
	typingLook := nil! !

!StarDocumentController methodsFor: 'page'!
pageWidth
	^336!
pageHeight
	^432!
margin
	^24!
gap
	^10!
textWidth
	^self pageWidth - (2 * self margin)!
pageTop: p
	"Where page p begins, in pixels down the document."
	^self gap + (p - 1 * (self pageHeight + self gap))!
pageLeft
	printTop == nil ifFalse: [^0].
	^view frame left + ((view frame width - self pageWidth) // 2 max: 6)!
textLeft
	^self pageLeft + self margin!
screenY: docY
	printTop == nil ifFalse: [^docY - printTop].
	^view frame top + 1 + docY - top!
documentHeight
	^(self pageTop: self pages) + self pageHeight + self gap!
visibleHeight
	^view frame height - 2!
pages
	self lines.
	^pages! !

!StarDocumentController methodsFor: 'layout'!
lines
	"The lines, laid out on pages: a line that does not fit at the foot
	of a page begins the next."
	| i n line y page |
	lines == nil ifFalse: [^lines].
	self text.
	text recalculate.
	lines := OrderedCollection new.
	page := 1.
	y := (self pageTop: 1) + self margin.
	i := 1.
	n := text size.
	[i <= n] whileTrue: [
		line := self lineFrom: i.
		(y + line height > ((self pageTop: page) + self pageHeight - self margin)
			and: [y > ((self pageTop: page) + self margin)]) ifTrue: [
				page := page + 1.
				y := (self pageTop: page) + self margin].
		line top: y.
		lines add: line.
		y := y + line height.
		i := line stop + 1].
	pages := page.
	^lines!
lineFrom: first
	"The line that begins at first: as many words as fit, or a line feed."
	| x k c w space last end h a line align n gaps |
	x := 0.
	k := first.
	space := 0.
	last := nil.
	[last == nil] whileTrue: [
		c := text at: k.
		c value = 10
			ifTrue: [last := k]
			ifFalse: [
				w := self widthAt: k.
				(x + w > self textWidth and: [k > first and: [c value ~= 32]])
					ifTrue: [last := space > 0 ifTrue: [space] ifFalse: [k - 1]]
					ifFalse: [
						c value = 32 ifTrue: [space := k].
						x := x + w.
						k := k + 1]]].
	h := 0.
	a := 0.
	first to: last do: [:j |
		(text isFrameAt: j)
			ifTrue: [
				h := h max: (text frameAt: j) lineHeight.
				a := a max: (text frameAt: j) lineAscent]
			ifFalse: [
				h := h max: (text faceAt: j) height.
				a := a max: (text faceAt: j) ascent]].
	end := last.
	[end >= first and: [(text at: end) value = 10 or: [(text at: end) value = 32]]] whileTrue: [end := end - 1].
	w := 0.
	first to: end do: [:j | w := w + (self widthAt: j)].
	align := text alignAt: last.
	line := StarTextLine new.
	(align = 3 and: [(text at: last) value ~= 10])
		ifTrue: [
			n := 0.
			first to: end do: [:j | (text at: j) value = 32 ifTrue: [n := n + 1]].
			gaps := self textWidth - w max: 0.
			n = 0
				ifTrue: [line setStart: first stop: last end: end height: h + 2 ascent: a + 1 left: 0 space: 0 extra: 0]
				ifFalse: [line setStart: first stop: last end: end height: h + 2 ascent: a + 1 left: 0 space: gaps // n extra: gaps \\ n]]
		ifFalse: [
			line setStart: first stop: last end: end height: h + 2 ascent: a + 1
				left: (align = 1 ifTrue: [self textWidth - w // 2] ifFalse: [align = 2 ifTrue: [self textWidth - w] ifFalse: [0]])
				space: 0 extra: 0].
	^line!
widthAt: k
	| c |
	c := text at: k.
	c value = 10 ifTrue: [^0].
	c value = 9 ifTrue: [^24].
	c value = 1 ifTrue: [^(text frameAt: k) width + 2].
	^(text faceAt: k) widthOfCharacter: c!
isJustified: aLine
	^aLine space > 0 or: [aLine extra > 0]!
gapAfter: j count: n in: aLine
	"What a space adds, the nth in a justified line."
	(j <= aLine end and: [(text at: j) value = 32 and: [self isJustified: aLine]]) ifFalse: [^0].
	^aLine space + (n <= aLine extra ifTrue: [1] ifFalse: [0])!
xOf: index in: aLine
	"Pixels from the left margin to where character index begins."
	| x n |
	x := aLine left.
	n := 0.
	aLine start to: index - 1 do: [:j |
		(text at: j) value = 32 ifTrue: [n := n + 1].
		x := x + (self widthAt: j) + (self gapAfter: j count: n in: aLine)].
	^x!
lineAt: index
	^self lines detect: [:l | index <= l stop] ifNone: [self lines last]!
pointOf: index
	"The top left of the caret before character index, on the screen."
	| l |
	l := self lineAt: index.
	^(self textLeft + (self xOf: index in: l)) @ (self screenY: l top)!
indexAt: aPoint
	"The place between characters nearest aPoint."
	| y l x j px w n |
	y := aPoint y - (view frame top + 1) + top.
	l := self lines detect: [:each | y < (each top + each height)] ifNone: [self lines last].
	x := aPoint x - self textLeft.
	j := l start.
	px := l left.
	n := 0.
	[j <= l end and: [px + ((self widthAt: j) // 2) < x]] whileTrue: [
		(text at: j) value = 32 ifTrue: [n := n + 1].
		w := (self widthAt: j) + (self gapAfter: j count: n in: l).
		px := px + w.
		j := j + 1].
	^j!
relayOut
	lines := nil! !

!StarDocumentController methodsFor: 'displaying'!
displayView
	"The pages on a gray ground, the lines on them, and the selection."
	| box |
	box := view insideFrame.
	Display fill: box mask: Form lightGray.
	1 to: self pages do: [:p | self displayPage: p in: box].
	self lines do: [:l |
		((self screenY: l top) < box bottom and: [(self screenY: l top + l height) > box top]) ifTrue: [
			self displayLine: l in: box]].
	self displaySelectionIn: box!
medium
	"Where the lines are drawn: the Display, or a page being printed."
	medium == nil ifTrue: [^Display].
	^medium!
fill: aRectangle in: box
	(aRectangle intersects: box) ifTrue: [self medium fillBlack: (aRectangle intersect: box)]!
pageImage: p
	"Page p as it prints: a Form the size of the page, with the lines
	that are on it, and no selection."
	| form |
	form := Form width: self pageWidth height: self pageHeight.
	form fillWhite.
	medium := form.
	printTop := self pageTop: p.
	self lines do: [:l |
		(l top >= printTop and: [l top < (printTop + self pageHeight)]) ifTrue: [
			self displayLine: l in: form boundingBox]].
	medium := nil.
	printTop := nil.
	^form!
displayPage: p in: box
	| r |
	r := (self pageLeft @ (self screenY: (self pageTop: p))) extent: self pageWidth @ self pageHeight.
	(r intersects: box) ifFalse: [^self].
	Display fillWhite: (r intersect: box).
	self fill: (r origin extent: r width @ 1) in: box.
	self fill: (r left @ (r bottom - 1) extent: r width @ 1) in: box.
	self fill: (r origin extent: 1 @ r height) in: box.
	self fill: ((r right - 1) @ r top extent: 1 @ r height) in: box.
	"a shadow, below and to the right"
	self fill: ((r left + 3) @ r bottom extent: r width @ 2) in: box.
	self fill: (r right @ (r top + 3) extent: 2 @ r height) in: box!
displayLine: aLine in: box
	"Each run of one look, a word at a time where spaces are widened."
	| x base j k look f s w n |
	base := (self screenY: aLine top) + aLine ascent.
	x := self textLeft + aLine left.
	n := 0.
	j := aLine start.
	[j <= aLine end] whileTrue: [
		look := (text lookAt: j) bitAnd: 15.
		k := j.
		[k < aLine end
			and: [((text lookAt: k + 1) bitAnd: 15) = look
			and: [(self splits: k in: aLine) not
			and: [(self splits: k + 1 in: aLine) not]]]] whileTrue: [k := k + 1].
		f := text faceAt: j.
		s := text string copyFrom: j to: k.
		w := 0.
		j to: k do: [:i |
			(text at: i) value = 32 ifTrue: [n := n + 1].
			w := w + (self widthAt: i) + (self gapAfter: i count: n in: aLine)].
		(text isFrameAt: j)
			ifTrue: [
				(text frameAt: j) displayIn: self medium at: (x + 1) @ (base - (text frameAt: j) lineAscent)
					clippingBox: box screen: printTop == nil.
				(printTop == nil and: [drawing = j]) ifTrue: [self markDrawing: j in: box]]
			ifFalse: [
				(text at: j) value = 9 ifFalse: [
					f displayString: s on: self medium at: x @ (base - f ascent) clippingBox: box rule: Form paint].
				(look bitAnd: 8) = 0 ifFalse: [self fill: (x @ (base + 1) extent: w @ 1) in: box]].
		x := x + w.
		j := k + 1]!
splits: j in: aLine
	"Whether character j is drawn by itself: a tab, or a space that is
	widened."
	(text at: j) value = 9 ifTrue: [^true].
	(text at: j) value = 1 ifTrue: [^true].
	^(text at: j) value = 32 and: [self isJustified: aLine]!
displaySelectionIn: box
	"Reverse the characters selected; with none, show the caret; while
	drawing in a frame, neither."
	| l p r x1 x2 |
	drawing == nil ifFalse: [^self].
	start = stop ifTrue: [
		l := self lineAt: start.
		p := self pointOf: start.
		r := p extent: 1 @ l height.
		(r intersects: box) ifTrue: [Display reverse: (r intersect: box)].
		^self].
	self lines do: [:each |
		(each stop >= start and: [each start < stop]) ifTrue: [
			x1 := self xOf: (start max: each start) in: each.
			x2 := stop > each stop
				ifTrue: [(self xOf: each end + 1 in: each) + 4]
				ifFalse: [self xOf: stop in: each].
			x2 <= x1 ifTrue: [x2 := x1 + 4].
			r := ((self textLeft + x1) @ (self screenY: each top)) corner: ((self textLeft + x2) @ (self screenY: each top + each height)).
			(r intersects: box) ifTrue: [Display reverse: (r intersect: box)]]]!
show
	(Display == nil or: [view frame == nil]) ifTrue: [^self].
	(view isVisible or: [ScheduledControllers == nil])
		ifTrue: [view display]
		ifFalse: [ScheduledControllers redisplay: view]! !

!StarDocumentController methodsFor: 'scrolling'!
scrollFractions
	| d |
	d := self documentHeight.
	d <= self visibleHeight ifTrue: [^nil].
	^Array with: top * 1000 // d with: self visibleHeight * 1000 // d!
scrollToFraction: thousandths
	top := self keepTop: (thousandths max: 0) * self documentHeight // 1000.
	self show!
scrollBy: n
	top := self keepTop: top + (n * 11).
	self show!
pageLines
	^self visibleHeight // 11 - 1 max: 1!
keepTop: y
	^(y min: self documentHeight - self visibleHeight) max: 0!
scrollToSelection
	| l |
	view frame == nil ifTrue: [^self].
	l := self lineAt: stop.
	l top < top ifTrue: [top := l top - 6].
	l top + l height > (top + self visibleHeight) ifTrue: [top := l top + l height - self visibleHeight + 6].
	top := self keepTop: top! !

!StarDocumentController methodsFor: 'control'!
controlInitialize
	self text!
isControlActive
	^(self viewHasCursor or: [self scrollBarHasCursor]) and: [self windowIsOpen]!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	(self scrollBarHasCursor and: [Sensor redButtonPressed]) ifTrue: [^self scrollActivity].
	Sensor redButtonPressed ifTrue: [^self selectWithMouse].
	Sensor yellowButtonPressed ifTrue: [^self yellowButtonActivity].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
selectWithMouse
	"Red button: put the caret, or drag a selection; a second click
	soon after, at the same place, selects the word."
	| anchor i now k |
	k := self frameAt: Sensor mousePoint.
	k == nil ifFalse: [^self frameButton: k].
	self stopDrawing.
	anchor := self indexAt: Sensor mousePoint.
	now := System millisecondClock.
	typing := false.
	typingLook := nil.
	(lastClick notNil and: [(now - lastClick) abs < 400 and: [lastClickIndex = anchor]]) ifTrue: [
		lastClick := nil.
		self selectWordAt: anchor.
		self show.
		^Sensor waitNoButton].
	lastClick := now.
	lastClickIndex := anchor.
	start := stop := anchor.
	self show.
	[Sensor redButtonPressed] whileTrue: [
		i := self indexAt: Sensor mousePoint.
		((i min: anchor) = start and: [(i max: anchor) = stop]) ifFalse: [
			start := i min: anchor.
			stop := i max: anchor.
			self show].
		System yield]!
selectWordAt: index
	| first last |
	first := index.
	[first > 1 and: [(text at: first - 1) isLetter or: [(text at: first - 1) isDigit]]] whileTrue: [first := first - 1].
	last := index.
	[last < text size and: [(text at: last) isLetter or: [(text at: last) isDigit]]] whileTrue: [last := last + 1].
	start := first.
	stop := last!
yellowButtonActivity
	| choice |
	typing := false.
	choice := (PopUpMenu labels: #('again' 'undo' 'copy' 'cut' 'paste' 'select all' 'new frame' 'new field' 'new button')) startUp.
	choice = 1 ifTrue: [^self again].
	choice = 2 ifTrue: [^self undo].
	choice = 3 ifTrue: [^self copySelection].
	choice = 4 ifTrue: [^self cut].
	choice = 5 ifTrue: [^self paste].
	choice = 6 ifTrue: [^self selectAll].
	choice = 7 ifTrue: [^self insertFrame].
	choice = 8 ifTrue: [^self insertField].
	choice = 9 ifTrue: [^self insertButton]!
typed: aCharacter
	"A key: the Star's are commands; the rest edit."
	| code |
	code := aCharacter value.
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code].
	view topView controller takeFocus.
	drawing == nil ifFalse: [
		"while drawing, keys do not type over the frame"
		code = 27 ifTrue: [self stopDrawing].
		^self].
	(code >= 32 and: [code < 127]) ifTrue: [^self type: (String with: aCharacter)].
	code = 13 ifTrue: [^self type: (String with: Character lf)].
	code = 9 ifTrue: [^self type: (String with: Character tab)].
	typing := false.
	(code = 8 or: [code = 127]) ifTrue: [^self backspace].
	code = 27 ifTrue: [^self selectAll].
	code = 28 ifTrue: [^self moveCaret: -1].
	code = 29 ifTrue: [^self moveCaret: 1].
	code = 30 ifTrue: [^self moveCaretLines: -1].
	code = 31 ifTrue: [^self moveCaretLines: 1].
	code = 17 ifTrue: [^self scrollBy: -3].
	code = 18 ifTrue: [^self scrollBy: 3].
	code = 26 ifTrue: [^self undo].
	code = 3 ifTrue: [^self copySelection].
	code = 24 ifTrue: [^self cut].
	code = 22 ifTrue: [^self paste]! !

!StarDocumentController methodsFor: 'editing'!
typingLook
	"The look of what is typed: one chosen by PROPS with nothing
	selected, else that of the character before the caret."
	typingLook == nil ifFalse: [^typingLook].
	(start > 1 and: [(text at: start - 1) value ~= 10]) ifTrue: [^(text lookAt: start - 1) bitAnd: 15].
	^(text lookAt: start) bitAnd: 15!
lookText: aString
	"aString in the typing look; a line feed ends a paragraph aligned as
	the one it is typed in."
	| looks look |
	look := self typingLook.
	looks := StarText looks: look size: aString size.
	aString doWithIndex: [:c :i |
		c value = 10 ifTrue: [looks at: i put: look + ((text alignAt: start) * 16)]].
	^StarText string: aString looks: looks!
type: aString
	"Typing: a run of it is one thing to undo, and to do AGAIN."
	| t |
	t := self lookText: aString.
	(typing == true and: [lastAction notNil and: [(lastAction at: 1) == #type]])
		ifFalse: [typing := false. lastAction := Array with: #type with: ''].
	self replaceWith: t.
	typing := true.
	lastAction at: 2 put: (lastAction at: 2) , aString!
replaceWith: aStarText
	"The selection gives way to aStarText, and the caret goes after it."
	typing == true ifFalse: [self rememberForUndo].
	text replaceFrom: start to: stop - 1 with: aStarText.
	start := stop := start + aStarText size.
	self textChanged!
textChanged
	lines := nil.
	self scrollToSelection.
	self show!
rememberForUndo
	undoText := text copy.
	undoStart := start.
	undoStop := stop!
backspace
	start = stop ifTrue: [
		start > 1 ifFalse: [^self].
		start := start - 1].
	typingLook := nil.
	self replaceWith: StarText empty!
deleteSelection
	"DELETE: the selection is gone, or while drawing in a frame, its
	picture. Answer whether there was one."
	drawing == nil ifFalse: [self clearFrame. ^true].
	start = stop ifTrue: [^false].
	typing := false.
	self replaceWith: StarText empty.
	lastAction := Array with: #delete.
	^true!
selectAll
	start := 1.
	stop := text size.
	typingLook := nil.
	self show!
moveCaret: n
	| i |
	i := start = stop ifTrue: [start + n] ifFalse: [n < 0 ifTrue: [start] ifFalse: [stop]].
	start := stop := (i max: 1) min: text size.
	typingLook := nil.
	self scrollToSelection.
	self show!
moveCaretLines: n
	| l k p |
	l := self lineAt: start.
	k := (self lines indexOf: l) + n.
	(k between: 1 and: self lines size) ifFalse: [^self].
	p := self pointOf: start.
	start := stop := self indexAt: p x @ ((self screenY: (self lines at: k) top) + 1).
	typingLook := nil.
	self scrollToSelection.
	self show!
copySelection
	Clipboard := self selectionText!
cut
	start = stop ifTrue: [^self].
	self copySelection.
	typing := false.
	self replaceWith: StarText empty!
paste
	Clipboard == nil ifTrue: [^self].
	typing := false.
	self replaceWith: Clipboard copy.
	lastAction := Array with: #paste! !

!StarDocumentController methodsFor: 'again and undo'!
canUndo
	^undoText notNil!
undo
	"Put back the text as it was before the last change; UNDO again
	puts the change back."
	| t s1 s2 |
	undoText == nil ifTrue: [^self].
	t := text copy.
	s1 := start.
	s2 := stop.
	text become: undoText.
	start := undoStart.
	stop := undoStop.
	undoText := t.
	undoStart := s1.
	undoStop := s2.
	typing := false.
	typingLook := nil.
	self textChanged!
canAgain
	^lastAction notNil!
again
	"The last thing done, again, at the selection: the same typing, the
	same looks, DELETE or paste."
	| a |
	lastAction == nil ifTrue: [^self].
	a := lastAction at: 1.
	typing := false.
	a == #type ifTrue: [^self replaceWith: (self lookText: (lastAction at: 2))].
	a == #looks ifTrue: [^self changeLooks: (lastAction at: 2)].
	a == #delete ifTrue: [^self deleteSelection].
	a == #paste ifTrue: [^self paste].
	a == #frame ifTrue: [^self insertFrame]! !

!StarDocumentController methodsFor: 'looks'!
lookValue: aSymbol
	"What the property sheet shows: the look of the first character
	selected, or of what will be typed."
	| l bit |
	aSymbol == #align ifTrue: [^#('Left' 'Center' 'Right' 'Justify') at: (text alignAt: start) + 1].
	l := start = stop ifTrue: [self typingLook] ifFalse: [text lookAt: start].
	bit := self bitOf: aSymbol.
	aSymbol == #size ifTrue: [^(l bitAnd: bit) = 0 ifTrue: ['Regular'] ifFalse: ['Large']].
	^(l bitAnd: bit) = 0 ifTrue: ['Off'] ifFalse: ['On']!
bitOf: aSymbol
	aSymbol == #bold ifTrue: [^1].
	aSymbol == #italic ifTrue: [^2].
	aSymbol == #size ifTrue: [^4].
	aSymbol == #underline ifTrue: [^8].
	^0!
changeLooks: pairs
	"Property and value pairs, from a property sheet: to the selection,
	or with none, to what is typed next; the alignment to each paragraph
	the selection is in. One thing to undo, and to do AGAIN."
	typing := false.
	self rememberForUndo.
	pairs do: [:p | self setLook: (p at: 1) to: (p at: 2)].
	lastAction := Array with: #looks with: pairs.
	self textChanged!
setLook: aSymbol to: aValue
	| bit on l |
	aSymbol == #align ifTrue: [^self setAlign: (#('Left' 'Center' 'Right' 'Justify') indexOf: aValue) - 1].
	bit := self bitOf: aSymbol.
	on := aValue = 'On' or: [aValue = 'Large'].
	start = stop ifTrue: [
		typingLook := (self typingLook bitAnd: 15 - bit) + (on ifTrue: [bit] ifFalse: [0]).
		^self].
	start to: stop - 1 do: [:i |
		l := text lookAt: i.
		l := l - (l bitAnd: bit).
		text lookAt: i put: l + (on ifTrue: [bit] ifFalse: [0])]!
setAlign: n
	| last |
	last := text paragraphEndFrom: (stop - 1 max: start).
	start to: last do: [:i |
		(text at: i) value = 10 ifTrue: [text lookAt: i put: ((text lookAt: i) bitAnd: 15) + (n * 16)]]! !

!StarDocumentController methodsFor: 'frames'!
insertFrame
	"A new frame, where the selection was, and selected: click it again
	to draw in it."
	typing := false.
	self stopDrawing.
	self replaceWith: (StarText withFrame: StarFrame new).
	start := start - 1.
	lastAction := Array with: #frame.
	self show.
	self say: 'A new frame: click it to draw in it; PROPS for its tool, size and border.'!
frameAt: aPoint
	"The anchor of the frame aPoint is in, or nil."
	| y |
	y := aPoint y - (view frame top + 1) + top.
	self lines do: [:l |
		(y >= l top and: [y < (l top + l height)]) ifTrue: [
			l start to: l end do: [:j |
				((text isFrameAt: j) and: [(self frameRect: j) containsPoint: aPoint]) ifTrue: [^j]]]].
	^nil!
frameRect: k
	"Where the picture of the frame anchored at k is, on the screen."
	| l |
	l := self lineAt: k.
	^((self textLeft + (self xOf: k in: l) + 1) @ ((self screenY: l top) + l ascent - (text frameAt: k) lineAscent))
		extent: (text frameAt: k) extent!
frameButton: k
	"The red button on a frame: the first click selects it, the next
	draws in it."
	typing := false.
	typingLook := nil.
	(text frameAt: k) isField ifTrue: [^self fieldButton: k].
	(text frameAt: k) isButton ifTrue: [^self buttonButton: k].
	drawing = k ifTrue: [^self drawIn: k].
	(start = k and: [stop = (k + 1)]) ifTrue: [
		drawing := k.
		Sensor waitNoButton.
		self show.
		^self say: 'Drawing with the ' , (text frameAt: k) tool , ': drag in the frame. PROPS: its tool, size and border. Click outside it to stop.'].
	self stopDrawing.
	start := k.
	stop := k + 1.
	Sensor waitNoButton.
	self show.
	self say: 'A frame is selected: click it again to draw in it.'!
drawIn: k
	"One stroke of the frame's tool, while the red button is down."
	| f r pen p q |
	f := text frameAt: k.
	r := self frameRect: k.
	self rememberForUndo.
	pen := f pen.
	p := Sensor mousePoint - r origin.
	pen place: p.
	(f tool = 'Pen' or: [f tool = 'Eraser'])
		ifTrue: [
			pen goto: p.
			[Sensor redButtonPressed] whileTrue: [
				q := Sensor mousePoint - r origin.
				q = p ifFalse: [
					pen goto: q.
					p := q.
					self showFrame: k].
				System yield]]
		ifFalse: [
			[Sensor redButtonPressed] whileTrue: [System yield].
			q := Sensor mousePoint - r origin.
			f tool = 'Line'
				ifTrue: [pen goto: q]
				ifFalse: [pen goto: q x @ p y; goto: q; goto: p x @ q y; goto: p]].
	lastAction := nil.
	self showFrame: k!
showFrame: k
	"Draw the frame again, alone, as the strokes go on."
	| box |
	box := view insideFrame.
	(text frameAt: k) displayIn: Display at: (self frameRect: k) origin clippingBox: box screen: true.
	self markDrawing: k in: box!
markDrawing: k in: box
	"A frame being drawn in has a thick border outside it."
	| r e |
	r := (self frameRect: k) expandBy: 3.
	#(0 1 2 3) do: [:side |
		e := side = 0 ifTrue: [r origin extent: r width @ 2] ifFalse: [
			side = 1 ifTrue: [r left @ (r bottom - 2) extent: r width @ 2] ifFalse: [
			side = 2 ifTrue: [r origin extent: 2 @ r height] ifFalse: [(r right - 2) @ r top extent: 2 @ r height]]].
		self fill: e in: box]!
stopDrawing
	drawing == nil ifTrue: [^self].
	drawing := nil.
	self show!
isDrawing
	^drawing notNil!
drawingFrame
	drawing == nil ifTrue: [^nil].
	^text frameAt: drawing!
selectedFrame
	"The frame being drawn in, or the one selected alone, or nil."
	drawing == nil ifFalse: [^text frameAt: drawing].
	(stop = (start + 1) and: [(text isFrameAt: start) and: [(text frameAt: start) isFrame]]) ifTrue: [
		^text frameAt: start].
	^nil!
changeFrame: pairs
	"Property and value pairs from the frame's sheet: one thing to undo."
	| f |
	f := self selectedFrame.
	f == nil ifTrue: [^self].
	self rememberForUndo.
	"the frame in the text now, not the copy kept for UNDO"
	pairs do: [:p | f perform: ((p at: 1) asString , ':') asSymbol with: (p at: 2)].
	self textChanged!
clearFrame
	"DELETE while drawing: the picture is blank."
	self rememberForUndo.
	self drawingFrame clear.
	self show!
say: aString
	ScheduledControllers desktop say: aString! !

!StarDocumentController methodsFor: 'buttons'!
buttonButton: k
	"The red button on a button: on a card being edited, the first click
	selects it and the next opens its sheet, as for a field; else it is
	pressed."
	| r |
	self stopDrawing.
	((model respondsTo: #isEditing) and: [model isEditing]) ifTrue: [
		Sensor waitNoButton.
		(start = k and: [stop = (k + 1)]) ifTrue: [^model starPropsIn: view topView controller].
		start := k.
		stop := k + 1.
		self show.
		^self say: 'The button ' , (text frameAt: k) label , ': click it again, or PROPS, for its sheet.'].
	r := self frameRect: k.
	Display reverse: r.
	Sensor waitNoButton.
	Display reverse: r.
	(r containsPoint: Sensor mousePoint) ifTrue: [(text frameAt: k) pressOn: model]!
selectedButton
	(stop = (start + 1) and: [(text isFrameAt: start) and: [(text frameAt: start) isButton]]) ifTrue: [
		^text frameAt: start].
	^nil!
hasSelection
	^start ~= stop!
insertButton
	"A new button, where the selection was, selected, and its sheet open."
	typing := false.
	self stopDrawing.
	self replaceWith: (StarText withFrame: (StarButton label: 'Button' target: '')).
	start := start - 1.
	self show.
	model starPropsIn: view topView controller!
changeButton: pairs
	| b |
	b := self selectedButton.
	b == nil ifTrue: [^self].
	self rememberForUndo.
	pairs do: [:p | b perform: ((p at: 1) asString , ':') asSymbol with: (p at: 2)].
	self textChanged! !

!StarDocumentController methodsFor: 'fields'!
insertField
	"A new field, where the selection was, selected, and its property
	sheet open, to give it a name and a formula."
	| n |
	typing := false.
	self stopDrawing.
	n := 1.
	[(text fields detect: [:f | f name = ('field' , n printString)] ifNone: [nil]) notNil] whileTrue: [n := n + 1].
	self replaceWith: (StarText withFrame: (StarField named: 'field' , n printString formula: '' format: '')).
	start := start - 1.
	self show.
	model starPropsIn: view topView controller!
fieldButton: k
	"The red button on a field: the first click selects it, the next
	opens its property sheet."
	self stopDrawing.
	Sensor waitNoButton.
	(start = k and: [stop = (k + 1)]) ifTrue: [^model starPropsIn: view topView controller].
	start := k.
	stop := k + 1.
	self show.
	self say: 'The field ' , (text frameAt: k) name , ' = ' , (text frameAt: k) formula , ': click it again, or PROPS, for its sheet.'!
selectedField
	(stop = (start + 1) and: [(text isFrameAt: start) and: [(text frameAt: start) isField]]) ifTrue: [
		^text frameAt: start].
	^nil!
changeField: pairs
	"From the field's sheet: its name, formula and format. A name is a
	word that begins with a letter, as a Smalltalk variable's."
	| f n |
	f := self selectedField.
	f == nil ifTrue: [^self].
	pairs do: [:p |
		((p at: 1) == #name and: [(self isName: (p at: 2)) not]) ifTrue: [
			^self say: (p at: 2) printString , ' is not a name: a letter, then letters and digits.']].
	self rememberForUndo.
	pairs do: [:p | f perform: ((p at: 1) asString , ':') asSymbol with: (p at: 2)].
	self textChanged!
isName: aString
	aString isEmpty ifTrue: [^false].
	(aString at: 1) isLetter ifFalse: [^false].
	(#('self' 'super' 'nil' 'true' 'false' 'thisContext') includes: aString) ifTrue: [^false].
	^(aString detect: [:c | (c isLetter or: [c isDigit]) not] ifNone: [nil]) == nil! !
