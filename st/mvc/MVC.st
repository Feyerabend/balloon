"Model-View-Controller, after Smalltalk-80 (the Orange Book, and
Krasner and Pope's description of 1988): a model holds the data, a view
shows it, a controller reads the mouse and keyboard for the view. A
StandardSystemView is a window, with a label bar; ScheduledControllers,
the ControlManager, gives the mouse to the window under it, a frame at a
time. The red (left) button selects, the yellow (middle, or Option with
the left) brings up a menu of what to do with the selection, the blue
(right, or Control with the left) a menu of what to do with the window."!

Object subclass: #StringHolder
	instanceVariableNames: 'contents'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Support'!

Object subclass: #View
	instanceVariableNames: 'model controller superView subViews frame'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

View subclass: #StandardSystemView
	instanceVariableNames: 'label'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

View subclass: #TextView
	instanceVariableNames: 'aspect change selection'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Text'!

Object subclass: #Controller
	instanceVariableNames: 'model view'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

Controller subclass: #StandardSystemController
	instanceVariableNames: 'open'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

Controller subclass: #TextController
	instanceVariableNames: 'text start stop top starts'
	classVariableNames: 'Clipboard'
	poolDictionaries: ''
	category: 'Interface-Text'!

View subclass: #ListView
	instanceVariableNames: 'listSelector selectionSelector changeSelector menuSelector top'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Lists'!

Controller subclass: #ListController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Lists'!

Controller subclass: #ScreenController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

Object subclass: #PopUpMenu
	instanceVariableNames: 'labels frame saved selection'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Menus'!

Object subclass: #ControlManager
	instanceVariableNames: 'controllers active screenController recovery unsaved lastActivity uiProcess pending'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

!StringHolder class methodsFor: 'instance creation'!
on: aString
	^self new contents: aString! !

!StringHolder methodsFor: 'accessing'!
contents
	contents == nil ifTrue: [^''].
	^contents!
contents: aString
	contents := aString.
	self changed: #contents! !

!View methodsFor: 'accessing'!
model
	^model!
model: aModel
	model == nil ifFalse: [model removeDependent: self].
	model := aModel.
	model == nil ifFalse: [model addDependent: self]!
controller
	controller == nil ifTrue: [
		controller := self defaultControllerClass new.
		controller model: model view: self].
	^controller!
defaultControllerClass
	^Controller!
frame
	^frame!
frame: aRectangle
	frame := aRectangle!
insideFrame
	^frame insetBy: 1!
superView
	^superView!
superView: aView
	superView := aView!
subViews
	subViews == nil ifTrue: [subViews := OrderedCollection new].
	^subViews!
topView
	superView == nil ifTrue: [^self].
	^superView topView! !

!View methodsFor: 'subviews'!
addSubView: aView
	self subViews add: aView.
	aView superView: self!
subViewAt: aPoint
	self subViews do: [:v | (v containsPoint: aPoint) ifTrue: [^v]].
	^nil! !

!View methodsFor: 'testing'!
containsPoint: aPoint
	^frame containsPoint: aPoint!
isVisible
	"Whether the receiver's window is the front one, the only one whose
	views may draw on the Display whenever they like."
	ScheduledControllers == nil ifTrue: [^false].
	^ScheduledControllers isFront: self topView! !

!View methodsFor: 'displaying'!
display
	self displayBorder.
	self displayView.
	self subViews do: [:v | v display]!
displayBorder
	Display fillWhite: frame.
	Display border: frame width: 1!
displayView
	^self! !

!View methodsFor: 'moving'!
moveBy: delta
	frame := frame translateBy: delta.
	self subViews do: [:v | v moveBy: delta]! !

!View methodsFor: 'releasing'!
release
	self model: nil.
	self subViews do: [:v | v release]! !

!StandardSystemView class methodsFor: 'instance creation'!
label: aString frame: aRectangle
	^self new setLabel: aString frame: aRectangle! !

!StandardSystemView methodsFor: 'accessing'!
label
	^label!
labelFrame
	^frame origin extent: frame width @ self labelHeight!
contentsFrame
	^(frame origin + (0 @ self labelHeight)) corner: frame corner!
labelHeight
	^StrikeFont default height + 4!
defaultControllerClass
	^StandardSystemController! !

!StandardSystemView methodsFor: 'subviews'!
addSubView: aView
	"One view fills the window, below the label."
	super addSubView: aView.
	aView frame: (self contentsFrame insetBy: 1)!
