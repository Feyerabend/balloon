"The Star desktop, as a layer of Smalltalk-80 (S1a).

The Xerox 8010 (1981) put the office on the screen: documents, folders,
a printer, baskets for mail in and out, as icons on a desktop. You
select a thing, then say what to do with it, by one of a few keys that
mean the same everywhere: OPEN, PROPS, MOVE, COPY, DELETE, AGAIN, UNDO.
MOVE and COPY then ask where: point at a folder, the printer, or a place
on the desktop. There is no wastebasket; DELETE deletes, and UNDO brings
it back. A line at the top of the screen says what is going on.

The Star was written in Mesa, not Smalltalk. This is a what-if: its
desktop made of Smalltalk-80's objects, on the same machine, under the
same windows, with the browser and the debugger a menu away (the yellow
or blue button on the desktop). Our own drawings and words throughout.

StarManager is the ControlManager of the Star edition (System edition
1): the desktop is where the Smalltalk-80 screen had its gray."!

Object subclass: #StarObject
	instanceVariableNames: 'name'
	classVariableNames: 'Icons'
	poolDictionaries: ''
	category: 'Star-Objects'!

StarObject subclass: #StarDocument
	instanceVariableNames: 'text'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

StarObject subclass: #StarFolder
	instanceVariableNames: 'contents index'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

StarFolder subclass: #StarBasket
	instanceVariableNames: 'incoming'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

StarObject subclass: #StarPrinter
	instanceVariableNames: 'printed'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

Object subclass: #DesktopIcon
	instanceVariableNames: 'object location'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Desktop'!

Object subclass: #StarDesktop
	instanceVariableNames: 'icons selection pending message lastCommand undo'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Desktop'!

ControlManager subclass: #StarManager
	instanceVariableNames: 'desktop'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Desktop'!

!StarObject class methodsFor: 'instance creation'!
named: aString
	^self new setName: aString! !

!StarObject class methodsFor: 'icons'!
icon: aSymbol
	"The 48 by 48 picture of a kind of thing, drawn the first time it is
	wanted."
	| form |
	Icons == nil ifTrue: [Icons := Dictionary new].
	^Icons at: aSymbol ifAbsent: [
		form := Form width: 48 height: 48.
		form fillWhite.
		self perform: ('draw' , aSymbol , ':') asSymbol with: (Pen on: form).
		Icons at: aSymbol put: form.
		form]!
drawDocument: pen
	"A page with its corner folded, and lines of text."
	pen defaultNib: 1.
	pen place: 9 @ 3; goto: 30 @ 3; goto: 39 @ 12; goto: 39 @ 45; goto: 9 @ 45; goto: 9 @ 3.
	pen place: 30 @ 3; goto: 30 @ 12; goto: 39 @ 12.
	#(17 21 25 29 33) do: [:y | pen place: 14 @ y; goto: 34 @ y].
	pen place: 14 @ 37; goto: 26 @ 37!
drawFolder: pen
	"A folder, its tab up and to the left, a page showing."
	pen defaultNib: 1.
	pen place: 4 @ 14; goto: 6 @ 9; goto: 18 @ 9; goto: 20 @ 14.
	pen place: 10 @ 11; goto: 40 @ 11; goto: 40 @ 14.
	pen defaultNib: 2.
	pen place: 3 @ 14; goto: 44 @ 14; goto: 44 @ 41; goto: 3 @ 41; goto: 3 @ 14!
drawBasket: pen
	"A tray, seen from the front and a little above."
	pen defaultNib: 2.
	pen place: 3 @ 26; goto: 44 @ 26; goto: 40 @ 42; goto: 7 @ 42; goto: 3 @ 26.
	pen defaultNib: 1.
	pen place: 6 @ 31; goto: 41 @ 31.
	pen place: 10 @ 26; goto: 14 @ 20; goto: 37 @ 20; goto: 37 @ 26!
drawInBasket: pen
	"The tray, and an arrow into it."
	self drawBasket: pen.
	pen defaultNib: 2.
	pen place: 23 @ 2; goto: 23 @ 16.
	pen place: 17 @ 10; goto: 23 @ 16; goto: 29 @ 10!
