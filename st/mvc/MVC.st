"Model-View-Controller, after Smalltalk-80 (the Orange Book, and
Krasner and Pope's description of 1988): a model holds the data, a view
shows it, a controller reads the mouse and keyboard for the view. A
StandardSystemView is a window, with a label bar; ScheduledControllers,
the ControlManager, gives the mouse to the window under it, a frame at a
time. The red (left) button selects, the yellow (right, or Control with
the left) brings up a menu of what to do with the selection, the blue
(middle, or Option with the left) a menu of what to do with the window;
the page's panel can swap yellow and blue."!

Object subclass: #StringHolder
	instanceVariableNames: 'contents'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Support'!

Object subclass: #View
	instanceVariableNames: 'model controller superView subViews frame fraction'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

View subclass: #StandardSystemView
	instanceVariableNames: 'label collapsed'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

View subclass: #TextView
	instanceVariableNames: 'aspect change selection'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Text'!

Object subclass: #Controller
	instanceVariableNames: 'model view scrollBar scrollSaved scrollDrawn'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

Controller subclass: #StandardSystemController
	instanceVariableNames: 'open'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Framework'!

Controller subclass: #TextController
	instanceVariableNames: 'text start stop top starts undoText undoStart undoStop typing lastClick lastClickIndex'
	classVariableNames: 'Clipboard FindText ReplaceText'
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
	instanceVariableNames: 'labels frame saved selection title'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Menus'!

Object subclass: #ControlManager
	instanceVariableNames: 'controllers active screenController recovery unsaved lastActivity uiProcess pending seenEvents lastSave drawings holding held'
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

!View methodsFor: 'layout'!
fraction
	^fraction!
fraction: aRectangle
	fraction := aRectangle! !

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
labelHeight
	^StrikeFont default height + 3!
labelFrame
	"The label: a tab at the window's top left, as wide as its words."
	^frame origin extent: ((StrikeFont bold widthOf: label) + 16 min: frame width) @ self labelHeight!
bodyFrame
	"The window below its label; the label's bottom is the body's top."
	^(frame origin + (0 @ (self labelHeight - 2))) corner: frame corner!
contentsFrame
	^self bodyFrame!
isCollapsed
	^collapsed == true!
defaultControllerClass
	^StandardSystemController! !

!StandardSystemView methodsFor: 'testing'!
containsPoint: aPoint
	(self labelFrame containsPoint: aPoint) ifTrue: [^true].
	^self isCollapsed not and: [self bodyFrame containsPoint: aPoint]! !

!StandardSystemView methodsFor: 'subviews'!
addSubView: aView
	"One view fills the window, below the label."
	self addSubView: aView in: (0 @ 0 corner: 100 @ 100)!
addSubView: aView in: aRectangle
	"A view in a part of the window, below the label: aRectangle is in
	hundredths of its width and height, and stays so when the window is
	given a new frame."
	super addSubView: aView.
	aView fraction: aRectangle.
	self layOut: aView!
