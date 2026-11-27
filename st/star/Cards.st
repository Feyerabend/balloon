"Card stacks (S4b): cards of text, linked by buttons, after the
hypertext of the time: NoteCards (Xerox PARC, 1984), cards and the
typed links between them, with a browser of the whole; and the stacks
of cards with buttons that came after. Our own words and drawings.

A StarCardStack is a desktop thing; its cards are StarCards, each a
document: the same editor, looks, fields and frames. A StarButton is
anchored in a card's text as a frame is: a word in a box. Pressed, it
goes to the card it names, or runs its script, Smalltalk, in which
stack and card are the stack and the card it is on (stack go: 'Index').
The window shows one card, with <, >, New card, Map and Edit in its
header; in Edit, a click selects a button, again for its sheet, as a
field; else a click presses it. Map lists the cards, each with the
cards its buttons go to."!

StarDocument subclass: #StarCard
	instanceVariableNames: 'stack'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Cards'!

StarObject subclass: #StarCardStack
	instanceVariableNames: 'cards current editing'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Cards'!

Object subclass: #StarButton
	instanceVariableNames: 'label target script block'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Cards'!

Object subclass: #StarCardMap
	instanceVariableNames: 'stack index'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Cards'!

Object subclass: #StarButtonLooks
	instanceVariableNames: 'editor document'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Cards'!

!StarCard methodsFor: 'accessing'!
stack
	^stack!
stack: aStarCardStack
	stack := aStarCardStack!
kindName
	^'card'!
iconKind
	^#Document!
isEditing
	^stack notNil and: [stack isEditing]!
windowLabel
	stack == nil ifTrue: [^name].
	^stack windowLabel! !

!StarCard methodsFor: 'commands in windows'!
starPropsIn: aController
	"A button's sheet, if one is selected; else a field's, a frame's, the
	text's looks, as in a document; with nothing selected, the card's
	(its name)."
	| e |
	e := aController editor.
	(e notNil and: [e selectedButton notNil]) ifTrue: [
		^StarPropertySheet openOn: (StarButtonLooks on: e document: self)].
	(e notNil and: [e hasSelection not and: [e selectedField == nil and: [e selectedFrame == nil]]]) ifTrue: [
		^StarPropertySheet openOn: self].
	^super starPropsIn: aController!
duplicate
	| c |
	c := StarCard named: name.
	c richText: self richText copy.
	^c! !

!StarCardStack class methodsFor: 'instance creation'!
named: aString cards: anArray
	"A stack of cards, each made from an Array of its name and its
	paragraphs (as StarText fromParagraphs: takes them), in which @ is a
	button: the buttons, in order, are pairs of label and the card they go
	to, after the cards."
	| s |
	s := self named: aString.
	anArray do: [:spec | s addCard: (s card: (spec at: 1) paragraphs: (spec at: 2) buttons: (spec at: 3))].
	^s! !

!StarCardStack methodsFor: 'accessing'!
cards
	cards == nil ifTrue: [cards := OrderedCollection new].
	^cards!
current
	"The card shown."
	self cards isEmpty ifTrue: [self addCard: (StarCard named: 'Card 1')].
	(current == nil or: [current > self cards size]) ifTrue: [current := 1].
	^self cards at: current!
addCard: aStarCard
	aStarCard stack: self.
	self cards addLast: aStarCard.
	^aStarCard!
iconKind
	^#CardStack!
kindName
	^'card stack'!
isEditing
	^editing == true!
countString
	^self cards size printString , ' cards'!
windowLabel
	^name , ': ' , self current name , (self isEditing ifTrue: ['  (editing)'] ifFalse: [''])! !

!StarCardStack methodsFor: 'properties'!
properties
	^#(('Name' #name #text) ('Kind' #kindName #info) ('Holds' #countString #info))! !

!StarCardStack methodsFor: 'going'!
go: aString
	"Go to the card named aString (case does not matter)."
	| i |
	i := 0.
	self cards doWithIndex: [:c :k | (i = 0 and: [c name asLowercase = aString asLowercase]) ifTrue: [i := k]].
	i = 0 ifTrue: [^self desktop say: 'There is no card ' , aString printString , ' in ' , name , '.'].
	^self goToCard: i!
goToCard: i
	"Show card i, in the window if it is open."
	| v |
	current := ((i - 1) \\ self cards size) + 1.
	v := ScheduledControllers tileWhere: [:m | m == self].
	v == nil ifFalse: [self showIn: v].
	self desktop post: name , ': ' , self current name!
next
	^self goToCard: self indexOf + 1!