drawOutBasket: pen
	"The tray, and an arrow out of it."
	self drawBasket: pen.
	pen defaultNib: 2.
	pen place: 23 @ 16; goto: 23 @ 2.
	pen place: 17 @ 8; goto: 23 @ 2; goto: 29 @ 8!
drawPrinter: pen
	"A printer: a sheet going in at the top, the body, a tray of paper."
	pen defaultNib: 1.
	pen place: 14 @ 4; goto: 34 @ 4; goto: 34 @ 18.
	pen place: 14 @ 4; goto: 14 @ 18.
	#(9 13) do: [:y | pen place: 18 @ y; goto: 30 @ y].
	pen defaultNib: 2.
	pen place: 4 @ 18; goto: 44 @ 18; goto: 44 @ 34; goto: 4 @ 34; goto: 4 @ 18.
	pen defaultNib: 1.
	pen place: 10 @ 26; goto: 38 @ 26.
	pen place: 37 @ 21; goto: 40 @ 21.
	pen place: 9 @ 34; goto: 6 @ 43; goto: 42 @ 43; goto: 39 @ 34! !

!StarObject methodsFor: 'accessing'!
name
	^name!
name: aString
	name := aString!
iconKind
	^self subclassResponsibility!
icon
	^StarObject icon: self iconKind!
kindName
	^self subclassResponsibility!
printString
	^'a ' , self kindName , ' ' , name printString! !

!StarObject methodsFor: 'testing'!
canHold: aStarObject
	"Whether MOVE or COPY can put aStarObject into the receiver."
	^false!
isDeletable
	^true! !

!StarObject methodsFor: 'operations'!
open
	"Open a window on the receiver."
	^self subclassResponsibility!
receive: aStarObject on: aDesktop
	"aStarObject has been moved or copied here; answer what to say."
	^nil!
duplicate
	"A copy, for COPY: its own name and its own contents."
	^self copy setName: name! !

!StarObject methodsFor: 'private'!
setName: aString
	name := aString!
windowFrame
	"Where a window on the receiver opens: cascaded, right of the first
	two columns of icons and below the message line."
	| n w |
	n := ScheduledControllers controllers size \\ 6.
	w := (Display width - 300 - (n * 22)) min: 520.
	w < 240 ifTrue: [^(80 + (n * 16)) @ (30 + (n * 16)) extent: ((Display width - 88 - (n * 16)) min: 440) @ ((Display height - 40 - (n * 16)) min: 300)].
	^(288 + (n * 22)) @ (34 + (n * 22)) extent: w @ ((Display height - 60 - (n * 22)) min: 340)! !

!StarDocument methodsFor: 'accessing'!
text
	text == nil ifTrue: [text := ''].
	^text!
acceptText: aString
	text := aString!
iconKind
	^#Document!
kindName
	^'document'! !

