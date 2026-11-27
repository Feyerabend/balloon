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
StarTextLooks)."!

Object subclass: #StarText
	instanceVariableNames: 'string looks'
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
	instanceVariableNames: 'text start stop top lines pages undoText undoStart undoStop typing typingLook lastAction lastClick lastClickIndex medium printTop'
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
paragraphEndFrom: i
	"The line feed that ends the paragraph i is in."
	| j |
	j := i.
	[(string at: j) value = 10] whileFalse: [j := j + 1].
	^j!
alignAt: i
	"0 left, 1 centred, 2 right, 3 justified: the paragraph i is in."
	^(looks at: (self paragraphEndFrom: i)) // 16 \\ 4! !

!StarText methodsFor: 'copying'!
copy
	^StarText string: string copy looks: looks copy!
copyFrom: first to: last
	^StarText string: (string copyFrom: first to: last) looks: (looks copyFrom: first to: last)! !

!StarText methodsFor: 'editing'!
replaceFrom: first to: last with: aStarText
	"Characters first to last (none, if last is first - 1) give way to
	aStarText."
	string := (string copyFrom: 1 to: first - 1) , aStarText string , (string copyFrom: last + 1 to: string size).
	looks := (looks copyFrom: 1 to: first - 1) , aStarText looks , (looks copyFrom: last + 1 to: looks size)!
setString: aString looks: anArray
	string := aString.
	looks := anArray! !

!StarText methodsFor: 'printing'!
printString
	^'a StarText ' , string printString! !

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
		h := h max: (text faceAt: j) height.
		a := a max: (text faceAt: j) ascent].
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
		(text at: j) value = 9 ifFalse: [
			f displayString: s on: self medium at: x @ (base - f ascent) clippingBox: box rule: Form paint].
		(look bitAnd: 8) = 0 ifFalse: [self fill: (x @ (base + 1) extent: w @ 1) in: box].
		x := x + w.
		j := k + 1]!
splits: j in: aLine
	"Whether character j is drawn by itself: a tab, or a space that is
	widened."
	(text at: j) value = 9 ifTrue: [^true].
	^(text at: j) value = 32 and: [self isJustified: aLine]!
displaySelectionIn: box
	"Reverse the characters selected; with none, show the caret."
	| l p r x1 x2 |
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
	| anchor i now |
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
	choice := (PopUpMenu labels: #('again' 'undo' 'copy' 'cut' 'paste' 'select all')) startUp.
	choice = 1 ifTrue: [^self again].
	choice = 2 ifTrue: [^self undo].
	choice = 3 ifTrue: [^self copySelection].
	choice = 4 ifTrue: [^self cut].
	choice = 5 ifTrue: [^self paste].
	choice = 6 ifTrue: [^self selectAll]!
typed: aCharacter
	"A key: the Star's are commands; the rest edit."
	| code |
	code := aCharacter value.
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code].
	view topView controller takeFocus.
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
	"DELETE: the selection is gone. Answer whether there was one."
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
	text setString: undoText string looks: undoText looks.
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
	a == #paste ifTrue: [^self paste]! !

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
		l := (text lookAt: i) bitAnd: 255 - bit.
		text lookAt: i put: l + (on ifTrue: [bit] ifFalse: [0])]!
setAlign: n
	| last |
	last := text paragraphEndFrom: (stop - 1 max: start).
	start to: last do: [:i |
		(text at: i) value = 10 ifTrue: [text lookAt: i put: ((text lookAt: i) bitAnd: 15) + (n * 16)]]! !