layOut: aView
	| c r box |
	c := self contentsFrame insetBy: 1.
	r := aView fraction.
	box := ((c left + (c width * r left // 100)) @ (c top + (c height * r top // 100)))
		corner: ((c left + (c width * r right // 100)) @ (c top + (c height * r bottom // 100))).
	"neighbouring panes share their border"
	r right < 100 ifTrue: [box := box origin corner: (box right + 1) @ box bottom].
	r bottom < 100 ifTrue: [box := box origin corner: box right @ (box bottom + 1)].
	aView frame: box!
reframe: aRectangle
	"A new frame, the panes laid out in it again."
	frame := aRectangle.
	self subViews do: [:v | self layOut: v]! !

!StandardSystemView methodsFor: 'displaying'!
display
	self isCollapsed ifFalse: [
		Display fillWhite: self bodyFrame.
		Display border: self bodyFrame width: 2.
		self subViews do: [:v | v display]].
	self displayLabel!
displayLabel
	"The label's tab: white with black words, or for the window in front,
	reversed."
	| tab |
	tab := self labelFrame.
	Display fillWhite: tab.
	StrikeFont bold displayString: label on: Display at: tab origin + (8 @ 2)
		clippingBox: (tab insetBy: 2) rule: Form store.
	Display border: tab width: 2.
	self isVisible ifTrue: [Display reverse: (tab insetBy: 2)]! !

!StandardSystemView methodsFor: 'collapsing'!
collapse
	collapsed := true!
expand
	collapsed := false! !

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
	self scrollTo: self top + lines!
scrollTo: lineNumber
	top := (lineNumber min: self list size - self visibleLines + 1) max: 1.
	self show!
show
	"Draw the receiver: at once if its window is in front, else behind
	the windows in front of it; with no Display, not at all."
	(Display == nil or: [frame == nil]) ifTrue: [^self].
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
	y := frame top + 2.
	self top to: (l size min: self top + self visibleLines - 1) do: [:i |
		s := (l at: i) isString ifTrue: [(l at: i) asString] ifFalse: [(l at: i) printString].
		StrikeFont default displayString: s on: Display at: (frame left + 4) @ y
			clippingBox: (self insideFrame) rule: Form store.
		i = sel ifTrue: [Display reverse: (((frame left + 1) @ y) extent: (frame width - 2) @ self lineHeight)].
		y := y + self lineHeight]! !

!ListView methodsFor: 'scrolling'!
keepSelectionInSight
	| sel |
	sel := self selection.
	sel > 0 ifFalse: [^self].
	sel < self top ifTrue: [top := sel].
	sel >= (self top + self visibleLines) ifTrue: [top := sel - self visibleLines + 1]! !

!ListView methodsFor: 'updating'!
update: aParameter
	(aParameter == listSelector or: [aParameter == selectionSelector]) ifTrue: [
		aParameter == listSelector ifTrue: [top := 1].
		frame == nil ifTrue: [^self].
		self keepSelectionInSight.
		self isVisible
			ifTrue: [self display]
			ifFalse: [ScheduledControllers == nil ifFalse: [ScheduledControllers redisplay: self]]]! !

!ListView methodsFor: 'private'!
setList: listSel selected: selectionSel change: changeSel menu: menuSel
	listSelector := listSel.
	selectionSelector := selectionSel.
	changeSelector := changeSel.
	menuSelector := menuSel! !

!ListController methodsFor: 'scroll bars'!
scrollFractions
	| n v |
	n := view list size.
	v := view visibleLines.
	n <= v ifTrue: [^nil].
	^Array with: view top - 1 * 1000 // n with: v * 1000 // n!
scrollToFraction: thousandths
	| n |
	n := view list size.
	view scrollTo: (((thousandths max: 0) * n // 1000 + 1 min: n - view visibleLines + 1) max: 1)!
scrollBy: lines
	view scroll: lines!
pageLines
	^view visibleLines - 1 max: 1! !

!ListController methodsFor: 'control'!
controlActivity
	| key |
	(self scrollBarHasCursor and: [Sensor redButtonPressed]) ifTrue: [^self scrollActivity].
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor yellowButtonPressed ifTrue: [^self yellowButtonActivity].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	key := Sensor keyboard.
	key == nil ifTrue: [^self].
	key value = 17 ifTrue: [^view scroll: -3].
	key value = 18 ifTrue: [^view scroll: 3]!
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
	self showScrollBar.
	self controlLoop.
	self hideScrollBar.
	self controlTerminate!
controlInitialize
	^self!
controlTerminate
	^self!
controlLoop
	[self isControlActive] whileTrue: [
		self keepScrollBar.
		self controlActivity.
		System yield.
		"a process that has stopped, on an error, gets its debugger now:
		it comes in front, and this loop ends"
		ScheduledControllers == nil ifFalse: [ScheduledControllers openPendingDebuggers; saveIfIdle]]!
isControlActive
	"While the mouse is in the view (or its scroll bar), and its window is
	open and in front: a window that another has come in front of (one
	opened by a doIt in it, say) gives up the mouse at once."
	^(self viewHasCursor or: [self scrollBarHasCursor]) and: [self windowIsOpen]!
windowIsOpen
	ScheduledControllers == nil ifTrue: [^true].
	^ScheduledControllers isFront: view topView!
isControlWanted
	^self viewHasCursor!
viewHasCursor
	^view containsPoint: Sensor mousePoint!
controlActivity
	^self! !

!Controller methodsFor: 'scroll bars'!
scrollFractions
	"What part of the contents shows, in thousandths: an Array of where it
	begins and how much of it shows; nil if it all shows."
	^nil!
scrollToFraction: thousandths
	^self!
scrollBy: lines
	^self!
pageLines
	^1!
showScrollBar
	"The scroll bar, to the left of the view while the mouse is in it."
	| r |
	self scrollFractions == nil ifTrue: [^self].
	r := ((view frame left - 14 max: 0) @ view frame top) extent: 14 @ view frame height.
	scrollSaved := Form extent: r extent.
	scrollSaved copy: scrollSaved boundingBox from: r origin in: Display rule: Form store.
	scrollBar := r.
	scrollDrawn := self screenDrawings.
	self drawScrollBar!
hideScrollBar
	"Put back what was under the bar, if the window is still in front and
	the screen has not been drawn again since (a window moved or framed,
	the clock): else what was kept is old, and would be left behind."
	scrollBar == nil ifTrue: [^self].
	(self windowIsOpen and: [scrollDrawn = self screenDrawings]) ifTrue: [
		Display copy: scrollBar from: 0 @ 0 in: scrollSaved rule: Form store].
	scrollBar := nil.
	scrollSaved := nil!
screenDrawings
	ScheduledControllers == nil ifTrue: [^0].
	^ScheduledControllers drawings!
keepScrollBar
	"The screen has been drawn again while the bar showed: the bar is
	gone, or in the wrong place (the window was framed), and what it kept
	is old. Forget it, and show it again where the view is now."
	(scrollBar notNil and: [scrollDrawn ~= self screenDrawings]) ifFalse: [^self].
	scrollBar := nil.
	scrollSaved := nil.
	self windowIsOpen ifTrue: [self showScrollBar]!
scrollMarker
	| f inner |
	f := self scrollFractions.
	f == nil ifTrue: [^nil].
	inner := scrollBar insetBy: 2.
	^((inner left @ (inner top + (inner height * (f at: 1) // 1000))) extent:
		inner width @ ((inner height * (f at: 2) // 1000) max: 4)) intersect: inner!
drawScrollBar
	| m |
	scrollBar == nil ifTrue: [^self].
	Display fillWhite: scrollBar.
	Display border: scrollBar width: 1.
	m := self scrollMarker.
	m == nil ifFalse: [Display fill: m mask: Form gray]!
scrollBarHasCursor
	^scrollBar notNil and: [scrollBar containsPoint: Sensor mousePoint]!
scrollActivity
	"The red button in the scroll bar: above the marker, back a page;
	below it, on a page; on it, drag it."
	| m inner grab |
	m := self scrollMarker.
	m == nil ifTrue: [^Sensor waitNoButton].
	inner := scrollBar insetBy: 2.
	(m containsPoint: Sensor mousePoint)
		ifTrue: [
			grab := Sensor mousePoint y - m top.
			[Sensor redButtonPressed] whileTrue: [
				self scrollToFraction: (Sensor mousePoint y - grab - inner top) * 1000 // (inner height max: 1).
				self drawScrollBar.
				System yield]]
		ifFalse: [
			Sensor mousePoint y < m top
				ifTrue: [self scrollBy: 0 - self pageLines]
				ifFalse: [self scrollBy: self pageLines].
			self drawScrollBar.
			Sensor waitNoButton]! !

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
	view isCollapsed ifTrue: [^self].
	sub := view subViewAt: Sensor mousePoint.
	sub == nil ifFalse: [sub controller startUp]! !

!StandardSystemController methodsFor: 'menu messages'!
blueButtonActivity
	"The blue button's menu, of what to do with the window."
	| choice |
	view isCollapsed ifTrue: [
		choice := (PopUpMenu labels: #('expand' 'move' 'under' 'close')) startUp.
		choice = 1 ifTrue: [view expand. ^ScheduledControllers restore].
		choice = 2 ifTrue: [^self move].
		choice = 3 ifTrue: [^ScheduledControllers pushBack: self].
		choice = 4 ifTrue: [^self close].
		^self].
	choice := (PopUpMenu labels: #('move' 'frame' 'collapse' 'under' 'close')) startUp.
	choice = 1 ifTrue: [^self move].
	choice = 2 ifTrue: [^self reframe].
	choice = 3 ifTrue: [view collapse. ^ScheduledControllers restore].
	choice = 4 ifTrue: [^ScheduledControllers pushBack: self].
	choice = 5 ifTrue: [^self close]!
reframe
	"A new frame for the window: press the red button where its top left
	is to be, and drag to where its bottom right is."
	| origin corner outline |
	Cursor crossHair show.
	[Sensor redButtonPressed] whileFalse: [System yield].
	origin := Sensor mousePoint.
	outline := nil.
	[Sensor redButtonPressed] whileTrue: [
		corner := Sensor mousePoint max: origin + (100 @ 60).
		(outline notNil and: [outline corner = corner]) ifFalse: [
			outline == nil ifFalse: [self reverseOutline: outline].
			outline := origin corner: corner.
			self reverseOutline: outline].
		System yield].
	outline == nil ifFalse: [self reverseOutline: outline].
	Cursor normal show.
	outline == nil ifTrue: [^self].
	view reframe: outline.
	ScheduledControllers restore!
reverseOutline: aRectangle
	Display reverse: (aRectangle origin extent: aRectangle width @ 1).
	Display reverse: (aRectangle left @ (aRectangle bottom - 1) extent: aRectangle width @ 1).
	Display reverse: (aRectangle left @ (aRectangle top + 1) extent: 1 @ (aRectangle height - 2)).
	Display reverse: ((aRectangle right - 1) @ (aRectangle top + 1) extent: 1 @ (aRectangle height - 2))!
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
	self text.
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
	(self scrollBarHasCursor and: [Sensor redButtonPressed]) ifTrue: [^self scrollActivity].
	Sensor redButtonPressed ifTrue: [^self selectWithMouse].
	Sensor yellowButtonPressed ifTrue: [^self yellowButtonActivity].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
isControlActive
	^(self viewHasCursor or: [self scrollBarHasCursor]) and: [self windowIsOpen]! !

!TextController methodsFor: 'scroll bars'!
scrollFractions
	| n v |
	n := self lineStarts size.
	v := self visibleLines.
	n <= v ifTrue: [^nil].
	^Array with: top - 1 * 1000 // n with: v * 1000 // n!
scrollToFraction: thousandths
	| n |
	n := self lineStarts size.
	top := ((thousandths max: 0) * n // 1000 + 1 min: n - self visibleLines + 1) max: 1.
	self show!
scrollBy: lines
	self scroll: lines!
pageLines
	^self visibleLines - 1 max: 1! !

!TextController methodsFor: 'scrolling'!
scroll: lines
	top := (top + lines min: self lineStarts size - self visibleLines + 1) max: 1.
	self show!
show
	"Draw the text: at once if its window is in front, else behind the
	windows in front of it; with no Display, not at all."
	(Display == nil or: [view frame == nil]) ifTrue: [^self].
	(view isVisible or: [ScheduledControllers == nil])
		ifTrue: [self displayText]
		ifFalse: [ScheduledControllers redisplay: view]! !

!TextController methodsFor: 'layout'!
font
	^StrikeFont default!
textOrigin
	^view frame origin + (2 @ 2)!
lineWidth
	"The width text may take before it wraps."
	^view frame width - 6 max: 8!
visibleLines
	^(view frame height - 4) // self font height max: 1!
tabStop
	"Pixels from one tab stop to the next."
	^24!
advance: x after: aCharacter
	"Where the next character goes, after aCharacter written at x: a tab
	goes on to the next tab stop."
	aCharacter value = 9 ifTrue: [^x // self tabStop + 1 * self tabStop].
	^x + (self font widthOfCharacter: aCharacter)!
lineStarts
	"The index of the first character of each line: lines end after a
	line feed, or wrap when the next character would not fit."
	| x max t next space |
	t := self text.
	starts == nil ifFalse: [^starts].
	starts := OrderedCollection with: 1.
	x := 0.
	space := nil.
	max := self lineWidth.
	t doWithIndex: [:c :i |
		c value = 10
			ifTrue: [starts add: i + 1. x := 0. space := nil]
			ifFalse: [
				next := self advance: x after: c.
				(next > max and: [x > 0])
					ifTrue: [
						"wrap after the last space on the line, if there is one, else here"
						space == nil
							ifTrue: [starts add: i. x := self advance: 0 after: c]
							ifFalse: [
								starts add: space + 1.
								x := 0.
								space + 1 to: i do: [:j | x := self advance: x after: (t at: j)]].
						space := nil]
					ifFalse: [x := next].
				(c value = 32 and: [x > 0]) ifTrue: [space := i]]].
	^starts!
xOf: index
	"How far into its line the character at index begins, in pixels."
	| k x |
	k := self lineOf: index.
	x := 0.
	(self lineStarts at: k) to: index - 1 do: [:i | x := self advance: x after: (self text at: i)].
	^x!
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
	(self text at: next - 1) value = 10 ifTrue: [^next - 1].
	^next - 1!
pointOf: index
	| k |
	k := self lineOf: index.
	^self textOrigin + ((self xOf: index) @ ((k - top) * self font height))!
indexAt: aPoint
	"The place for the caret nearest aPoint: on its line, before the
	first character whose middle is right of it."
	| k p x i last next |
	self lineStarts.
	p := aPoint - self textOrigin.
	k := (p y // self font height) + top max: 1.
	k := k min: self lineStarts size.
	i := self lineStarts at: k.
	last := self lineEnd: k.
	x := 0.
	[i < last and: [(next := self advance: x after: (self text at: i)) + x // 2 <= p x]]
		whileTrue: [
			x := next.
			i := i + 1].
	^i!
scrollToSelection
	| k |
	k := self lineOf: start.
	k < top ifTrue: [top := k].
	k >= (top + self visibleLines) ifTrue: [top := k - self visibleLines + 1]! !

!TextController methodsFor: 'displaying'!
displayText
	| s y box last x i0 |
	box := view insideFrame.
	Display fillWhite: box.
	s := self lineStarts.
	y := self textOrigin y.
	top to: (s size min: top + self visibleLines - 1) do: [:k |
		last := k < s size ifTrue: [(s at: k + 1) - 1] ifFalse: [self text size].
		(last >= (s at: k) and: [(self text at: last) value = 10]) ifTrue: [last := last - 1].
		"the line, a run between tabs at a time"
		x := 0.
		i0 := s at: k.
		(s at: k) to: last do: [:i |
			(self text at: i) value = 9 ifTrue: [
				self font displayString: (self text copyFrom: i0 to: i - 1) on: Display
					at: (self textOrigin x + x) @ y clippingBox: box rule: Form store.
				x := self advance: x + (self font widthOf: (self text copyFrom: i0 to: i - 1)) after: Character tab.
				i0 := i + 1]].
		self font displayString: (self text copyFrom: i0 to: last) on: Display
			at: (self textOrigin x + x) @ y clippingBox: box rule: Form store.
		y := y + self font height].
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
			"to the end of the selection on this line, or past the line's end"
			q := last > (self lineEnd: line)
				ifTrue: [(self pointOf: (self lineEnd: line)) x + 4]
				ifFalse: [(self pointOf: last) x].
			q <= p x ifTrue: [q := p x + 4].
			Display reverse: ((p corner: q @ (p y + self font height)) intersect: box)]]! !

!TextController methodsFor: 'editing'!
selectWithMouse
	"Red button: put the caret, or drag a selection; a second click soon
	after, at the same place, selects the word, or what is between the
	brackets or quotes there."
	| anchor i now |
	anchor := self indexAt: Sensor mousePoint.
	now := System millisecondClock.
	typing := false.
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
replaceSelectionWith: aString
	"Replace the selection, keeping what was there for undo; a run of
	typing is one thing to undo."
	typing == true ifFalse: [
		undoText := self text.
		undoStart := start.
		undoStop := stop].
	text := (self text copyFrom: 1 to: start - 1) , aString , (self text copyFrom: stop to: self text size).
	start := stop := start + aString size.
	starts := nil.
	self scrollToSelection.
	self show!
typed: aCharacter
	| code |
	code := aCharacter value.
	(code >= 32 and: [code < 127]) ifTrue: [
		"typing over a selection replaces it, and can be done again"
		start = stop ifFalse: [typing := false. FindText := self selection].
		self replaceSelectionWith: (String with: aCharacter).
		FindText == nil ifFalse: [ReplaceText := (ReplaceText == nil or: [typing ~~ true]) ifTrue: [String with: aCharacter] ifFalse: [ReplaceText , (String with: aCharacter)]].
		^typing := true].
	typing := false.
	code = 8 ifTrue: [^self backspace].
	code = 13 ifTrue: [
		"in a prompter, Return accepts the answer"
		((model respondsTo: #acceptsOnReturn) and: [model acceptsOnReturn]) ifTrue: [^self accept].
		^self replaceSelectionWith: (String with: Character lf)].
	code = 9 ifTrue: [^self replaceSelectionWith: (String with: Character tab)].
	code = 27 ifTrue: [start := 1. stop := self text size + 1. ^self show].
	code = 28 ifTrue: [^self moveCaret: -1].
	code = 29 ifTrue: [^self moveCaret: 1].
	code = 30 ifTrue: [^self moveCaretLines: -1].
	code = 31 ifTrue: [^self moveCaretLines: 1].
	code = 17 ifTrue: [^self scroll: -3].
	code = 18 ifTrue: [^self scroll: 3].
	code = 26 ifTrue: [^self undo].
	code = 4 ifTrue: [^self doIt].
	code = 16 ifTrue: [^self printIt].
	code = 3 ifTrue: [^self copySelection].
	code = 24 ifTrue: [^self cut].
	code = 22 ifTrue: [^self paste].
	^self!
moveCaret: n
	| i |
	i := (start = stop ifTrue: [start + n] ifFalse: [n < 0 ifTrue: [start] ifFalse: [stop]]) max: 1.
	start := stop := i min: self text size + 1.
	self scrollToSelection.
	self show!
moveCaretLines: n
	"Up or down a line, as near the same place along it as there is."
	| k x p |
	k := (self lineOf: start) + n.
	(k < 1 or: [k > self lineStarts size]) ifTrue: [^self].
	x := (self pointOf: start) x.
	p := x @ (self textOrigin y + ((k - top) * self font height)).
	start := stop := self indexAt: p.
	self scrollToSelection.
	self show!
selectWordAt: index
	"The word at index, or what is between the brackets or quotes just
	before or after it."
	| t open close pairs first last c |
	t := self text.
	pairs := #('()' '[]' '{}' '''''' '""').
	pairs do: [:pair |
		open := pair at: 1.
		close := pair at: 2.
		(index > 1 and: [(t at: index - 1) == open]) ifTrue: [
			last := self matching: close from: index for: open.
			last == nil ifFalse: [start := index. stop := last. ^self]].
		(index <= t size and: [(t at: index) == close]) ifTrue: [
			first := self matching: open backFrom: index - 1 for: close.
			first == nil ifFalse: [start := first + 1. stop := index. ^self]]].
	first := index.
	[first > 1 and: [(c := t at: first - 1) isLetter or: [c isDigit or: [c == $:]]]] whileTrue: [first := first - 1].
	last := index.
	[last <= t size and: [(c := t at: last) isLetter or: [c isDigit or: [c == $:]]]] whileTrue: [last := last + 1].
	start := first.
	stop := last!
matching: close from: index for: open
	"Where close balances an open just before index, or nil."
	| depth t |
	t := self text.
	depth := 1.
	index to: t size do: [:i |
		(open ~~ close and: [(t at: i) == open]) ifTrue: [depth := depth + 1].
		(t at: i) == close ifTrue: [depth := depth - 1. depth = 0 ifTrue: [^i]]].
	^nil!
matching: open backFrom: index for: close
	| depth t |
	t := self text.
	depth := 1.
	index to: 1 by: -1 do: [:i |
		(open ~~ close and: [(t at: i) == close]) ifTrue: [depth := depth + 1].
		(t at: i) == open ifTrue: [depth := depth - 1. depth = 0 ifTrue: [^i]]].
	^nil!
backspace
	start = stop ifTrue: [start > 1 ifTrue: [start := start - 1]].
	self replaceSelectionWith: ''! !

!TextController methodsFor: 'menu messages'!
yellowButtonActivity
	"The yellow button's menu, of what to do with the text: in the order
	of Smalltalk-80's."
	| choice |
	typing := false.
	choice := (PopUpMenu labels: #('again' 'undo' 'copy' 'cut' 'paste' 'do it' 'print it' 'inspect it' 'accept' 'cancel')) startUp.
	choice = 1 ifTrue: [^self again].
	choice = 2 ifTrue: [^self undo].
	choice = 3 ifTrue: [^self copySelection].
	choice = 4 ifTrue: [^self cut].
	choice = 5 ifTrue: [^self paste].
	choice = 6 ifTrue: [^self doIt].
	choice = 7 ifTrue: [^self printIt].
	choice = 8 ifTrue: [^self inspectIt].
	choice = 9 ifTrue: [^self accept].
	choice = 10 ifTrue: [^self contentsChanged]!
undo
	"Put back the text as it was before the last change (and that change,
	if undone again)."
	| t s1 s2 |
	undoText == nil ifTrue: [^self].
	t := self text.
	s1 := start.
	s2 := stop.
	text := undoText.
	start := undoStart.
	stop := undoStop.
	undoText := t.
	undoStart := s1.
	undoStop := s2.
	typing := false.
	starts := nil.
	self scrollToSelection.
	self show!
again
	"Find the text last replaced, after the selection, and replace it the
	same way again."
	| t i |
	(FindText == nil or: [ReplaceText == nil]) ifTrue: [^self].
	t := self text.
	i := self find: FindText in: t from: stop.
	i == nil ifTrue: [^self].
	start := i.
	stop := i + FindText size.
	typing := false.
	self replaceSelectionWith: ReplaceText!
find: aString in: t from: first
	first to: t size - aString size + 1 do: [:i |
		(t copyFrom: i to: i + aString size - 1) = aString ifTrue: [^i]].
	^nil!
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
	choice := (PopUpMenu labels: #('open browser' 'open workspace' 'open transcript' 'open file list' 'open clock'
		'system workspace' 'restore display' 'save' 'forget saved image')) startUp.
	choice = 1 ifTrue: [^Browser open].
	choice = 2 ifTrue: [^ScheduledControllers openWorkspace].
	choice = 3 ifTrue: [^ScheduledControllers openTranscript].
	choice = 4 ifTrue: [^FileList open].
	choice = 5 ifTrue: [^ClockView open].
	choice = 6 ifTrue: [^ScheduledControllers openSystemWorkspace].
	choice = 7 ifTrue: [^ScheduledControllers restore].
	choice = 8 ifTrue: [^ScheduledControllers save].
	choice = 9 ifTrue: [^ScheduledControllers forget]! !

!PopUpMenu class methodsFor: 'instance creation'!
labels: anArray
	^self new setLabels: anArray!
confirm: aString
	"Ask a question to be answered yes or no, as Smalltalk-80's Confirmer:
	a menu of the two, below the question."
	^((self labels: #('yes' 'no')) title: aString; startUp) = 1! !

!PopUpMenu methodsFor: 'accessing'!
itemHeight
	^StrikeFont default height + 2! !

!PopUpMenu methodsFor: 'control'!
startUp
	"Show the menu with its first item under the mouse, follow the mouse
	while a button is down (if none is, until one is pressed and let go),
	and answer the item it was let go on, or 0."
	| began |
	ScheduledControllers == nil ifFalse: [ScheduledControllers holdDrawing].
	self layoutAt: Sensor mousePoint.
	saved := Form extent: frame extent.
	saved copy: saved boundingBox from: frame origin in: Display rule: Form store.
	self display.
	selection := 0.
	[Sensor anyButtonPressed] whileFalse: [System yield].
	began := System millisecondClock.
	self track.
	"let go on no item, but in the menu (where it opened, just above the
	first): a click; the menu stays, and the next click chooses (easier
	with a trackpad than holding the button down)"
	(selection = 0 and: [frame containsPoint: Sensor mousePoint]) ifTrue: [
		[Sensor anyButtonPressed] whileFalse: [System yield].
		self track].
	Display copy: frame from: 0 @ 0 in: saved rule: Form store.
	ScheduledControllers == nil ifFalse: [ScheduledControllers resumeDrawing].
	^selection!
track
	"Follow the mouse while a button is down, the item under it reversed."
	| i |
	[Sensor anyButtonPressed] whileTrue: [
		i := self itemAt: Sensor mousePoint.
		i = selection ifFalse: [
			self highlight: selection.
			selection := i.
			self highlight: selection].
		System yield]! !

!PopUpMenu methodsFor: 'accessing'!
title: aString
	"A line above the items, to say what they choose between."
	title := aString! !

!PopUpMenu methodsFor: 'private'!
titleHeight
	title == nil ifTrue: [^0].
	^self itemHeight + 2!
setLabels: anArray
	labels := anArray!
layoutAt: aPoint
	| width height origin |
	width := (labels inject: 0 into: [:m :each | m max: (StrikeFont default widthOf: each)]) + 12.
	title == nil ifFalse: [width := width max: (StrikeFont bold widthOf: title) + 12].
	height := labels size * self itemHeight + 6 + self titleHeight.
	"the mouse just above the first item, so that a click chooses nothing"
	origin := (aPoint x - 6) @ (aPoint y - 1 - self titleHeight).
	origin := (origin max: 0 @ 0) min: Display extent - (width @ height).
	frame := origin extent: width @ height!
itemsTop
	^frame top + 4 + self titleHeight!
display
	Display fillWhite: frame.
	Display border: frame width: 1.
	title == nil ifFalse: [
		StrikeFont bold displayString: title on: Display at: frame origin + (6 @ 3).
		Display fillBlack: ((frame left @ (self itemsTop - 1)) extent: frame width @ 1)].
	labels doWithIndex: [:each :i |
		StrikeFont default displayString: each on: Display
			at: frame left + 6 @ (self itemsTop + (i - 1 * self itemHeight) + 1)]!
itemAt: aPoint
	| i |
	(frame containsPoint: aPoint) ifFalse: [^0].
	aPoint y < self itemsTop ifTrue: [^0].
	i := (aPoint y - self itemsTop) // self itemHeight + 1.
	(i between: 1 and: labels size) ifFalse: [^0].
	^i!
highlight: i
	i = 0 ifTrue: [^self].
	Display reverse: ((frame left + 1) @ (self itemsTop + (i - 1 * self itemHeight))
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
	ClockView open.
	self openTranscript.
	self openSystemWorkspace.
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
	(active notNil and: [active isControlWanted]) ifTrue: [^active startUp].
	Sensor anyButtonPressed ifFalse: [self saveIfIdle. ^System yield].
	c := self controllerAt: Sensor mousePoint.
	c == nil ifTrue: [^screenController startUp].
	self promote: c.
	c startUp!
controllerAt: aPoint
	controllers reverseDo: [:c | (c view containsPoint: aPoint) ifTrue: [^c]].
	^nil!
schedule: aController
	| old |
	old := active.
	controllers addLast: aController.
	active := aController.
	(old notNil and: [controllers includes: old]) ifTrue: [old view displayLabel].
	aController view display!
unschedule: aController
	controllers := (controllers reject: [:c | c == aController]) asOrderedCollection.
	aController view release.
	active == aController ifTrue: [active := controllers isEmpty ifTrue: [nil] ifFalse: [controllers last]].
	self restore!
promote: aController
	| old |
	old := active.
	active := aController.
	(old notNil and: [old ~~ aController and: [controllers includes: old]]) ifTrue: [old view displayLabel].
	controllers last == aController ifTrue: [^aController view displayLabel].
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
	holding == true ifTrue: [^held := true].
	self noteDrawing.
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
drawings
	"How many times the screen has been drawn again, beyond the window in
	front: a scroll bar that kept what was under it knows it is old."
	drawings == nil ifTrue: [drawings := 0].
	^drawings!
noteDrawing
	drawings := self drawings + 1!
holdDrawing
	"A menu is up: what is drawn in the background (the clock, a
	process's window) would be drawn over it. Hold it until the menu goes."
	holding := true.
	held := false!
resumeDrawing
	"The menu has gone: draw again what was held, all of it."
	| h |
	holding := false.
	h := held.
	held := false.
	h == true ifTrue: [self restore]!
isHolding
	^holding == true!
restore
	self noteDrawing.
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
saveIfIdle
	"Save a snapshot when something has been done (a button pressed, a
	key typed: the mouse only moving is not), and then nothing for five
	seconds, but not within thirty seconds of the last save; or at once,
	when the host asks, as when the page is hidden or closed. A snapshot
	is the whole memory: saving it at every pause interrupts."
	| now n |
	now := System millisecondClock.
	n := Sensor eventCount.
	n = seenEvents ifFalse: [
		seenEvents := n.
		unsaved := true.
		lastActivity := now].
	(System saveRequested and: [unsaved == true]) ifTrue: [^self saveAt: now].
	unsaved == true ifFalse: [^self].
	(now - lastActivity) abs < 5000 ifTrue: [^self].
	(lastSave notNil and: [(now - lastSave) abs < 30000]) ifTrue: [^self].
	self saveAt: now!
saveAt: now
	unsaved := false.
	lastSave := now.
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
	nothing on it. Make a Display, show the cursor, draw the windows. The
	host's clock and its count of events have begun again."
	unsaved := false.
	lastSave := nil.
	seenEvents := Sensor eventCount.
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
	v := StandardSystemView label: 'Workspace' frame: (self fit: (200 @ 180 extent: 360 @ 200)).
	v addSubView: (TextView on: (StringHolder on: self workspaceText)).
	self schedule: v controller!
openSystemWorkspace
	"Smalltalk-80's System Workspace: things to try, and how."
	| v |
	v := StandardSystemView label: 'System Workspace' frame: (self fit: (190 @ 214 extent: 420 @ 240)).
	v addSubView: (TextView on: (StringHolder on: self systemWorkspaceText)).
	self schedule: v controller!
systemWorkspaceText
	| s |
	s := ''.
	#(
	  '"Smalltalk-80, in Balloon. Each line below is something to try: put the caret in it (a click), and press the yellow button (the right one, or Control and the left) for a menu: do it, print it, inspect it. Ctrl-D does it and Ctrl-P prints its value, from the keyboard. docs/GUIDE.md tells more."'
	  ''
	  '"--- The mouse ---"'
	  '"Red (left): select; drag a window by its label."'
	  '"Yellow (right, or Ctrl-click): what to do with the selection."'
	  '"Blue (middle, or Option-click): what to do with the window: move, frame (draw its new size), collapse, under, close. The panel at the bottom right of the page can swap yellow and blue."'
	  '"On the gray: open a browser, a workspace, the transcript; save."'
	  ''
	  '"--- Evaluating ---"'
	  '3 + 4'
	  '100 factorial'
	  '(2 raisedTo: 100) printString size'
	  '(1 / 3) + (1 / 6)'
	  '2 sqrt'
	  '0.1 + 0.2'
	  '#(3 1 2) asSortedArray'
	  '''hello'' asUppercase reversed'
	  'Transcript show: ''Hello from Balloon''; cr'
	  ''
	  '"--- Browsing and changing the system ---"'
	  'Browser open'
	  'Smalltalk implementorsOf: #printString'
	  'MessageSet open: ''senders of printString:'' on: (Smalltalk sendersOf: #printString:)'
	  '"In a browser: choose a category, a class, a protocol, a method; edit its text and accept it (the yellow menu) to compile it. Choose a category and no class to define a new class."'
	  ''
	  '"--- Inspecting ---"'
	  '(3 @ 4) inspect'
	  'Smalltalk inspect'
	  ''
	  '"--- Errors and the debugger ---"'
	  '3 zork'
	  '"A notifier: proceed, debug or abandon. In the debugger, each frame''s source shows where it stands; step, send, restart."'
	  ''
	  '"--- Processes ---"'
	  '[5 timesRepeat: [Transcript show: ''tick''; cr. (Delay forMilliseconds: 500) wait]] forkAt: 3'
	  '[3 zork] fork'
	  ''
	  '"--- Graphics ---"'
	  '(Pen new defaultNib: 2) place: 40 @ 300; goto: 200 @ 200; goto: 300 @ 320'
	  'Display reverse: (0 @ 0 extent: 100 @ 50)'
	  'ScheduledControllers restore'
	  ''
	  '"--- Keeping it ---"'
	  '"A snapshot is saved by itself a moment after you stop; or:"'
	  'Smalltalk snapshot'
	  'Smalltalk forgetSnapshot'
	  'Compiler recompileAll'
	  '') do: [:line | s := s , line , (String with: Character lf)].
	^s!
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
	  'text, and press the yellow button (the right one, or'
	  'Control with the left) for a menu: do it, print it,'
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