previous
	^self goToCard: self indexOf - 1!
first
	^self goToCard: 1!
indexOf
	self current.
	^current! !

!StarCardStack methodsFor: 'windows'!
window
	| v |
	v := StarWindow on: self commands: #(('<' #previous:) ('>' #next:) ('New card' #newCard:) ('Map' #map:) ('Edit' #edit:) ('Close' #close)).
	v addSubView: (StarDocumentView new model: self current; yourself).
	^v!
showIn: aWindow
	"The window shows the current card: a new view on it."
	| old |
	old := aWindow subViews isEmpty ifTrue: [nil] ifFalse: [aWindow subViews first].
	old == nil ifFalse: [
		old release.
		[aWindow subViews isEmpty] whileFalse: [aWindow subViews removeFirst]].
	aWindow addSubView: (StarDocumentView new model: self current; yourself).
	aWindow display!
previous: aController
	self previous!
next: aController
	self next!
newCard: aController
	"A new card after the one shown, and to it."
	| c n |
	n := self cards size + 1.
	c := StarCard named: 'Card ' , n printString.
	c stack: self.
	self insert: c after: self indexOf.
	self goToCard: self indexOf + 1.
	self desktop say: 'A new card in ' , name , ': PROPS, with nothing selected, gives its name.'!
edit: aController
	"Edit: a click on a button selects it; again, browse: a click presses it."
	| v |
	editing := self isEditing not.
	v := ScheduledControllers tileWhere: [:m | m == self].
	v == nil ifFalse: [v display].
	self desktop say: (self isEditing
		ifTrue: ['Editing ' , name , ': a click selects a button, again for its sheet; new button is on the yellow menu.']
		ifFalse: ['Browsing ' , name , ': a click on a button presses it.'])!
map: aController
	StarCardMap new setStack: self; open! !

!StarCardStack methodsFor: 'commands in windows'!
starOpenIn: aController
	self desktop say: name , ' is open: < and > go through its cards, Map shows them all.'!
starPropsIn: aController
	^self current starPropsIn: aController!
starUndoIn: aController
	^self current starUndoIn: aController! !

!StarCardStack methodsFor: 'copying'!
duplicate
	| s |
	s := StarCardStack named: name.
	self cards do: [:c | s addCard: c duplicate].
	^s! !

!StarCardStack methodsFor: 'private'!
insert: aCard after: i
	| new |
	new := OrderedCollection new.
	self cards doWithIndex: [:c :k |
		new addLast: c.
		k = i ifTrue: [new addLast: aCard]].
	cards := new!
card: aString paragraphs: paragraphs buttons: pairs
	| c t i |
	c := StarCard named: aString.
	c richText: (StarText fromParagraphs: paragraphs).
	t := c richText.
	pairs do: [:p |
		i := t string indexOf: $@.
		t replaceFrom: i to: i with: (StarText withFrame: (StarButton label: (p at: 1) target: (p at: 2)))].
	^c! !

!StarButton class methodsFor: 'instance creation'!
label: aString target: cardName
	^self new label: aString; target: cardName; yourself! !

!StarButton methodsFor: 'accessing'!
isField
	^false!
isFrame
	^false!
isButton
	^true!
label
	label == nil ifTrue: [^'Button'].
	^label!
label: aString
	label := aString!
name
	^self label!
name: aString
	label := aString!
target
	"The name of the card it goes to, or empty."
	target == nil ifTrue: [^''].
	^target!
target: aString
	target := aString!
script
	"Smalltalk, run when it is pressed, with stack and card: or empty."
	script == nil ifTrue: [^''].
	^script!
script: aString
	script := aString.
	block := nil! !

