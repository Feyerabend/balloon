"The tutorial's first class, a counter, and a window on it. Drop this
file on Balloon's page, open the file list (on the gray), choose it, and
file it in; or type it in a browser, as the tutorial does. Then, in a
workspace: Counter new open"!

Object subclass: #Counter
	instanceVariableNames: 'count'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Tutorial'!

!Counter methodsFor: 'counting'!
count
	count == nil ifTrue: [count := 0].
	^count!
increment
	count := self count + 1.
	self changed: #lines!
reset
	count := 0.
	self changed: #lines! !

!Counter methodsFor: 'window'!
lines
	"What the window shows: a list of one line."
	^Array with: 'count: ' , self count printString!
index
	^0!
index: anInteger
	^self!
menu
	"The yellow button's menu in the window: label and message pairs."
	^#(('increment' #increment) ('reset' #reset))!
open
	"A window on the receiver: a list view of its lines, with its menu."
	| v |
	v := StandardSystemView label: 'Counter' frame: (100 @ 100 extent: 220 @ 60).
	v addSubView: (ListView on: self list: #lines selected: #index changeSelected: #index: menu: #menu).
	ScheduledControllers openView: v! !