!StarDocument methodsFor: 'operations'!
open
	| v |
	v := StandardSystemView label: name frame: self windowFrame.
	v model: self.
	v addSubView: (TextView on: self aspect: #text change: #acceptText:).
	ScheduledControllers openView: v!
duplicate
	^(StarDocument named: name) acceptText: self text copy; yourself! !

!StarFolder methodsFor: 'accessing'!
contents
	contents == nil ifTrue: [contents := OrderedCollection new].
	^contents!
add: aStarObject
	self contents addLast: aStarObject.
	self changed: #list.
	^aStarObject!
remove: aStarObject
	contents := (self contents reject: [:o | o == aStarObject]) asOrderedCollection.
	self changed: #list; changed: #index!
iconKind
	^#Folder!
kindName
	^'folder'! !

!StarFolder methodsFor: 'testing'!
canHold: aStarObject
	^aStarObject ~~ self and: [(aStarObject isKindOf: StarDocument) or: [aStarObject isKindOf: StarFolder]]! !

!StarFolder methodsFor: 'operations'!
open
	"A window listing what the folder holds; its menu opens one, or takes
	it out onto the desktop."
	| v |
	v := StandardSystemView label: name frame: self windowFrame.
	v model: self.
	v addSubView: (ListView on: self list: #list selected: #index changeSelected: #index: menu: #menu).
	ScheduledControllers openView: v!
receive: aStarObject on: aDesktop
	self add: aStarObject.
	^aStarObject name , ' is in ' , name!
duplicate
	| f |
	f := self class named: name.
	self contents do: [:o | f add: o duplicate].
	^f! !

!StarFolder methodsFor: 'list'!
list
	^(self contents collect: [:o | o name , '   (' , o kindName , ')']) asArray!
index
	(index == nil or: [index > self contents size]) ifTrue: [^0].
	^index!
index: i
	index := i.
	self changed: #index!
menu
	^#(('open' #openChosen) ('to the desktop' #chosenToDesktop))!
chosen
	"The thing on the line chosen in the list."
	self index = 0 ifTrue: [^nil].
	^self contents at: self index!
openChosen
	| o |
	o := self chosen.
	o == nil ifFalse: [o open]!
chosenToDesktop
	| o |
	o := self chosen.
	o == nil ifTrue: [^self].
	self remove: o.
	ScheduledControllers desktop place: o near: self! !

!StarBasket methodsFor: 'accessing'!
setIncoming: aBoolean
	incoming := aBoolean!
iconKind
	^incoming == true ifTrue: [#InBasket] ifFalse: [#OutBasket]!
kindName
	^incoming == true ifTrue: ['in-basket'] ifFalse: ['out-basket']! !

!StarBasket methodsFor: 'testing'!
canHold: aStarObject
	^aStarObject isKindOf: StarDocument!
isDeletable
	^false! !

!StarBasket methodsFor: 'operations'!
receive: aStarObject on: aDesktop
	self add: aStarObject.
	incoming == true ifTrue: [^aStarObject name , ' is in the in-basket'].
	^aStarObject name , ' is in the out-basket, to be sent (there is no network here)'! !

!StarPrinter methodsFor: 'accessing'!
iconKind
	^#Printer!
kindName
	^'printer'! !

!StarPrinter methodsFor: 'testing'!
canHold: aStarObject
	^aStarObject isKindOf: StarDocument!
isDeletable
	^false! !

!StarPrinter methodsFor: 'operations'!
open
	ScheduledControllers desktop say: name , ': ' , (printed == nil ifTrue: ['nothing printed yet'] ifFalse: [printed printString , ' printed'])!
receive: aStarObject on: aDesktop
	"Printing: the document is not kept here, but goes back where it
	was (on the Star it went back once printed)."
	printed := (printed == nil ifTrue: [0] ifFalse: [printed]) + 1.
	^nil! !

!DesktopIcon class methodsFor: 'instance creation'!
on: aStarObject at: aPoint
	^self new setObject: aStarObject location: aPoint! !

!DesktopIcon methodsFor: 'accessing'!
object
	^object!
location
	^location!
location: aPoint
	location := aPoint!
frame
	"The picture and the name under it."
	^location extent: 72 @ 64!
pictureOrigin
	^location + (12 @ 0)!
labelBox
	| w |
	w := (StrikeFont default widthOf: object name) + 6 min: 84.
	^(location x + 36 - (w // 2)) @ (location y + 50) extent: w @ 13! !

!DesktopIcon methodsFor: 'displaying'!
displaySelected: aBoolean
	| box |
	object icon displayOn: Display at: self pictureOrigin rule: Form store.
	box := self labelBox.
	Display fillWhite: box.
	StrikeFont default displayString: object name on: Display at: box origin + (3 @ 1)
		clippingBox: box rule: Form store.
	aBoolean ifTrue: [
		Display reverse: (self pictureOrigin extent: 48 @ 48).
		Display reverse: box]! !

!DesktopIcon methodsFor: 'testing'!
containsPoint: aPoint
	^(self pictureOrigin extent: 48 @ 48) containsPoint: aPoint! !

!DesktopIcon methodsFor: 'private'!
setObject: aStarObject location: aPoint
	object := aStarObject.
	location := aPoint! !

!StarDesktop class methodsFor: 'instance creation'!
standard
	"The desktop of a new Star: a welcome, a note, a folder of reports,
	the baskets and a printer."
	| d reports |
	d := self new.
	reports := StarFolder named: 'Reports'.
	reports add: ((StarDocument named: 'Quarterly report') acceptText: 'Sales were up, a little, in every region.'; yourself).
	d add: ((StarDocument named: 'Welcome') acceptText: self welcomeText; yourself) column: 1 row: 1.
	d add: ((StarDocument named: 'Notes') acceptText: ''; yourself) column: 1 row: 2.
	d add: reports column: 1 row: 3.
	d add: ((StarBasket named: 'In') setIncoming: true; yourself) column: 2 row: 1.
	d add: ((StarBasket named: 'Out') setIncoming: false; yourself) column: 2 row: 2.
	d add: (StarPrinter named: 'Printer') column: 2 row: 3.
	^d!
welcomeText
	^'Welcome to the Star desktop, in Balloon.

Each picture is a thing in the office: a document, a folder, the baskets for mail in and out, a printer. Click one to select it, then press a key on the left of the screen (or F1 to F8) to say what to do with it:

OPEN (F1, or Return): a window on it, as this one.
PROPS (F2): its name, and what it is.
MOVE (F3): then click where it is to go: a folder, the printer (to print it), a basket, or a place on the desktop.
COPY (F4): the same, keeping the first.
DELETE (F5, or Backspace): it is gone; UNDO brings it back.
AGAIN (F6): the last command again, on what is selected now.
UNDO (F7): take back the last command.
STOP (F8, or Escape): forget a MOVE or COPY not yet done.

The line at the top says what is going on. The yellow or blue button on the desktop (Option- or Ctrl-click) gives the Smalltalk-80 menu: a browser, a workspace, the files, the clock. The desktop is made of Smalltalk objects: StarDesktop, StarDocument, StarFolder, in the category Star.'! !

!StarDesktop methodsFor: 'accessing'!
icons
	icons == nil ifTrue: [icons := OrderedCollection new].
	^icons!
selection
	^selection!
message
	message == nil ifTrue: [message := 'Select a thing, then press a key on the left.'].
	^message!
add: aStarObject column: c row: r
	^self add: aStarObject at: (self gridOrigin + ((c - 1 * 88) @ (r - 1 * 76)))!
add: aStarObject at: aPoint
	| icon |
	icon := DesktopIcon on: aStarObject at: aPoint.
	self icons addLast: icon.
	^icon!
place: aStarObject near: aFolder
	"Put aStarObject on the desktop, by the icon of aFolder if it is there."
	| by |
	by := self icons detect: [:i | i object == aFolder] ifNone: [nil].
	self add: aStarObject at: (by == nil ifTrue: [self gridOrigin] ifFalse: [by location + (24 @ 24)]).
	self say: aStarObject name , ' is on the desktop'! !

!StarDesktop methodsFor: 'layout'!
keys
	"The keys on the left, as on the Star's keyboard: name, character."
	^#(('OPEN' 128) ('PROPS' 129) ('MOVE' 130) ('COPY' 131) ('DELETE' 132) ('AGAIN' 133) ('UNDO' 134) ('STOP' 135))!
messageBox
	^0 @ 0 extent: Display width @ 18!
keysBox
	^0 @ 18 corner: 72 @ Display height!
keyBox: i
	^(8 @ (30 + (i - 1 * 40))) extent: 56 @ 32!
area
	"Where the icons are."
	^72 @ 18 corner: Display extent!
gridOrigin
	^96 @ 34! !

!StarDesktop methodsFor: 'displaying'!
display
	Display fill: self area mask: Form lightGray.
	self displayMessage.
	self displayKeys.
	self icons do: [:i | i displaySelected: i == selection]!
displayMessage
	| box |
	box := self messageBox.
	Display fillWhite: box.
	Display fillBlack: (box left @ (box bottom - 1) corner: box corner).
	StrikeFont bold displayString: self message on: Display at: 8 @ 3
		clippingBox: box rule: Form store!
displayKeys
	| box label |
	Display fillWhite: self keysBox.
	Display fillBlack: ((self keysBox right - 1) @ self keysBox top corner: self keysBox corner).
	self keys doWithIndex: [:k :i |
		box := self keyBox: i.
		Display border: box width: 1.
		Display border: (box insetBy: 2) width: 1.
		label := k at: 1.
		StrikeFont default displayString: label on: Display
			at: (box center x - ((StrikeFont default widthOf: label) // 2)) @ (box top + 5)
			clippingBox: box rule: Form store.
		StrikeFont default displayString: 'F' , i printString on: Display
			at: (box center x - 5) @ (box top + 17) clippingBox: box rule: Form store]!
say: aString
	"Put aString in the line at the top (and in the Transcript)."
	message := aString.
	Transcript show: aString; cr.
	ScheduledControllers restore! !

!StarDesktop methodsFor: 'mouse'!
redButtonAt: aPoint
	"A click: on a key, press it; with a MOVE or COPY waiting, that is
	where; else select the icon under it, or nothing."
	| i |
	self keys doWithIndex: [:k :n | ((self keyBox: n) containsPoint: aPoint) ifTrue: [^self key: (k at: 2)]].
	pending notNil ifTrue: [^self finish: pending at: aPoint].
	i := self iconAt: aPoint.
	selection := i.
	self say: (i == nil
		ifTrue: ['Nothing is selected.']
		ifFalse: [i object name , ', a ' , i object kindName , ', is selected.'])!
iconAt: aPoint
	self icons reverseDo: [:i | (i containsPoint: aPoint) ifTrue: [^i]].
	^nil! !

!StarDesktop methodsFor: 'keys'!
key: code
	"A key: the Star's commands, from the keys on the left, F1 to F8, and
	Return, Backspace and Escape."
	(code = 128 or: [code = 13]) ifTrue: [^self open].
	code = 129 ifTrue: [^self props].
	code = 130 ifTrue: [^self start: #move].
	code = 131 ifTrue: [^self start: #copy].
	(code = 132 or: [code = 8 or: [code = 127]]) ifTrue: [^self delete].
	code = 133 ifTrue: [^self again].
	code = 134 ifTrue: [^self undo].
	(code = 135 or: [code = 27]) ifTrue: [^self stop]!
open
	selection == nil ifTrue: [^self say: 'Select something to OPEN first.'].
	self say: 'Opened ' , selection object name , '.'.
	selection object open!
props
	"S1a's property sheet: the name, asked for, and what the thing is."
	| name |
	selection == nil ifTrue: [^self say: 'Select something first: PROPS shows its properties.'].
	name := Prompter request: 'Name of this ' , selection object kindName initialAnswer: selection object name.
	(name isEmpty or: [name = selection object name]) ifTrue: [^self say: selection object printString].
	self rename: selection to: name!
start: aSymbol
	selection == nil ifTrue: [^self say: 'Select something to ' , (aSymbol == #move ifTrue: ['MOVE'] ifFalse: ['COPY']) , ' first.'].
	pending := aSymbol.
	self say: (aSymbol == #move ifTrue: ['MOVE'] ifFalse: ['COPY']) , ' ' , selection object name ,
		' to where? Click a folder, a basket, the printer, or a place on the desktop.'!
stop
	pending == nil ifTrue: [^self say: 'Nothing to stop.'].
	pending := nil.
	self say: 'Stopped.'!
delete
	selection == nil ifTrue: [^self say: 'Select something to DELETE first.'].
	selection object isDeletable ifFalse: [^self say: 'The ' , selection object kindName , ' cannot be deleted.'].
	self remember: #delete.
	self deleteIcon: selection!
again
	lastCommand == nil ifTrue: [^self say: 'There is nothing to do again.'].
	selection == nil ifTrue: [^self say: 'Select something for AGAIN first.'].
	(lastCommand at: 1) == #delete ifTrue: [^self delete].
	^self do: (lastCommand at: 1) to: (lastCommand at: 2) at: (lastCommand at: 3)!
undo
	| u |
	undo == nil ifTrue: [^self say: 'There is nothing to undo.'].
	u := undo.
	undo := nil.
	u value.
	self say: 'Undone.'! !

!StarDesktop methodsFor: 'commands'!
finish: aSymbol at: aPoint
	"The second half of MOVE or COPY: aPoint is where to."
	| target |
	pending := nil.
	(self area containsPoint: aPoint) ifFalse: [^self say: 'Stopped: that is not on the desktop.'].
	target := self iconAt: aPoint.
	target == selection ifTrue: [target := nil].
	^self do: aSymbol to: (target == nil ifTrue: [nil] ifFalse: [target object]) at: aPoint!
do: aSymbol to: aStarObject at: aPoint
	"MOVE or COPY the selection into aStarObject, or with none, to aPoint
	on the desktop."
	| icon thing said old |
	icon := selection.
	aStarObject == nil ifTrue: [
		lastCommand := Array with: aSymbol with: nil with: aPoint.
		aSymbol == #move ifTrue: [
			old := icon location.
			icon location: (self keepInArea: aPoint - (36 @ 24)).
			undo := [icon location: old].
			^self say: 'Moved ' , icon object name , '.'].
		thing := icon object duplicate.
		selection := self add: thing at: (self keepInArea: aPoint - (36 @ 24)).
		undo := [self removeIcon: selection].
		^self say: 'Copied ' , thing name , '.'].
	(aStarObject canHold: icon object) ifFalse: [
		^self say: 'The ' , aStarObject kindName , ' cannot take ' , icon object name , '.'].
	lastCommand := Array with: aSymbol with: aStarObject with: aPoint.
	thing := aSymbol == #move ifTrue: [icon object] ifFalse: [icon object duplicate].
	said := aStarObject receive: thing on: self.
	(aStarObject isKindOf: StarPrinter) ifTrue: [
		undo := nil.
		^self say: 'Printed ' , thing name , ' on ' , aStarObject name , ' (on no paper: there is no printer here).'].
	aSymbol == #move ifTrue: [
		self removeIcon: icon.
		undo := [aStarObject remove: thing. self icons addLast: icon]]
		ifFalse: [undo := [aStarObject remove: thing]].
	self say: said!
remember: aSymbol
	lastCommand := Array with: aSymbol with: nil with: nil!
deleteIcon: anIcon
	self removeIcon: anIcon.
	undo := [self icons addLast: anIcon].
	self say: 'Deleted ' , anIcon object name , '. UNDO brings it back.'!
removeIcon: anIcon
	icons := (self icons reject: [:i | i == anIcon]) asOrderedCollection.
	selection == anIcon ifTrue: [selection := nil]!
rename: anIcon to: aString
	| old |
	old := anIcon object name.
	anIcon object name: aString.
	undo := [anIcon object name: old].
	self say: old , ' is now called ' , aString , '.'!
keepInArea: aPoint
	| a |
	a := self area.
	^((aPoint x max: a left + 4) min: a right - 76) @ ((aPoint y max: a top + 4) min: a bottom - 68)! !

!StarManager class methodsFor: 'instance creation'!
open
	"The Star desktop on the Display, if there is one; it never returns."
	DisplayScreen open == nil ifTrue: [^nil].
	ScheduledControllers := self new.
	^ScheduledControllers start! !

!StarManager methodsFor: 'scheduling'!
start
	controllers := OrderedCollection new.
	screenController := ScreenController new.
	uiProcess := Processor activeProcess.
	pending := OrderedCollection new.
	desktop := StarDesktop standard.
	Cursor normal show.
	self restore.
	Transcript show: 'Balloon: the Star desktop is open'; cr.
	^self run!
cycle
	"As Smalltalk-80's, but with the mouse over no window, the desktop
	has it, and the keys."
	| c |
	self checkScreen.
	self openPendingDebuggers.
	(active notNil and: [active isControlWanted]) ifTrue: [self noteActivity. ^active startUp].
	c := self controllerAt: Sensor mousePoint.
	c == nil ifTrue: [^self desktopActivity].
	Sensor anyButtonPressed ifFalse: [self saveIfIdle. ^System yield].
	self noteActivity.
	self promote: c.
	c startUp!
desktopActivity
	| key |
	key := Sensor keyboard.
	key notNil ifTrue: [self noteActivity. ^desktop key: key value].
	Sensor redButtonPressed ifTrue: [
		self noteActivity.
		desktop redButtonAt: Sensor mousePoint.
		^Sensor waitNoButton].
	Sensor anyButtonPressed ifTrue: [self noteActivity. ^screenController startUp].
	self saveIfIdle.
	System yield!
restore
	desktop display.
	controllers do: [:c | c view display]!
desktop
	^desktop! !
