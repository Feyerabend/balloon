"The tutorial's Star thing: a note on the desktop, with its own icon,
window and property sheet. File it in in the Star edition (star.html),
then, in a workspace (the yellow button on the desktop): StarNote example"!

StarObject subclass: #StarNote
	instanceVariableNames: 'text'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Tutorial'!

!StarNote class methodsFor: 'examples'!
example
	"A note on the desktop, at 400 @ 300."
	ScheduledControllers desktop
		add: ((StarNote named: 'Hello') text: 'A note of my own.'; yourself)
		at: 400 @ 300.
	ScheduledControllers restore! !

!StarNote methodsFor: 'accessing'!
text
	text == nil ifTrue: [^''].
	^text!
text: aString
	text := aString.
	self changed: #text!
iconKind
	"Its picture is drawn by StarObject class>>drawNote:, below."
	^#Note!
kindName
	^'note'! !

!StarNote methodsFor: 'properties'!
properties
	"Its property sheet: the name and the text can be typed."
	^#(('Name' #name #text) ('Kind' #kindName #info) ('Text' #text #text))! !

!StarNote methodsFor: 'windows'!
window
	"OPEN: a window with the text, which accept keeps."
	| v |
	v := StarWindow on: self commands: #(('Props' #props) ('Close' #close)).
	v addSubView: (TextView on: self aspect: #text change: #text:).
	^v! !

!StarObject class methodsFor: 'icons'!
drawNote: pen
	"A sheet with its corner turned up."
	pen defaultNib: 2.
	pen place: 8 @ 8; goto: 40 @ 8; goto: 40 @ 32; goto: 28 @ 44; goto: 8 @ 44; goto: 8 @ 8.
	pen defaultNib: 1.
	pen place: 40 @ 32; goto: 28 @ 32; goto: 28 @ 44.
	#(16 22 28) do: [:y | pen place: 14 @ y; goto: 34 @ y]! !