!StarButton methodsFor: 'pressing'!
pressOn: aCard
	"Run the script, if it has one; else go to the card it names."
	| f v |
	self script isEmpty ifFalse: [
		f := StarField named: 'script' formula: self script format: ''.
		v := f evaluateWith: (Array with: ((aCard respondsTo: #stack) ifTrue: [aCard stack] ifFalse: [nil]) with: aCard)
			names: #('stack' 'card').
		v isFieldError ifTrue: [^aCard desktop say: 'The script of ' , self label , ': ' , v message].
		^v].
	self target isEmpty ifTrue: [^aCard desktop say: 'The button ' , self label , ' goes nowhere: in Edit, its sheet says where.'].
	((aCard respondsTo: #stack) and: [aCard stack notNil]) ifFalse: [
		^aCard desktop say: 'The button ' , self label , ' is not on a card.'].
	^aCard stack go: self target! !

!StarButton methodsFor: 'in the text'!
font
	^StrikeFont bold!
width
	^(self font widthOf: self label) + 16!
extent
	^self width @ self lineHeight!
lineAscent
	^self font ascent + 4!
lineHeight
	^self font height + 9!
displayIn: aForm at: aPoint clippingBox: box screen: onScreen
	"The label in a box with a shadow, as a key on the screen."
	| r |
	r := aPoint extent: (self width - 2) @ (self lineHeight - 3).
	(r intersects: box) ifFalse: [^self].
	aForm fillWhite: (r intersect: box).
	self border: r on: aForm in: box.
	self fill: ((r left + 2) @ r bottom extent: r width @ 2) on: aForm in: box.
	self fill: (r right @ (r top + 2) extent: 2 @ r height) on: aForm in: box.
	self font displayString: self label on: aForm at: (r left + 7) @ (r top + 3) clippingBox: (r intersect: box) rule: Form paint!
border: r on: aForm in: box
	self fill: (r origin extent: r width @ 1) on: aForm in: box.
	self fill: (r left @ (r bottom - 1) extent: r width @ 1) on: aForm in: box.
	self fill: (r origin extent: 1 @ r height) on: aForm in: box.
	self fill: ((r right - 1) @ r top extent: 1 @ r height) on: aForm in: box!
fill: aRectangle on: aForm in: box
	(aRectangle intersects: box) ifTrue: [aForm fillBlack: (aRectangle intersect: box)]! !

!StarButton methodsFor: 'copying'!
duplicate
	^(StarButton label: self label target: self target) script: self script; yourself! !

!StarButtonLooks class methodsFor: 'instance creation'!
on: aController document: aStarDocument
	^self new setEditor: aController document: aStarDocument! !

!StarButtonLooks methodsFor: 'property sheets'!
button
	^editor selectedButton!
name
	self button == nil ifTrue: [^'a button'].
	^'the button ' , self button label!
sheetKey
	^self!
sheetLabel
	^'Button in ' , document name!
properties
	^#(('Name' #label #text) ('Go to' #target #text) ('Script' #script #text))!
propertyAt: aSymbol
	self button == nil ifTrue: [^''].
	^self button perform: aSymbol!
changeAll: pairs
	editor changeButton: pairs!
afterSheet
	(ScheduledControllers controllers includes: editor view topView controller) ifTrue: [
		ScheduledControllers starFocus: editor view topView controller]! !

!StarButtonLooks methodsFor: 'private'!
setEditor: aController document: aStarDocument
	editor := aController.
	document := aStarDocument! !

!StarCardMap methodsFor: 'accessing'!
windowLabel
	^'Map of ' , stack name!
list
	"Each card, and the cards its buttons go to."
	^stack cards asArray collect: [:c | self lineFor: c]!
lineFor: aCard
	| s targets |
	targets := (aCard richText anchored select: [:o | o isButton and: [o target isEmpty not]]) collect: [:b | b target].
	s := aCard name.
	targets isEmpty ifFalse: [
		s := s , '  ->  '.
		targets doWithIndex: [:t :i | s := s , (i > 1 ifTrue: [', '] ifFalse: ['']) , t]].
	^s!
index
	(index == nil or: [index > stack cards size]) ifTrue: [^0].
	^index!
index: i
	index := i.
	self changed: #index.
	i > 0 ifTrue: [stack goToCard: i]!
menu
	^nil!
desktop
	^ScheduledControllers desktop! !

!StarCardMap methodsFor: 'windows'!
open
	| v |
	v := ScheduledControllers tileWhere: [:m | (m isKindOf: StarCardMap) and: [m stack == stack]].
	v == nil ifFalse: [^ScheduledControllers focusTile: v].
	v := StarWindow on: self commands: #(('Close' #close)).
	v addSubView: (StarListView on: self list: #list selected: #index changeSelected: #index: menu: #menu).
	ScheduledControllers openStarWindow: v.
	self desktop say: 'The map of ' , stack name , ': choose a card to go to it.'!
stack
	^stack! !

!StarCardMap methodsFor: 'commands in windows'!
starOpenIn: aController
	self desktop say: 'Choose a card in the map to go to it.'!
starPropsIn: aController
	self starOpenIn: aController!
starMove: isMove in: aController
	self starOpenIn: aController!
starDeleteIn: aController
	self starOpenIn: aController!
starAgainIn: aController
	self starOpenIn: aController!
starUndoIn: aController
	self desktop undo! !

!StarCardMap methodsFor: 'private'!
setStack: aStarCardStack
	stack := aStarCardStack! !