addSubView: aView in: aRectangle
	"A view in a part of the window, below the label: aRectangle is in
	hundredths of its width and height."
	| c box |
	super addSubView: aView.
	c := self contentsFrame insetBy: 1.
	box := ((c left + (c width * aRectangle left // 100)) @ (c top + (c height * aRectangle top // 100)))
		corner: ((c left + (c width * aRectangle right // 100)) @ (c top + (c height * aRectangle bottom // 100))).
	"neighbouring panes share their border"
	aRectangle right < 100 ifTrue: [box := box origin corner: (box right + 1) @ box bottom].
	aRectangle bottom < 100 ifTrue: [box := box origin corner: box right @ (box bottom + 1)].
	aView frame: box! !

!StandardSystemView methodsFor: 'displaying'!
displayBorder
	| bar textEnd |
	Display fillWhite: frame.
	Display border: frame width: 2.
	bar := self labelFrame.
	Display fillBlack: bar.
	"the label, white on black, and stripes after it, as on the Star"
	StrikeFont default displayString: label on: Display at: bar origin + (8 @ 2)
		clippingBox: bar rule: Form erase.
	textEnd := bar left + 16 + (StrikeFont default widthOf: label).
	textEnd < (bar right - 8) ifTrue: [
		bar top + 4 to: bar bottom - 5 by: 3 do: [:y |
			Display fill: (textEnd @ y corner: (bar right - 8) @ (y + 1)) rule: Form erase mask: Form black]]! !

!StandardSystemView methodsFor: 'moving'!
moveTo: aPoint
	self moveBy: aPoint - frame origin! !

!StandardSystemView methodsFor: 'private'!
setLabel: aString frame: aRectangle
	label := aString.
	frame := aRectangle! !

!TextView class methodsFor: 'instance creation'!
on: aModel
	^self on: aModel aspect: #contents change: #contents:!
on: aModel aspect: getSelector change: setSelector
	"A view of the text the model answers to getSelector; accepting it
	sends setSelector with the text. The model's changed: getSelector
	shows it again."
	^self new setAspect: getSelector change: setSelector; model: aModel; yourself!
on: aModel aspect: getSelector change: setSelector selection: selectionSelector
	"As on:aspect:change:, and the model answers to selectionSelector
	what to select when the text is shown: an Array, first and last
	index, or nil."
	^(self on: aModel aspect: getSelector change: setSelector) setSelection: selectionSelector; yourself! !

!TextView methodsFor: 'accessing'!
defaultControllerClass
	^TextController!
modelText
	| t |
	t := model perform: aspect.
	t == nil ifTrue: [^''].
	^t!
acceptText: aString
	change == nil ifFalse: [model perform: change with: aString]!
selectionInterval
	selection == nil ifTrue: [^nil].
	^model perform: selection! !

!TextView methodsFor: 'displaying'!
displayView
	self controller displayText! !

!TextView methodsFor: 'updating'!
update: aParameter
	aParameter == aspect ifTrue: [self controller contentsChanged]! !

!TextView methodsFor: 'private'!
setAspect: getSelector change: setSelector
	aspect := getSelector.
	change := setSelector!
setSelection: aSelector
	selection := aSelector! !

!ListView class methodsFor: 'instance creation'!
on: aModel list: listSel selected: selectionSel changeSelected: changeSel menu: menuSel
	"A view of the list the model answers to listSel, of which the item
	at the index the model answers to selectionSel is selected; choosing
	an item sends changeSel with its index (0 for none), and the yellow
	button's menu is the Array of label and selector pairs the model
	answers to menuSel."
	^self new setList: listSel selected: selectionSel change: changeSel menu: menuSel; model: aModel; yourself! !

!ListView methodsFor: 'accessing'!
defaultControllerClass
	^ListController!
list
	| l |
	l := model perform: listSelector.
	l == nil ifTrue: [^#()].
	^l!
selection
	^model perform: selectionSelector!
menu
	menuSelector == nil ifTrue: [^nil].
	^model perform: menuSelector!
choose: index
	model perform: changeSelector with: index!
lineHeight
	^StrikeFont default height!
visibleLines
	^(frame height - 4) // self lineHeight max: 1!
top
	top == nil ifTrue: [top := 1].
	^top!
scroll: lines
	top := (self top + lines min: self list size - self visibleLines + 1) max: 1.
	self show!
show
	"Draw the receiver: at once if its window is in front, else behind
	the windows in front of it."
	(self isVisible or: [ScheduledControllers == nil])
		ifTrue: [self display]
		ifFalse: [ScheduledControllers redisplay: self]!
indexAt: aPoint
	| i |
	i := aPoint y - frame top - 2 // self lineHeight + self top.
	(i between: 1 and: self list size) ifFalse: [^0].
	^i! !

!ListView methodsFor: 'displaying'!
displayView
	| y l sel s |
	l := self list.
	sel := self selection.
	"keep the selection in sight"
	(sel > 0 and: [sel < self top]) ifTrue: [top := sel].
	(sel > 0 and: [sel >= (self top + self visibleLines)]) ifTrue: [top := sel - self visibleLines + 1].
	y := frame top + 2.
	self top to: (l size min: self top + self visibleLines - 1) do: [:i |
		s := (l at: i) isString ifTrue: [(l at: i) asString] ifFalse: [(l at: i) printString].
		StrikeFont default displayString: s on: Display at: (frame left + 4) @ y
			clippingBox: (self insideFrame) rule: Form store.
		i = sel ifTrue: [Display reverse: (((frame left + 1) @ y) extent: (frame width - 2) @ self lineHeight)].
		y := y + self lineHeight]! !

!ListView methodsFor: 'updating'!
update: aParameter
	(aParameter == listSelector or: [aParameter == selectionSelector]) ifTrue: [
		aParameter == listSelector ifTrue: [top := 1].
		frame == nil ifTrue: [^self].
		self isVisible
			ifTrue: [self display]
			ifFalse: [ScheduledControllers == nil ifFalse: [ScheduledControllers redisplay: self]]]! !

!ListView methodsFor: 'private'!
setList: listSel selected: selectionSel change: changeSel menu: menuSel
	listSelector := listSel.
	selectionSelector := selectionSel.
	changeSelector := changeSel.
	menuSelector := menuSel! !

!ListController methodsFor: 'control'!
controlActivity
	| key |
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor yellowButtonPressed ifTrue: [^self yellowButtonActivity].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	key := Sensor keyboard.
	key == nil ifTrue: [^self].
	key value = 30 ifTrue: [^view scroll: -3].
	key value = 31 ifTrue: [^view scroll: 3]!
redButtonActivity
	"Choose the item let go on; choosing the selected one again chooses none."
	| i |
	[Sensor redButtonPressed] whileTrue: [System yield].
	i := view indexAt: Sensor mousePoint.
	i = 0 ifTrue: [^self].
	i = view selection ifTrue: [i := 0].
	view choose: i!
yellowButtonActivity
	| items choice |
	items := view menu.
	items == nil ifTrue: [^Sensor waitNoButton].
	choice := (PopUpMenu labels: (items collect: [:pair | pair at: 1])) startUp.
	choice = 0 ifFalse: [model perform: ((items at: choice) at: 2)]! !

!Controller methodsFor: 'accessing'!
model: aModel view: aView
	model := aModel.
	view := aView!
model
	^model!
view
	^view! !

!Controller methodsFor: 'control'!
startUp
	self controlInitialize.
	self controlLoop.
	self controlTerminate!
controlInitialize
	^self!
controlTerminate
	^self!
controlLoop
	[self isControlActive] whileTrue: [
		self controlActivity.
		System yield.
		"a process that has stopped, on an error, gets its debugger now:
		it comes in front, and this loop ends"
		ScheduledControllers == nil ifFalse: [ScheduledControllers openPendingDebuggers]]!
isControlActive
	"While the mouse is in the view, and its window is open and in front:
	a window that another has come in front of (one opened by a doIt in
	it, say) gives up the mouse at once."
	^self viewHasCursor and: [self windowIsOpen]!
windowIsOpen
	ScheduledControllers == nil ifTrue: [^true].
	^ScheduledControllers isFront: view topView!
isControlWanted
	^self viewHasCursor!
viewHasCursor
	^view containsPoint: Sensor mousePoint!
controlActivity
	^self! !

!StandardSystemController methodsFor: 'control'!
controlInitialize
	open := true!
isControlActive
	^open == true and: [self viewHasCursor and: [self windowIsOpen]]!
controlActivity
	| sub |
	Sensor blueButtonPressed ifTrue: [^self blueButtonActivity].
	(Sensor redButtonPressed and: [view labelFrame containsPoint: Sensor mousePoint]) ifTrue: [
		^self dragLabel].
	sub := view subViewAt: Sensor mousePoint.
	sub == nil ifFalse: [sub controller startUp]! !

!StandardSystemController methodsFor: 'menu messages'!
blueButtonActivity
	| choice |
	choice := (PopUpMenu labels: #('move' 'under' 'close')) startUp.
	choice = 1 ifTrue: [^self move].
	choice = 2 ifTrue: [^ScheduledControllers pushBack: self].
	choice = 3 ifTrue: [^self close]!
dragLabel
	"Drag the window by its label while the red button is down."
	| start origin q |
	start := Sensor mousePoint.
	origin := view frame origin.
	Cursor hand show.
	[Sensor redButtonPressed] whileTrue: [
		q := Sensor mousePoint.
		origin + (q - start) = view frame origin ifFalse: [
			view moveTo: origin + (q - start).
			ScheduledControllers restore].
		System yield].
	Cursor normal show!
move
	"Follow the mouse with the window's label until the red button is
	pressed and let go."
	| offset |
	offset := view frame origin - Sensor mousePoint.
	Cursor hand show.
	[Sensor redButtonPressed] whileFalse: [
		Sensor mousePoint + offset = view frame origin ifFalse: [
			view moveTo: Sensor mousePoint + offset.
			ScheduledControllers restore].
		System yield].
	Sensor waitNoButton.
	Cursor normal show!
close
	open := false.
	ScheduledControllers unschedule: self! !

!TextController methodsFor: 'accessing'!
text
	text == nil ifTrue: [self takeContents].
	^text!
selection
	^self text copyFrom: start to: stop - 1!
selectFrom: first to: last
	"Select the characters first to last; with last = first - 1, put the
	caret before first."
	start := first.
	stop := last + 1!
contentsChanged
	"The model's text has changed: show it."
	self takeContents.
	view frame == nil ifTrue: [^self].
	view isVisible
		ifTrue: [self displayText]
		ifFalse: [ScheduledControllers == nil ifFalse: [ScheduledControllers redisplay: view]]!
takeContents
	"The model's text: the caret at its start, or for a model that only
	grows, as the Transcript, at its end."
	| range |
	text := view modelText.
	start := stop := (model == Transcript) ifTrue: [text size + 1] ifFalse: [1].
	range := view selectionInterval.
	(range notNil and: [(range at: 1) >= 1 and: [(range at: 2) <= text size]]) ifTrue: [
		start := range at: 1.
		stop := (range at: 2) + 1].
	starts := nil.
	top := 1.
	self scrollToSelection! !

!TextController methodsFor: 'control'!
controlActivity
	| key |
	Sensor redButtonPressed ifTrue: [^self selectWithMouse].
	Sensor yellowButtonPressed ifTrue: [^self yellowButtonActivity].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
isControlActive
	^self viewHasCursor and: [self windowIsOpen]! !

!TextController methodsFor: 'scrolling'!
scroll: lines
	top := (top + lines min: self lineStarts size - self visibleLines + 1) max: 1.
	self show!
show
	"Draw the text: at once if its window is in front, else behind the
	windows in front of it."
	(view isVisible or: [ScheduledControllers == nil])
		ifTrue: [self displayText]
		ifFalse: [ScheduledControllers redisplay: view]! !

!TextController methodsFor: 'layout'!
font
	^StrikeFont default!
textOrigin
	^view frame origin + (2 @ 2)!
charactersPerLine
	^(view frame width - 4) // self font characterWidth max: 1!
visibleLines
	^(view frame height - 4) // self font height max: 1!
lineStarts
	"The index of the first character of each line: lines end after a
	line feed, or wrap when they fill the view."
	| col max t |
	t := self text.
	starts == nil ifFalse: [^starts].
	starts := OrderedCollection with: 1.
	col := 0.
	max := self charactersPerLine.
	t doWithIndex: [:c :i |
		c value = 10
			ifTrue: [starts add: i + 1. col := 0]
			ifFalse: [
				col := self column: col after: c.
				col >= max ifTrue: [starts add: i + 1. col := 0]]].
	^starts!
tabWidth
	"Columns from one tab stop to the next."
	^4!
column: col after: aCharacter
	"The column after aCharacter, written at column col: a tab goes on to
	the next tab stop."
	aCharacter value = 9 ifTrue: [^col // self tabWidth + 1 * self tabWidth].
	^col + 1!
columnOf: index
	"The column of the character at index, in its line."
	| k col |
	k := self lineOf: index.
	col := 0.
	(self lineStarts at: k) to: index - 1 do: [:i | col := self column: col after: (self text at: i)].
	^col!
expanded: aString
	"aString, its tabs written as the spaces to the next tab stop."
	| result col |
	(aString includes: Character tab) ifFalse: [^aString].
	result := ''.
	col := 0.
	aString do: [:c |
		c value = 9
			ifTrue: [
				[result := result , ' '. col := col + 1. col \\ self tabWidth = 0] whileFalse]
			ifFalse: [result := result , (String with: c). col := col + 1]].
	^result!
lineOf: index
	| s |
	s := self lineStarts.
	s size to: 1 by: -1 do: [:k | (s at: k) <= index ifTrue: [^k]].
	^1!
lineEnd: k
	"The last place for the caret on line k: before its line feed, if it
	has one."
	| s next |
	s := self lineStarts.
	k >= s size ifTrue: [^self text size + 1].
	next := s at: k + 1.
	^next - 1!
pointOf: index
	| k |
	k := self lineOf: index.
	^self textOrigin + (((self columnOf: index) * self font characterWidth)
		@ ((k - top) * self font height))!
indexAt: aPoint
	"The place for the caret nearest aPoint: on its line, before the
	first character whose middle is right of it."
	| k p col i last |
	self lineStarts.
	p := aPoint - self textOrigin.
	k := (p y // self font height) + top max: 1.
	k := k min: self lineStarts size.
	i := self lineStarts at: k.
	last := self lineEnd: k.
	col := 0.
	[i < last and: [(self column: col after: (self text at: i)) + col * self font characterWidth // 2 <= p x]]
		whileTrue: [
			col := self column: col after: (self text at: i).
			i := i + 1].
	^i!
scrollToSelection
	| k |
	k := self lineOf: start.
	k < top ifTrue: [top := k].
	k >= (top + self visibleLines) ifTrue: [top := k - self visibleLines + 1]! !

!TextController methodsFor: 'displaying'!
displayText
	| s y font box line last |
	font := self font.
	box := view insideFrame.
	Display fillWhite: box.
	s := self lineStarts.
	y := self textOrigin y.
	top to: (s size min: top + self visibleLines - 1) do: [:k |
		last := k < s size ifTrue: [(s at: k + 1) - 1] ifFalse: [self text size].
		(last >= (s at: k) and: [(self text at: last) value = 10]) ifTrue: [last := last - 1].
		line := self expanded: (self text copyFrom: (s at: k) to: last).
		font displayString: line on: Display at: self textOrigin x @ y clippingBox: box rule: Form store.
		y := y + font height].
	self displaySelection!
displaySelection
	"Reverse the selected characters; with none, show the caret as a bar."
	| p q k first last box |
	box := view frame.
	start = stop ifTrue: [
		(self lineOf: start) < top ifTrue: [^self].
		p := self pointOf: start.
		p y + self font height > box bottom ifTrue: [^self].
		^Display reverse: ((p - (1 @ 0)) extent: 1 @ self font height)].
	(self lineOf: start) to: (self lineOf: stop - 1) do: [:line |
		(line >= top and: [line < (top + self visibleLines)]) ifTrue: [
			k := self lineStarts at: line.
			first := start max: k.
			last := stop min: (self lineEnd: line) + 1.
			p := self pointOf: first.
			q := last = first
				ifTrue: [p x + self font characterWidth]
				ifFalse: [self textOrigin x + ((self columnOf: last - 1) + 1 * self font characterWidth)].
			(last > first and: [(self text at: last - 1) value = 9]) ifTrue: [
				q := self textOrigin x + ((self column: (self columnOf: last - 1) after: Character tab) * self font characterWidth)].
			Display reverse: ((p corner: q @ (p y + self font height)) intersect: box)]]! !

!TextController methodsFor: 'editing'!
selectWithMouse
	| anchor i |
	anchor := self indexAt: Sensor mousePoint.
	start := stop := anchor.
	self show.
	[Sensor redButtonPressed] whileTrue: [
		i := self indexAt: Sensor mousePoint.
		((i min: anchor) = start and: [(i max: anchor) = stop]) ifFalse: [
			start := i min: anchor.
			stop := i max: anchor.
			self show].
		System yield]!
replaceSelectionWith: aString
	text := (self text copyFrom: 1 to: start - 1) , aString , (self text copyFrom: stop to: self text size).
	start := stop := start + aString size.
	starts := nil.
	self scrollToSelection.
	self show!
typed: aCharacter
	| code |
	code := aCharacter value.
	code = 8 ifTrue: [^self backspace].
	code = 13 ifTrue: [^self replaceSelectionWith: (String with: Character lf)].
	code = 9 ifTrue: [^self replaceSelectionWith: (String with: Character tab)].
	code = 27 ifTrue: [start := 1. stop := self text size + 1. ^self show].
	code = 4 ifTrue: [^self doIt].
	code = 16 ifTrue: [^self printIt].
	code = 3 ifTrue: [^self copySelection].
	code = 24 ifTrue: [^self cut].
	code = 22 ifTrue: [^self paste].
	code = 30 ifTrue: [^self scroll: -3].
	code = 31 ifTrue: [^self scroll: 3].
	(code >= 32 and: [code < 127]) ifTrue: [self replaceSelectionWith: (String with: aCharacter)]!
backspace
	start = stop ifTrue: [start > 1 ifTrue: [start := start - 1]].
	self replaceSelectionWith: ''! !

!TextController methodsFor: 'menu messages'!
yellowButtonActivity
	| choice |
	choice := (PopUpMenu labels: #('do it' 'print it' 'inspect it' 'cut' 'copy' 'paste' 'accept' 'cancel')) startUp.
	choice = 1 ifTrue: [^self doIt].
	choice = 2 ifTrue: [^self printIt].
	choice = 3 ifTrue: [^self inspectIt].
	choice = 4 ifTrue: [^self cut].
	choice = 5 ifTrue: [^self copySelection].
	choice = 6 ifTrue: [^self paste].
	choice = 7 ifTrue: [^self accept].
	choice = 8 ifTrue: [^self contentsChanged]!
code
	"The selection, or with none, the line the caret is in: from line feed
	to line feed, however it is wrapped on the screen."
	| first last |
	start = stop ifFalse: [^self selection].
	first := start.
	[first > 1 and: [(self text at: first - 1) value ~= 10]] whileTrue: [first := first - 1].
	last := start.
	[last <= self text size and: [(self text at: last) value ~= 10]] whileTrue: [last := last + 1].
	^self text copyFrom: first to: last - 1!
evaluate
	"The value of the code, evaluated with the model's doItReceiver as self."
	^Compiler evaluate: self code for: model doItReceiver!
syntaxError: aString
	Transcript show: 'Syntax error: ' , aString; cr.
	^nil!
doIt
	^Compiler failWith: [:msg | ^self syntaxError: msg] during: [self evaluate]!
inspectIt
	| result |
	result := Compiler failWith: [:msg | ^self syntaxError: msg] during: [self evaluate].
	^result inspect!
printIt
	| result k |
	result := Compiler failWith: [:msg | ^self syntaxError: msg] during: [self evaluate].
	start = stop ifTrue: [
		"print after the whole line, not after where it wraps"
		k := start.
		[k <= self text size and: [(self text at: k) value ~= 10]] whileTrue: [k := k + 1].
		start := stop := k].
	start := stop.
	self replaceSelectionWith: ' ' , result printString.
	start := stop - result printString size.
	self show!
cut
	self copySelection.
	self replaceSelectionWith: ''!
copySelection
	Clipboard := self selection!
paste
	Clipboard == nil ifFalse: [self replaceSelectionWith: Clipboard]!
accept
	Compiler failWith: [:msg | ^self syntaxError: msg] during: [view acceptText: self text]! !

!ScreenController methodsFor: 'control'!
isControlActive
	^Sensor anyButtonPressed!
controlActivity
	| choice |
	Sensor redButtonPressed ifTrue: [^Sensor waitNoButton].
	choice := (PopUpMenu labels: #('open browser' 'open workspace' 'open transcript' 'restore display'
		'save' 'forget saved image')) startUp.
	choice = 1 ifTrue: [^Browser open].
	choice = 2 ifTrue: [^ScheduledControllers openWorkspace].
	choice = 3 ifTrue: [^ScheduledControllers openTranscript].
	choice = 4 ifTrue: [^ScheduledControllers restore].
	choice = 5 ifTrue: [^ScheduledControllers save].
	choice = 6 ifTrue: [^ScheduledControllers forget]! !

!PopUpMenu class methodsFor: 'instance creation'!
labels: anArray
	^self new setLabels: anArray! !

!PopUpMenu methodsFor: 'accessing'!
itemHeight
	^StrikeFont default height + 2! !

!PopUpMenu methodsFor: 'control'!
startUp
	"Show the menu with its first item under the mouse, follow the mouse
	while a button is down, and answer the item it was let go on, or 0."
	| i |
	self layoutAt: Sensor mousePoint.
	saved := Form extent: frame extent.
	saved copy: saved boundingBox from: frame origin in: Display rule: Form store.
	self display.
	selection := 0.
	[Sensor anyButtonPressed] whileTrue: [
		i := self itemAt: Sensor mousePoint.
		i = selection ifFalse: [
			self highlight: selection.
			selection := i.
			self highlight: selection].
		System yield].
	Display copy: frame from: 0 @ 0 in: saved rule: Form store.
	^selection! !

!PopUpMenu methodsFor: 'private'!
setLabels: anArray
	labels := anArray!
layoutAt: aPoint
	| width height origin |
	width := (labels inject: 0 into: [:m :each | m max: each size]) * StrikeFont default characterWidth + 12.
	height := labels size * self itemHeight + 4.
	origin := (aPoint x - 6) @ (aPoint y - 2 - (self itemHeight // 2)).
	origin := (origin max: 0 @ 0) min: Display extent - (width @ height).
	frame := origin extent: width @ height!
display
	Display fillWhite: frame.
	Display border: frame width: 1.
	labels doWithIndex: [:each :i |
		StrikeFont default displayString: each on: Display
			at: frame origin + (6 @ (2 + (i - 1 * self itemHeight) + 1))]!
itemAt: aPoint
	| i |
	(frame containsPoint: aPoint) ifFalse: [^0].
	i := (aPoint y - frame top - 2) // self itemHeight + 1.
	(i between: 1 and: labels size) ifFalse: [^0].
	^i!
highlight: i
	i = 0 ifTrue: [^self].
	Display reverse: ((frame left + 1) @ (frame top + 2 + (i - 1 * self itemHeight))
		extent: (frame width - 2) @ self itemHeight)! !

!ControlManager class methodsFor: 'instance creation'!
open
	"Open the Smalltalk-80 environment on the Display, if there is one.
	It never returns: it gives the mouse to the windows, a frame at a time."
	DisplayScreen open == nil ifTrue: [^nil].
	ScheduledControllers := self new.
	^ScheduledControllers start! !

!ControlManager methodsFor: 'scheduling'!
start
	controllers := OrderedCollection new.
	screenController := ScreenController new.
	uiProcess := Processor activeProcess.
	pending := OrderedCollection new.
	Cursor normal show.
	self openTranscript.
	self openWorkspace.
	self restore.
	Transcript show: 'Balloon: the desktop is open'; cr.
	^self run!
run
	[true] whileTrue: [self protect: [self cycle]]!
cycle
	"Give the mouse to the front window while it is in it; on a button
	pressed elsewhere, to the window under it, brought to the front, or to
	the screen's menu."
	| c |
	self checkScreen.
	self openPendingDebuggers.
	(active notNil and: [active isControlWanted]) ifTrue: [self noteActivity. ^active startUp].
	Sensor anyButtonPressed ifFalse: [self saveIfIdle. ^System yield].
	self noteActivity.
	c := self controllerAt: Sensor mousePoint.
	c == nil ifTrue: [^screenController startUp].
	self promote: c.
	c startUp!
controllerAt: aPoint
	controllers reverseDo: [:c | (c view containsPoint: aPoint) ifTrue: [^c]].
	^nil!
schedule: aController
	controllers addLast: aController.
	active := aController.
	aController view display!
unschedule: aController
	controllers := (controllers reject: [:c | c == aController]) asOrderedCollection.
	aController view release.
	active == aController ifTrue: [active := controllers isEmpty ifTrue: [nil] ifFalse: [controllers last]].
	self restore!
promote: aController
	active := aController.
	controllers last == aController ifTrue: [^self].
	controllers := (controllers reject: [:c | c == aController]) asOrderedCollection.
	controllers addLast: aController.
	aController view display!
pushBack: aController
	controllers := (controllers reject: [:c | c == aController]) asOrderedCollection.
	controllers addFirst: aController.
	active := controllers last.
	self restore!
isFront: aView
	^active notNil and: [active view == aView]!
redisplay: aView
	"Draw aView, in a window behind others, and then the windows in front
	of it that it overlaps, so that it shows only where it is not covered."
	| i |
	i := 0.
	controllers doWithIndex: [:c :k | c view == aView topView ifTrue: [i := k]].
	i = 0 ifTrue: [^self].
	aView display.
	i + 1 to: controllers size do: [:k |
		((controllers at: k) view frame intersects: aView frame) ifTrue: [(controllers at: k) view display]]!
controllers
	^controllers!
checkScreen
	"The host's screen has changed size: make a Display to fit it, keep
	every window's label on it, and draw them all again."
	| extent |
	extent := DisplayScreen screenExtent.
	(extent == nil or: [extent = Display extent]) ifTrue: [^self].
	DisplayScreen open.
	self keepOnScreen.
	self restore!
keepOnScreen
	"Keep every window's label on the Display."
	| limit |
	limit := Display extent - (60 @ 20).
	controllers do: [:c |
		(c view frame origin x > limit x or: [c view frame origin y > limit y]) ifTrue: [
			c view moveTo: (c view frame origin min: limit)]]!
restore
	Display fill: Display boundingBox mask: Form gray.
	controllers do: [:c | c view display]! !

!ControlManager methodsFor: 'running'!
runUntil: aBlock
	"Give the mouse to the windows, as the outermost loop does, until
	aBlock answers true: the debugger runs so, on top of the methods that
	were running when the error happened."
	[aBlock value] whileFalse: [self cycle]!
openView: aView
	"Schedule a window, made by a tool."
	self schedule: aView controller! !

!ControlManager methodsFor: 'snapshots'!
noteActivity
	unsaved := true.
	lastActivity := System millisecondClock!
saveIfIdle
	"Save a snapshot a while after the last thing done, if anything was."
	| now |
	unsaved == true ifFalse: [^self].
	now := System millisecondClock.
	(now - lastActivity) abs < 2500 ifTrue: [^self].
	unsaved := false.
	Smalltalk snapshot!
save
	unsaved := false.
	Smalltalk snapshot == false
		ifTrue: [Transcript show: 'Balloon: saved'; cr]
		ifFalse: [Transcript show: 'Balloon: there is nowhere to save'; cr]!
forget
	Smalltalk forgetSnapshot.
	unsaved := false.
	Transcript show: 'Balloon: the saved image is forgotten: the next start is afresh'; cr!
resumeOnScreen
	"Resumed from a snapshot: the screen may be another size, and has
	nothing on it. Make a Display, show the cursor, draw the windows."
	unsaved := false.
	DisplayScreen open.
	Cursor current show.
	self keepOnScreen.
	self restore! !

!ControlManager methodsFor: 'processes'!
uiProcess
	^uiProcess!
isUIProcess: aProcess
	^uiProcess == aProcess!
debug: aProcess context: aContext label: aString
	"An error, or a step, in a process that is not the one that runs the
	windows: stop it, and have the windows open a debugger on it."
	pending add: (Array with: aProcess with: aContext with: aString).
	aProcess suspend.
	^nil!
openPendingDebuggers
	| d |
	pending == nil ifTrue: [pending := OrderedCollection new].
	[pending isEmpty] whileFalse: [
		d := pending removeFirst.
		Debugger new
			setContext: (d at: 2) message: (d at: 3);
			setProcess: (d at: 1);
			open]! !

!ControlManager methodsFor: 'errors'!
protect: aBlock
	"Run aBlock; an error inside it comes back here (see recover)."
	recovery := [:x | ^x].
	aBlock value.
	recovery := nil!
recover
	"Abandon what was being done, after an error, and go back to the windows."
	| r |
	recovery == nil ifTrue: [^self].
	r := recovery.
	recovery := nil.
	Cursor normal show.
	"the debuggers' loops are being abandoned too: close their windows"
	controllers := (controllers reject: [:c | c model isKindOf: Debugger]) asOrderedCollection.
	active := controllers isEmpty ifTrue: [nil] ifFalse: [controllers last].
	Debugger reset.
	self restore.
	r value: nil! !

!ControlManager methodsFor: 'opening'!
openTranscript
	| v |
	v := StandardSystemView label: 'Transcript' frame: (self fit: (24 @ 28 extent: 330 @ 170)).
	v addSubView: (TextView on: Transcript).
	self schedule: v controller!
openWorkspace
	| v |
	v := StandardSystemView label: 'Workspace' frame: (self fit: (190 @ 214 extent: 420 @ 240)).
	v addSubView: (TextView on: (StringHolder on: self workspaceText)).
	self schedule: v controller!
fit: aRectangle
	"aRectangle, laid out for a screen of 640 by 480, shrunk to fit a
	smaller one."
	| scale r |
	scale := Display extent min: 640 @ 480.
	r := scale = (640 @ 480)
		ifTrue: [aRectangle]
		ifFalse: [(aRectangle origin * scale // (640 @ 480)) corner: (aRectangle corner * scale // (640 @ 480))].
	"and moved, if need be, to be wholly on the screen"
	^r translateBy: ((Display extent - r corner) min: 0 @ 0) - (r origin min: 0 @ 0)!
workspaceText
	| s |
	s := ''.
	#('"A Workspace. Put the caret in a line, or select some'
	  'text, and press the yellow button (the middle one, or'
	  'Option with the left) for a menu: do it, print it,'
	  'inspect it. The gray background has a menu too."'
	  ''
	  '3 + 4'
	  '100 factorial'
	  '#(3 1 2) collect: [:x | x * x]'
	  'Transcript show: ''Hello from Balloon''; cr'
	  'Browser open'
	  '#(3 4) inspect'
	  '3 zork'
	  '(Pen new defaultNib: 2) place: 40 @ 440; goto: 160 @ 360'
	  'Compiler recompileAll'
	  'ScheduledControllers restore'
	  '') do: [:line | s := s , line , (String with: Character lf)].
	^s! !
