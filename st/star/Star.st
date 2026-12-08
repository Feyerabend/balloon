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
1): the desktop is where the Smalltalk-80 screen had its gray.

Windows on Star things (S1b) are StarWindows: they do not overlap, as
Star 1's did not, but share the right of the screen, one above another,
and their commands are in the header. The window last used has the
focus (its header reversed): the keys on the left, and what is typed,
go to it until the desktop is clicked. PROPS opens a property sheet:
change it, then Done (or Apply, to keep it open), or Cancel."!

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
	instanceVariableNames: 'contents index order'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

StarFolder subclass: #StarBasket
	instanceVariableNames: 'incoming'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

StarObject subclass: #StarPrinter
	instanceVariableNames: 'printed pace queue tray index busy'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

StarObject subclass: #StarCalculator
	instanceVariableNames: 'entry shown accumulator operator fresh results error'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

View subclass: #StarCalculatorView
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

Controller subclass: #StarCalculatorController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

StarObject subclass: #StarPrintedPage
	instanceVariableNames: 'document page pages form time'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

View subclass: #StarPageView
	instanceVariableNames: 'top'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

Controller subclass: #StarPageController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

Object subclass: #StarTextLooks
	instanceVariableNames: 'editor document'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

Object subclass: #StarFieldLooks
	instanceVariableNames: 'editor document'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

Object subclass: #StarFrameLooks
	instanceVariableNames: 'editor document'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

Object subclass: #StarPropertySheet
	instanceVariableNames: 'object values field'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Objects'!

StandardSystemView subclass: #StarWindow
	instanceVariableNames: 'commands'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

StandardSystemController subclass: #StarWindowController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

ListView subclass: #StarListView
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

ListController subclass: #StarListController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

View subclass: #StarSheetView
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

Controller subclass: #StarSheetController
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Windows'!

Object subclass: #DesktopIcon
	instanceVariableNames: 'object location'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Desktop'!

Object subclass: #StarDesktop
	instanceVariableNames: 'icons selection pending message lastCommand undo posted filesSeen filesLooked'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Star-Desktop'!

ControlManager subclass: #StarManager
	instanceVariableNames: 'desktop tiles starFocus'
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
drawCardStack: pen
	"Cards, one behind another, the front one with a button on it."
	pen defaultNib: 1.
	pen place: 14 @ 4; goto: 42 @ 4; goto: 42 @ 30.
	pen place: 10 @ 8; goto: 38 @ 8; goto: 38 @ 34.
	pen defaultNib: 2.
	pen place: 5 @ 12; goto: 34 @ 12; goto: 34 @ 42; goto: 5 @ 42; goto: 5 @ 12.
	pen defaultNib: 1.
	#(18 23) do: [:y | pen place: 9 @ y; goto: 30 @ y].
	pen place: 11 @ 30; goto: 27 @ 30; goto: 27 @ 37; goto: 11 @ 37; goto: 11 @ 30.
	pen place: 13 @ 38; goto: 28 @ 38; goto: 28 @ 31!
drawPainting: pen
	"A picture on an easel: hills, a sun, and a brush across it."
	pen defaultNib: 2.
	pen place: 6 @ 4; goto: 42 @ 4; goto: 42 @ 32; goto: 6 @ 32; goto: 6 @ 4.
	pen defaultNib: 1.
	pen place: 8 @ 28; goto: 16 @ 20; goto: 24 @ 26; goto: 32 @ 16; goto: 40 @ 26.
	StarPainting oval: (30 @ 7 extent: 8 @ 8) on: pen destForm filled: Form black.
	pen place: 12 @ 32; goto: 8 @ 46.
	pen place: 36 @ 32; goto: 40 @ 46.
	pen place: 24 @ 32; goto: 24 @ 42.
	pen defaultNib: 2.
	pen place: 30 @ 44; goto: 44 @ 36!
drawRecordFile: pen
	"A box of index cards, the front one with lines for its fields."
	pen defaultNib: 1.
	pen place: 10 @ 8; goto: 34 @ 8; goto: 34 @ 12.
	pen place: 7 @ 12; goto: 37 @ 12; goto: 37 @ 16.
	pen defaultNib: 2.
	pen place: 4 @ 16; goto: 40 @ 16; goto: 40 @ 40; goto: 4 @ 40; goto: 4 @ 16.
	pen defaultNib: 1.
	#(22 27 32) do: [:y | pen place: 8 @ y; goto: 18 @ y. pen place: 21 @ y; goto: 36 @ y].
	pen place: 8 @ 44; goto: 36 @ 44!
drawCalculator: pen
	"A calculator: its display, and twelve keys."
	pen defaultNib: 2.
	pen place: 11 @ 3; goto: 37 @ 3; goto: 37 @ 45; goto: 11 @ 45; goto: 11 @ 3.
	pen defaultNib: 1.
	pen place: 15 @ 7; goto: 33 @ 7; goto: 33 @ 15; goto: 15 @ 15; goto: 15 @ 7.
	pen place: 27 @ 11; goto: 31 @ 11.
	#(19 26 33 40) do: [:y |
		#(15 22 29) do: [:x |
			pen place: x @ y; goto: (x + 4) @ y; goto: (x + 4) @ (y + 3); goto: x @ (y + 3); goto: x @ y]]!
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
keepsWhatItReceives
	"Whether a thing moved here stays here: not at the printer, which
	prints it, or a record file, which fills it in."
	^true!
canHold: aStarObject
	"Whether MOVE or COPY can put aStarObject into the receiver."
	^false!
isDeletable
	^true! !

!StarObject methodsFor: 'properties'!
properties
	"The rows of the receiver's property sheet: label, selector, and
	#text (it can be typed), #info (it is shown), or #choice with the
	choices."
	^#(('Name' #name #text) ('Kind' #kindName #info))!
propertyAt: aSymbol
	^self perform: aSymbol!
propertyAt: aSymbol put: aValue
	^self perform: (aSymbol asString , ':') asSymbol with: aValue! !

!StarObject methodsFor: 'property sheets'!
sheetKey
	"What a property sheet is of: one sheet for each."
	^self!
sheetLabel
	^name , ' properties'! !

!StarObject methodsFor: 'windows'!
open
	"Open a window on the receiver, or give the focus to the one open."
	| v |
	v := ScheduledControllers tileWhere: [:m | m == self].
	v == nil ifFalse: [^ScheduledControllers focusTile: v].
	ScheduledControllers openStarWindow: self window!
window
	"A new StarWindow on the receiver."
	^self subclassResponsibility!
windowLabel
	^name!
desktop
	^ScheduledControllers desktop! !

!StarObject methodsFor: 'commands in windows'!
starOpenIn: aController
	self desktop say: name , ' is open.'!
starPropsIn: aController
	StarPropertySheet openOn: self!
starMove: isMove in: aController
	self desktop say: 'MOVE and COPY work on things: select one on the desktop or in a folder.'!
starDeleteIn: aController
	self desktop say: 'Select ' , name , ' on the desktop to DELETE it.'!
starAgainIn: aController
	self desktop say: 'There is nothing to do again here.'!
starUndoIn: aController
	self desktop undo! !

!StarObject methodsFor: 'operations'!
receive: aStarObject on: aDesktop
	"aStarObject has been moved or copied here; answer what to say."
	^nil!
duplicate
	"A copy, for COPY: its own name and its own contents."
	^self copy setName: name! !

!StarObject methodsFor: 'private'!
setName: aString
	name := aString! !

!StarDocument methodsFor: 'accessing'!
richText
	"The text, with its looks: a StarText."
	text == nil ifTrue: [text := StarText fromString: ''].
	^text!
richText: aStarText
	text := aStarText!
text
	"The characters, as a String."
	^self richText string!
acceptText: aString
	text := StarText fromString: aString!
sizeString
	^self text size printString , ' characters'!
iconKind
	^#Document!
kindName
	^'document'! !

!StarDocument methodsFor: 'properties'!
properties
	^#(('Name' #name #text) ('Kind' #kindName #info) ('Size' #sizeString #info))! !

!StarDocument methodsFor: 'windows'!
window
	"The document as pages, edited where it lies; it is kept as it is
	typed: a Star document has no accept. Props gives the looks of the
	text selected."
	| v |
	v := StarWindow on: self commands: #(('Again' #again) ('Undo' #undo) ('Props' #props) ('Close' #close)).
	v addSubView: (StarDocumentView new model: self; yourself).
	^v! !

!StarDocument methodsFor: 'commands in windows'!
starPropsIn: aController
	"PROPS in the document's window: the looks of the text selected.
	The document's own properties are PROPS on its icon."
	aController editor == nil ifTrue: [^super starPropsIn: aController].
	aController editor selectedButton == nil ifFalse: [
		^StarPropertySheet openOn: (StarButtonLooks on: aController editor document: self)].
	aController editor selectedField == nil ifFalse: [
		^StarPropertySheet openOn: (StarFieldLooks on: aController editor document: self)].
	aController editor selectedFrame == nil ifFalse: [
		^StarPropertySheet openOn: (StarFrameLooks on: aController editor document: self)].
	StarPropertySheet openOn: (StarTextLooks on: aController editor document: self)! !

!StarDocument methodsFor: 'testing'!
canHold: aStarObject
	"A painting or a score: copied in, as a frame at the end."
	^aStarObject isPicture!
keepsWhatItReceives
	^false! !

!StarDocument methodsFor: 'operations'!
receive: aPainting on: aDesktop
	"A copy of the painting (or the score), in a frame, in a paragraph of
	its own at the end of the text, centred."
	| t |
	t := self richText.
	t replaceFrom: t size to: t size - 1 with: (StarText fromString: '').
	t replaceFrom: t size to: t size - 1 with: (StarText withFrame: (StarFrame on: aPainting pictureForm)).
	t lookAt: t size put: 16.
	self changed: #text.
	^'A copy of ' , aPainting name , ' is at the end of ' , name , '.'!
duplicate
	^(StarDocument named: name) richText: self richText copy; yourself! !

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
	^'folder'!
order
	"'As filed' or 'By name': the order the folder shows its things in."
	order == nil ifTrue: [^'As filed'].
	^order!
order: aString
	order := aString.
	self changed: #list!
holdsString
	^self contents size printString , (self contents size = 1 ifTrue: [' thing'] ifFalse: [' things'])!
items
	"What the folder holds, in its order."
	| a j x |
	a := self contents asArray.
	self order = 'By name' ifFalse: [^a].
	2 to: a size do: [:i |
		x := a at: i.
		j := i - 1.
		[j >= 1 and: [x name < (a at: j) name]] whileTrue: [
			a at: j + 1 put: (a at: j).
			j := j - 1].
		a at: j + 1 put: x].
	^a! !

!StarFolder methodsFor: 'properties'!
properties
	^#(('Name' #name #text) ('Kind' #kindName #info) ('Order' #order #choice ('As filed' 'By name')) ('Holds' #holdsString #info))! !

!StarFolder methodsFor: 'testing'!
canHold: aStarObject
	^aStarObject ~~ self and: [(aStarObject isKindOf: StarDocument) or: [aStarObject isKindOf: StarFolder]]! !

!StarFolder methodsFor: 'windows'!
window
	"A list of what the folder holds. Choose a line: OPEN opens it,
	PROPS shows its properties, DELETE deletes it, MOVE and COPY take it
	out onto the desktop."
	| v |
	v := StarWindow on: self commands: #(('Open' #open) ('Props' #props) ('Undo' #undo) ('Close' #close)).
	v addSubView: (StarListView on: self list: #list selected: #index changeSelected: #index: menu: #menu).
	^v! !

!StarFolder methodsFor: 'commands in windows'!
starOpenIn: aController
	| o |
	o := self chosen.
	o == nil ifTrue: [^self desktop say: 'Choose a thing in ' , name , ' to OPEN it.'].
	self desktop say: 'Opened ' , o name , '.'.
	o open!
starPropsIn: aController
	| o |
	o := self chosen.
	StarPropertySheet openOn: (o == nil ifTrue: [self] ifFalse: [o])!
starMove: isMove in: aController
	| o |
	o := self chosen.
	o == nil ifTrue: [^self desktop say: 'Choose a thing in ' , name , ' to MOVE or COPY it.'].
	isMove ifTrue: [self remove: o] ifFalse: [o := o duplicate].
	ScheduledControllers starFocus: nil.
	self desktop takeOut: o from: self moving: isMove!
starDeleteIn: aController
	| o d |
	o := self chosen.
	d := self desktop.
	o == nil ifTrue: [^d say: 'Choose a thing in ' , name , ' to DELETE it.'].
	self remove: o.
	d remember: #delete.
	d setUndo: [self add: o].
	d say: 'Deleted ' , o name , ' from ' , name , '. UNDO brings it back.'!
starAgainIn: aController
	(self desktop lastCommandIs: #delete) ifTrue: [^self starDeleteIn: aController].
	self desktop say: 'AGAIN, in a folder, is DELETE again.'! !

!StarFolder methodsFor: 'operations'!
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
	^self items collect: [:o | o name , '   (' , o kindName , ')']!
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
	^self items at: self index!
openChosen
	self starOpenIn: nil!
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
	^'printer'!
pace
	"'A page a second', as the Dover printed at PARC, or 'At once'."
	pace == nil ifTrue: [^'A page a second'].
	^pace!
pace: aString
	pace := aString!
printedString
	printed == nil ifTrue: [^'nothing'].
	^printed printString , (printed = 1 ifTrue: [' document'] ifFalse: [' documents'])!
queue
	"The documents waiting to print: each its name and a copy of its text."
	queue == nil ifTrue: [queue := OrderedCollection new].
	^queue!
tray
	"The pages printed, the last at the end."
	tray == nil ifTrue: [tray := OrderedCollection new].
	^tray!
trayString
	^self tray size printString , (self tray size = 1 ifTrue: [' page'] ifFalse: [' pages'])! !

!StarPrinter methodsFor: 'properties'!
properties
	^#(('Name' #name #text) ('Kind' #kindName #info) ('Pace' #pace #choice ('A page a second' 'At once')) ('Printed' #printedString #info) ('In the tray' #trayString #info))! !

!StarPrinter methodsFor: 'testing'!
canHold: aStarObject
	"A document, a painting or a score, or a folder: its documents."
	^(aStarObject isKindOf: StarDocument) or: [(aStarObject isKindOf: StarFolder) or: [aStarObject isPicture]]!
keepsWhatItReceives
	^false!
isDeletable
	^false! !

!StarPrinter methodsFor: 'operations'!
receive: aStarObject on: aDesktop
	"Printing: a copy of the document as it is now waits its turn, and
	the document goes back where it was, as on the Star. The pages come
	out into the tray, one by one, in a process of their own. A folder:
	each document in it."
	aStarObject isPicture ifTrue: [
		self queue addLast: (Array with: aStarObject name with: aStarObject asText).
		self changed: #list.
		self startPrinting.
		^aStarObject name , ' is sent to ' , name , '.'].
	(aStarObject isKindOf: StarFolder) ifTrue: [
		aStarObject items do: [:d |
			(d isKindOf: StarDocument) ifTrue: [self queue addLast: (Array with: d name with: d richText copy)]].
		self changed: #list.
		self startPrinting.
		^'The documents of ' , aStarObject name , ' are sent to ' , name , '.'].
	self queue addLast: (Array with: aStarObject name with: aStarObject richText copy).
	self changed: #list.
	self startPrinting.
	^aStarObject name , ' is sent to ' , name , (self queue size > 1
		ifTrue: [', after ' , (self queue size - 1) printString , ' waiting.']
		ifFalse: ['.'])! !

!StarPrinter methodsFor: 'printing'!
startPrinting
	"Print what waits, in the background, while the desktop goes on."
	busy == true ifTrue: [^self].
	busy := true.
	[self printWaiting] forkAt: Processor userBackgroundPriority!
printWaiting
	| job |
	[self queue isEmpty] whileFalse: [
		job := self queue first.
		self printJob: job.
		self queue removeFirst.
		self changed: #list].
	busy := false!
printJob: job
	"Each page laid out as on the screen, drawn into a Form as it would
	be on paper, and out into the tray."
	| forms |
	self post: name , ': printing ' , (job at: 1) , '...'.
	self wait: 1000.
	forms := StarDocumentController pagesOf: (job at: 2).
	forms doWithIndex: [:f :i |
		self wait: 1000.
		self tray addLast: ((StarPrintedPage named: (job at: 1) , ', page ' , i printString)
			setDocument: (job at: 1) page: i of: forms size form: f time: Time now).
		self changed: #list.
		self post: name , ': page ' , i printString , ' of ' , forms size printString , ' of ' , (job at: 1) , '.'].
	printed := (printed == nil ifTrue: [0] ifFalse: [printed]) + 1.
	self post: name , ': ' , (job at: 1) , ' is printed, ' , forms size printString ,
		(forms size = 1 ifTrue: [' page'] ifFalse: [' pages']) , ', in the tray. OPEN the printer to see it.'!
wait: ms
	self pace = 'At once' ifFalse: [(Delay forMilliseconds: ms) wait]!
post: aString
	"Say aString on the message line, from the printing process: the
	desktop shows it when the windows next look."
	self desktop post: aString! !

!StarPrinter methodsFor: 'windows'!
window
	"What waits to print, and the pages in the tray: choose a page, then
	Open (or OPEN) to see it, Export to download it as an image, Print to
	print it on the printer of the computer; DELETE takes it out."
	| v |
	v := StarWindow on: self commands: #(('Open' #open) ('Export' #export:) ('Print' #print:) ('Close' #close)).
	v addSubView: (StarListView on: self list: #list selected: #index changeSelected: #index: menu: #menu).
	^v!
list
	^(self queue collect: [:j | 'waiting: ' , (j at: 1)]) asArray ,
		(self tray collect: [:p | p trayLine]) asArray!
index
	(index == nil or: [index > (self queue size + self tray size)]) ifTrue: [^0].
	^index!
index: i
	index := i.
	self changed: #index!
menu
	^#(('open' #openChosen) ('export' #exportChosen) ('print' #printChosen))!
chosen
	"The page chosen in the list, or nil."
	self index <= self queue size ifTrue: [^nil].
	^self tray at: self index - self queue size!
openChosen
	self starOpenIn: nil!
exportChosen
	self export: nil!
printChosen
	self print: nil! !

!StarPrinter methodsFor: 'commands in windows'!
starOpenIn: aController
	| p |
	p := self chosen.
	p == nil ifTrue: [^self desktop say: 'Choose a page in the tray to OPEN it.'].
	self desktop say: 'Opened ' , p name , '.'.
	p open!
export: aController
	| p |
	p := self chosen.
	p == nil ifTrue: [^self desktop say: 'Choose a page in the tray to export it.'].
	p export: aController!
print: aController
	| p |
	p := self chosen.
	p == nil ifTrue: [^self desktop say: 'Choose a page in the tray to print it.'].
	p print: aController!
starDeleteIn: aController
	| p d |
	p := self chosen.
	d := self desktop.
	p == nil ifTrue: [^d say: 'Choose a page in the tray to DELETE it.'].
	tray := (self tray reject: [:each | each == p]) asOrderedCollection.
	self changed: #list.
	d remember: #delete.
	d setUndo: [self tray addLast: p. self changed: #list].
	d say: 'Deleted ' , p name , ' from the tray. UNDO brings it back.'!
starAgainIn: aController
	(self desktop lastCommandIs: #delete) ifTrue: [^self starDeleteIn: aController].
	self desktop say: 'AGAIN, at the printer, is DELETE again.'! !

!StarCalculator methodsFor: 'accessing'!
iconKind
	^#Calculator!
kindName
	^'calculator'!
results
	"'Decimal', or 'Fraction': a result that is not whole, as 1/3."
	results == nil ifTrue: [^'Decimal'].
	^results!
results: aString
	results := aString.
	shown == nil ifFalse: [entry := self show: shown].
	self changed: #display!
displayString
	error == nil ifFalse: [^error].
	(entry == nil or: [entry isEmpty]) ifTrue: [^'0'].
	^entry!
operator
	^operator! !

!StarCalculator methodsFor: 'properties'!
properties
	^#(('Name' #name #text) ('Kind' #kindName #info) ('Results' #results #choice ('Decimal' 'Fraction')))! !

!StarCalculator methodsFor: 'keys'!
keys
	"The keys, four to a row; = is two wide."
	^#('C' '+/-' '<' '/' '7' '8' '9' '*' '4' '5' '6' '-' '1' '2' '3' '+' '0' '.' '=')!
press: aString
	"A key. Numbers are kept exact, as Balloon's are: 1 / 3 * 3 is 1."
	error == nil ifFalse: [self clear].
	(aString size = 1 and: [(aString at: 1) isDigit]) ifTrue: [self digit: aString]
		ifFalse: [
			aString = '.' ifTrue: [self point].
			(#('+' '-' '*' '/') includes: aString) ifTrue: [self operator: aString].
			aString = '=' ifTrue: [self equals].
			aString = 'C' ifTrue: [self clear].
			aString = '<' ifTrue: [self backspace].
			aString = '+/-' ifTrue: [self negate]].
	self changed: #display!
digit: aString
	self startEntry.
	entry = '0' ifTrue: [entry := ''].
	entry size < 16 ifTrue: [entry := entry , aString]!
point
	self startEntry.
	entry isEmpty ifTrue: [entry := '0'].
	(entry includes: $.) ifFalse: [entry := entry , '.']!
startEntry
	(fresh == true or: [entry == nil or: [shown notNil]]) ifTrue: [
		entry := ''.
		shown := nil.
		fresh := false]!
operator: aString
	(fresh == true and: [operator notNil]) ifTrue: [^operator := aString].
	self evaluate.
	operator := aString.
	fresh := true!
equals
	"The result, on the message line too."
	self evaluate.
	operator := nil.
	fresh := true.
	self desktop post: name , ': ' , self displayString!
clear
	entry := ''.
	shown := nil.
	accumulator := nil.
	operator := nil.
	error := nil.
	fresh := false!
backspace
	shown == nil ifFalse: [^self].
	(entry == nil or: [entry isEmpty]) ifTrue: [^self].
	entry := entry copyFrom: 1 to: entry size - 1!
negate
	shown == nil ifFalse: [
		shown := shown negated.
		^entry := self show: shown].
	(entry == nil or: [entry isEmpty]) ifTrue: [^self].
	entry := (entry at: 1) = $-
		ifTrue: [entry copyFrom: 2 to: entry size]
		ifFalse: ['-' , entry]!
evaluate
	| v |
	v := self entryValue.
	accumulator := (operator == nil or: [accumulator == nil])
		ifTrue: [v]
		ifFalse: [self apply: operator to: accumulator and: v].
	error == nil ifFalse: [^self].
	shown := accumulator.
	entry := self show: accumulator!
apply: op to: a and: b
	op = '+' ifTrue: [^a + b].
	op = '-' ifTrue: [^a - b].
	op = '*' ifTrue: [^a * b].
	b = 0 ifTrue: [error := 'Cannot divide by 0'. ^0].
	^a / b!
entryValue
	"What is shown, exactly: a result kept as it was, or the digits typed
	as an Integer over a power of ten."
	| s neg n k v |
	shown == nil ifFalse: [^shown].
	s := (entry == nil or: [entry isEmpty]) ifTrue: ['0'] ifFalse: [entry].
	neg := (s at: 1) = $-.
	neg ifTrue: [s := s copyFrom: 2 to: s size].
	n := 0.
	k := nil.
	s do: [:c |
		c = $.
			ifTrue: [k := 0]
			ifFalse: [
				n := n * 10 + (c value - 48).
				k == nil ifFalse: [k := k + 1]]].
	v := k == nil ifTrue: [n] ifFalse: [n / (10 raisedTo: k)].
	neg ifTrue: [^v negated].
	^v!
show: aNumber
	aNumber isInteger ifTrue: [^aNumber printString].
	(self results = 'Fraction' and: [aNumber isFraction]) ifTrue: [
		^aNumber numerator printString , '/' , aNumber denominator printString].
	^aNumber asFloat printString! !

!StarCalculator methodsFor: 'windows'!
window
	| v |
	v := StarWindow on: self commands: #(('Clear' #clear:) ('Props' #props) ('Close' #close)).
	v addSubView: (StarCalculatorView new model: self; yourself).
	^v!
clear: aController
	self press: 'C'! !

!StarCalculatorView methodsFor: 'accessing'!
defaultControllerClass
	^StarCalculatorController! !

!StarCalculatorView methodsFor: 'layout'!
origin
	^(frame left + ((frame width - 172) // 2 max: 8)) @ (frame top + 8)!
displayBox
	^self origin extent: 170 @ 30!
keyHeight
	"As tall as fits, up to 32 a row, and not under 16: a key's word
	must show."
	^((frame height - 48) // 5 min: 32) max: 16!
keyBox: i
	| row col w |
	row := i - 1 // 4.
	col := i - 1 \\ 4.
	w := i = 19 ifTrue: [82] ifFalse: [38].
	^(self origin + ((col * 44) @ (38 + (row * self keyHeight)))) extent: w @ (self keyHeight - 3)!
keyAt: aPoint
	1 to: model keys size do: [:i | ((self keyBox: i) containsPoint: aPoint) ifTrue: [^i]].
	^0! !

!StarCalculatorView methodsFor: 'displaying'!
displayView
	"The display, its number to the right in large figures, and the keys."
	| box f s label |
	Display fill: self insideFrame mask: Form lightGray.
	box := self displayBox.
	Display fillWhite: box.
	Display border: box width: 2.
	f := StrikeFont emphasis: 4.
	s := model displayString.
	f displayString: s on: Display at: ((box right - 6 - (f widthOf: s)) max: box left + 4) @ (box top + 4)
		clippingBox: (box insetBy: 2) rule: Form paint.
	model operator == nil ifFalse: [
		StrikeFont bold displayString: model operator on: Display at: (box left + 5) @ (box top + 3)
			clippingBox: box rule: Form paint].
	model keys doWithIndex: [:k :i |
		box := (self keyBox: i) intersect: self insideFrame.
		Display fillWhite: box.
		Display border: box width: 1.
		box height > 18 ifTrue: [Display border: (box insetBy: 2) width: 1].
		label := k.
		StrikeFont bold displayString: label on: Display
			at: (box center x - ((StrikeFont bold widthOf: label) // 2)) @ (box center y - 5)
			clippingBox: box rule: Form paint]! !

!StarCalculatorView methodsFor: 'updating'!
update: aParameter
	(aParameter == #display and: [frame notNil]) ifTrue: [self display]! !

!StarCalculatorController methodsFor: 'control'!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor anyButtonPressed ifTrue: [^Sensor waitNoButton].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
redButtonActivity
	"A key is pressed when the button is let go on it."
	| i box |
	i := view keyAt: Sensor mousePoint.
	i = 0 ifTrue: [^Sensor waitNoButton].
	box := view keyBox: i.
	Display reverse: (box insetBy: 3).
	Sensor waitNoButton.
	Display reverse: (box insetBy: 3).
	(box containsPoint: Sensor mousePoint) ifTrue: [model press: (model keys at: i)]!
typed: aCharacter
	"From the keyboard: the digits and . + - * / =; Return is =,
	Backspace takes back a digit, Escape or c clears."
	| c code |
	c := aCharacter.
	code := c value.
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code].
	view topView controller takeFocus.
	(c isDigit or: ['.+-*/=' includes: c]) ifTrue: [^model press: (String with: c)].
	code = 13 ifTrue: [^model press: '='].
	(code = 8 or: [code = 127]) ifTrue: [^model press: '<'].
	(code = 27 or: [c = $c or: [c = $C]]) ifTrue: [^model press: 'C']! !

!StarPrintedPage methodsFor: 'accessing'!
form
	^form!
iconKind
	^#Document!
kindName
	^'printed page'!
trayLine
	^document , ', page ' , page printString , ' of ' , pages printString , '   ' , time printString!
pageString
	^page printString , ' of ' , pages printString!
timeString
	^time printString!
fileName
	"The page's file: the document's name and the page's number, with
	what is not a letter or a digit as a dash."
	^(document collect: [:c | (c isLetter or: [c isDigit]) ifTrue: [c] ifFalse: [$-]]) , '-' , page printString , '.pbm'! !

!StarPrintedPage methodsFor: 'properties'!
properties
	^#(('Name' #name #text) ('Document' #documentName #info) ('Page' #pageString #info) ('Printed' #timeString #info))!
documentName
	^document! !

!StarPrintedPage methodsFor: 'windows'!
window
	| v |
	v := StarWindow on: self commands: #(('Export' #export:) ('Print' #print:) ('Close' #close)).
	v addSubView: (StarPageView new model: self; yourself).
	^v! !

!StarPrintedPage methodsFor: 'commands in windows'!
export: aController
	"The page as an image among the files, and to the person at the
	computer: in the browser, a .png to download."
	Disk at: self fileName put: form asPBM.
	Disk export: self fileName.
	self desktop say: 'Exported ' , name , ' as ' , self fileName , '.'!
print: aController
	"The page on paper: the printer of the computer, by the browser's
	print dialog."
	Disk at: self fileName put: form asPBM.
	Disk print: self fileName.
	self desktop say: 'Sent ' , name , ' to the printer of this computer.'!
starOpenIn: aController
	self desktop say: name , ' is open.'! !

!StarPrintedPage methodsFor: 'private'!
setDocument: aString page: n of: count form: aForm time: aTime
	document := aString.
	page := n.
	pages := count.
	form := aForm.
	time := aTime! !

!StarPageView methodsFor: 'accessing'!
defaultControllerClass
	^StarPageController!
scroll: pixels
	top := ((self top + pixels) min: model form height + 12 - (frame height - 2)) max: 0.
	self display!
top
	top == nil ifTrue: [top := 0].
	^top! !

!StarPageView methodsFor: 'displaying'!
displayView
	"The page as it was printed, on a gray ground."
	| box p r |
	box := self insideFrame.
	Display fill: box mask: Form lightGray.
	p := (frame left + ((frame width - model form width) // 2 max: 6)) @ (frame top + 6 - self top).
	r := p extent: model form extent.
	(r intersects: box) ifFalse: [^self].
	Display copy: (r intersect: box) from: (r intersect: box) origin - p in: model form rule: Form store.
	(((r left + 3) @ r bottom extent: r width @ 2) intersects: box) ifTrue: [
		Display fillBlack: (((r left + 3) @ r bottom extent: r width @ 2) intersect: box)].
	((r right @ (r top + 3) extent: 2 @ r height) intersects: box) ifTrue: [
		Display fillBlack: ((r right @ (r top + 3) extent: 2 @ r height) intersect: box)]! !

!StarPageController methodsFor: 'control'!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	Sensor anyButtonPressed ifTrue: [^Sensor waitNoButton].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
typed: aCharacter
	| code |
	code := aCharacter value.
	code = 17 ifTrue: [^view scroll: -33].
	code = 18 ifTrue: [^view scroll: 33].
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code]! !

!StarFieldLooks class methodsFor: 'instance creation'!
on: aController document: aStarDocument
	^self new setEditor: aController document: aStarDocument! !

!StarFieldLooks methodsFor: 'property sheets'!
field
	^editor selectedField!
name
	self field == nil ifTrue: [^'a field'].
	^'the field ' , self field name!
sheetKey
	"One sheet for the fields of each window."
	^self!
sheetLabel
	^'Field in ' , document name!
properties
	^#(('Name' #name #text) ('Formula' #formula #text) ('Format' #format #text) ('Value' #valueDescription #info))!
propertyAt: aSymbol
	self field == nil ifTrue: [^''].
	^self field perform: aSymbol!
changeAll: pairs
	editor changeField: pairs!
afterSheet
	(ScheduledControllers controllers includes: editor view topView controller) ifTrue: [
		ScheduledControllers starFocus: editor view topView controller]! !

!StarFieldLooks methodsFor: 'private'!
setEditor: aController document: aStarDocument
	editor := aController.
	document := aStarDocument! !

!StarFrameLooks class methodsFor: 'instance creation'!
on: aController document: aStarDocument
	^self new setEditor: aController document: aStarDocument! !

!StarFrameLooks methodsFor: 'property sheets'!
name
	^'the frame in ' , document name!
sheetKey
	"One sheet for the frames of each window."
	^self!
sheetLabel
	^'Frame in ' , document name!
properties
	^#(('Tool' #tool #choice ('Pen' 'Line' 'Box' 'Eraser')) ('Size' #size #choice ('Small' 'Medium' 'Large')) ('Border' #border #choice ('On' 'Off')))!
propertyAt: aSymbol
	| f |
	f := editor selectedFrame.
	f == nil ifTrue: [^''].
	^f perform: aSymbol!
changeAll: pairs
	editor changeFrame: pairs!
afterSheet
	(ScheduledControllers controllers includes: editor view topView controller) ifTrue: [
		ScheduledControllers starFocus: editor view topView controller]! !

!StarFrameLooks methodsFor: 'private'!
setEditor: aController document: aStarDocument
	editor := aController.
	document := aStarDocument! !

!StarTextLooks class methodsFor: 'instance creation'!
on: aController document: aStarDocument
	^self new setEditor: aController document: aStarDocument! !

!StarTextLooks methodsFor: 'property sheets'!
name
	^'the text of ' , document name!
sheetKey
	"One sheet for the text of each window."
	^editor!
sheetLabel
	^'Text of ' , document name!
properties
	^#(('Bold' #bold #choice ('Off' 'On')) ('Italic' #italic #choice ('Off' 'On')) ('Underline' #underline #choice ('Off' 'On')) ('Size' #size #choice ('Regular' 'Large')) ('Paragraph' #align #choice ('Left' 'Center' 'Right' 'Justify')))!
propertyAt: aSymbol
	^editor lookValue: aSymbol!
changeAll: pairs
	"The changes from the sheet, made at once to the text selected: UNDO
	in the document takes them back, and AGAIN makes them again."
	editor changeLooks: pairs!
afterSheet
	"Done or Cancel: the document's window has the focus again."
	(ScheduledControllers controllers includes: editor view topView controller) ifTrue: [
		ScheduledControllers starFocus: editor view topView controller]! !

!StarTextLooks methodsFor: 'private'!
setEditor: aController document: aStarDocument
	editor := aController.
	document := aStarDocument! !

!StarPropertySheet class methodsFor: 'instance creation'!
openOn: aStarObject
	"The property sheet of aStarObject, in a window; or the one open."
	| v |
	v := ScheduledControllers tileWhere: [:m | (m isKindOf: StarPropertySheet) and: [m object sheetKey == aStarObject sheetKey]].
	v == nil ifFalse: [^ScheduledControllers focusTile: v].
	^self new setObject: aStarObject; open! !

!StarPropertySheet methodsFor: 'accessing'!
object
	^object!
rows
	^object properties!
valueAt: aSymbol
	^values at: aSymbol!
valueAt: aSymbol put: aValue
	values at: aSymbol put: aValue!
field
	"The selector of the text being typed into."
	^field!
field: aSymbol
	field := aSymbol!
windowLabel
	^object sheetLabel!
desktop
	^ScheduledControllers desktop! !

!StarPropertySheet methodsFor: 'commands'!
apply
	"Give the thing the values on the sheet; UNDO puts the old ones back.
	A thing that takes its changes all at once (the looks of text) undoes
	them itself. Answer whether it could."
	| old new |
	((values includesKey: #name) and: [(values at: #name) isEmpty]) ifTrue: [
		self desktop say: 'A name cannot be empty.'.
		^false].
	old := OrderedCollection new.
	new := OrderedCollection new.
	self rows do: [:r |
		((r at: 3) ~~ #info and: [(object propertyAt: (r at: 2)) ~= (values at: (r at: 2))]) ifTrue: [
			old add: (Array with: (r at: 2) with: (object propertyAt: (r at: 2))).
			new add: (Array with: (r at: 2) with: (values at: (r at: 2)))]].
	new isEmpty ifTrue: [self desktop say: 'Nothing was changed.'. ^true].
	(object respondsTo: #changeAll:)
		ifTrue: [object changeAll: new asArray]
		ifFalse: [
			new do: [:p | object propertyAt: (p at: 1) put: (p at: 2)].
			self desktop setUndo: [
				old do: [:p | object propertyAt: (p at: 1) put: (p at: 2)].
				self reload]].
	self reload.
	self desktop say: 'Changed the properties of ' , object name , '.'.
	^true!
apply: aController
	self apply!
done: aController
	self apply ifFalse: [^self].
	aController close.
	self afterClose!
cancel: aController
	aController close.
	self afterClose.
	self desktop say: 'Cancelled: ' , object name , ' is as it was.'!
afterClose
	(object respondsTo: #afterSheet) ifTrue: [object afterSheet]! !

!StarPropertySheet methodsFor: 'commands in windows'!
starOpenIn: aController
	self desktop say: 'A property sheet: Done keeps the changes, Cancel forgets them.'!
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

!StarPropertySheet methodsFor: 'private'!
setObject: aStarObject
	object := aStarObject.
	self reload!
reload
	values := Dictionary new.
	self rows do: [:r | values at: (r at: 2) put: (object propertyAt: (r at: 2))].
	field := nil.
	self rows do: [:r | (field == nil and: [(r at: 3) == #text]) ifTrue: [field := r at: 2]]!
open
	| v |
	v := StarWindow on: self commands: #(('Done' #done:) ('Apply' #apply:) ('Cancel' #cancel:)).
	v addSubView: (StarSheetView new model: self; yourself).
	ScheduledControllers openStarWindow: v.
	self desktop say: 'The properties of ' , object name , ': change them, then Done (or Return), or Cancel.'! !

!StarWindow class methodsFor: 'instance creation'!
on: aModel commands: anArray
	"A window on aModel with anArray of commands in its header: label and
	selector pairs. #open, #props, #again, #undo and #close are the
	Star's own; any other is sent to the model with the window's
	controller."
	| v |
	v := self label: '' frame: (0 @ 0 extent: 200 @ 100).
	v model: aModel.
	v setCommands: anArray.
	^v! !

!StarWindow methodsFor: 'accessing'!
label
	^model windowLabel!
commands
	^commands!
defaultControllerClass
	^StarWindowController!
labelHeight
	^StrikeFont default height + 9!
labelFrame
	"The header: the width of the window."
	^frame origin extent: frame width @ self labelHeight!
commandBoxes
	"The boxes of the commands, at the header's right."
	| boxes x w |
	boxes := OrderedCollection new.
	x := frame right - 4.
	commands reverseDo: [:c |
		w := (StrikeFont default widthOf: (c at: 1)) + 10.
		boxes addFirst: (((x - w) @ (frame top + 3)) extent: w @ (self labelHeight - 6)).
		x := x - w - 4].
	^boxes! !

!StarWindow methodsFor: 'testing'!
isFocus
	controller == nil ifTrue: [^false].
	(ScheduledControllers respondsTo: #starFocus) ifFalse: [^false].
	^ScheduledControllers starFocus == controller! !

!StarWindow methodsFor: 'displaying'!
displayLabel
	"The header: the name, and the commands in boxes; reversed for the
	window with the focus."
	| tab boxes clip |
	tab := self labelFrame.
	boxes := self commandBoxes.
	Display fillWhite: tab.
	clip := tab origin corner: (boxes isEmpty ifTrue: [tab right] ifFalse: [boxes first left - 4]) @ tab bottom.
	StrikeFont bold displayString: self label on: Display at: tab origin + (8 @ 4)
		clippingBox: (clip insetBy: 2) rule: Form store.
	boxes doWithIndex: [:b :i |
		Display border: b width: 1.
		StrikeFont default displayString: ((commands at: i) at: 1) on: Display at: b origin + (5 @ 2)
			clippingBox: b rule: Form store].
	Display border: tab width: 2.
	self isFocus ifTrue: [Display reverse: (tab insetBy: 2)]! !

!StarWindow methodsFor: 'subviews'!
reframe: aRectangle
	| w |
	w := frame width.
	super reframe: aRectangle.
	w = frame width ifFalse: [
		self subViews do: [:v | (v controller respondsTo: #relayOut) ifTrue: [v controller relayOut]]]! !

!StarWindow methodsFor: 'private'!
setCommands: anArray
	commands := anArray! !

!StarWindowController methodsFor: 'control'!
controlActivity
	| sub key |
	(Sensor anyButtonPressed and: [self starButton]) ifTrue: [^self].
	Sensor blueButtonPressed ifTrue: [^self blueButtonActivity].
	(Sensor redButtonPressed and: [view labelFrame containsPoint: Sensor mousePoint]) ifTrue: [
		^self headerActivity].
	sub := view subViewAt: Sensor mousePoint.
	sub == nil ifFalse: [^sub controller startUp].
	key := Sensor keyboard.
	key == nil ifFalse: [self keyTyped: key]!
starButton
	"A button pressed in the window: with a MOVE or COPY waiting, the
	red button puts the thing here (into a folder, say), and the press is
	used; else the window has the focus now."
	| d |
	d := ScheduledControllers desktop.
	(d isPending and: [Sensor redButtonPressed]) ifTrue: [
		Sensor waitNoButton.
		d finishInto: model.
		^true].
	self takeFocus.
	^false!
takeFocus
	ScheduledControllers starFocus: self!
headerActivity
	"A command in the header: done when the button is let go on it."
	| boxes i |
	boxes := view commandBoxes.
	i := 0.
	boxes doWithIndex: [:b :k | (b containsPoint: Sensor mousePoint) ifTrue: [i := k]].
	i = 0 ifTrue: [^Sensor waitNoButton].
	Display reverse: ((boxes at: i) insetBy: 1).
	Sensor waitNoButton.
	Display reverse: ((boxes at: i) insetBy: 1).
	((boxes at: i) containsPoint: Sensor mousePoint) ifTrue: [self command: ((view commands at: i) at: 2)]!
blueButtonActivity
	"The blue button gives the header's commands; a Star window does not
	move or change its size."
	| choice |
	choice := (PopUpMenu labels: (view commands collect: [:c | c at: 1])) startUp.
	choice = 0 ifFalse: [self command: ((view commands at: choice) at: 2)]! !

!StarWindowController methodsFor: 'commands'!
command: aSymbol
	aSymbol == #close ifTrue: [^self close].
	aSymbol == #open ifTrue: [^self starKey: 128].
	aSymbol == #props ifTrue: [^self starKey: 129].
	aSymbol == #again ifTrue: [^self starKey: 133].
	aSymbol == #undo ifTrue: [^self starKey: 134].
	model perform: aSymbol with: self!
keyTyped: aCharacter
	"A key, while the window has the focus: the Star's keys are commands,
	the others go to what the window shows."
	| c |
	(aCharacter value between: 128 and: 135) ifTrue: [^self starKey: aCharacter value].
	view subViews isEmpty ifTrue: [^self].
	c := view subViews first controller.
	(c respondsTo: #typed:) ifTrue: [c typed: aCharacter]!
starKey: code
	"One of the Star's keys, F1 to F8, or from the left of the screen: in
	a document, AGAIN, UNDO and DELETE work on its text; else the model
	says what the key does."
	| t d |
	self takeFocus.
	d := ScheduledControllers desktop.
	t := self editor.
	code = 128 ifTrue: [^model starOpenIn: self].
	code = 129 ifTrue: [^model starPropsIn: self].
	code = 130 ifTrue: [^model starMove: true in: self].
	code = 131 ifTrue: [^model starMove: false in: self].
	code = 132 ifTrue: [
		t == nil ifTrue: [^model starDeleteIn: self].
		t deleteSelection ifFalse: [^d say: 'Select some text to DELETE.'].
		^d say: 'Deleted the selection in ' , view label , '. UNDO brings it back.'].
	code = 133 ifTrue: [
		t == nil ifTrue: [^model starAgainIn: self].
		t canAgain ifFalse: [^d say: 'There is no change to the text to do again.'].
		t again.
		^d say: 'Made the last change to the text again, in ' , view label , '.'].
	code = 134 ifTrue: [
		t == nil ifTrue: [^model starUndoIn: self].
		t canUndo ifFalse: [^d say: 'There is no change to the text to undo.'].
		t undo.
		^d say: 'Took back the last change to the text of ' , view label , '.'].
	code = 135 ifTrue: [^d stop]!
editor
	"The controller of the document the window shows, if it does."
	view subViews do: [:v | (v controller isKindOf: StarDocumentController) ifTrue: [^v controller]].
	^nil! !

!StarListView methodsFor: 'accessing'!
defaultControllerClass
	^StarListController! !

!StarListController methodsFor: 'control'!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	(self scrollBarHasCursor and: [Sensor redButtonPressed]) ifTrue: [^self scrollActivity].
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor yellowButtonPressed ifTrue: [^self yellowButtonActivity].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
typed: aCharacter
	"Return opens the line chosen, Backspace deletes it; the Star's keys
	are commands."
	| code |
	code := aCharacter value.
	code = 17 ifTrue: [^view scroll: -3].
	code = 18 ifTrue: [^view scroll: 3].
	code = 13 ifTrue: [^view topView controller starKey: 128].
	(code = 8 or: [code = 127]) ifTrue: [^view topView controller starKey: 132].
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code]! !

!StarSheetView methodsFor: 'accessing'!
defaultControllerClass
	^StarSheetController! !

!StarSheetView methodsFor: 'layout'!
rowTop: i
	^frame top + 10 + (i - 1 * 24)!
rowAt: aPoint
	1 to: model rows size do: [:i |
		(aPoint y between: (self rowTop: i) - 5 and: (self rowTop: i) + 18) ifTrue: [^i]].
	^0!
valueLeft
	^frame left + 72!
fieldBox: i
	^(self valueLeft @ ((self rowTop: i) - 3)) corner: ((frame right - 12) max: self valueLeft + 40) @ ((self rowTop: i) + 14)!
choiceBoxes: i
	| x w boxes |
	boxes := OrderedCollection new.
	x := self valueLeft.
	(((model rows at: i) at: 4)) do: [:c |
		w := (StrikeFont default widthOf: c) + 14.
		boxes add: ((x @ ((self rowTop: i) - 3)) extent: w @ 17).
		x := x + w + 6].
	^boxes! !

!StarSheetView methodsFor: 'displaying'!
displayView
	"A row for each property: its name, and its value: a box to type in,
	boxes to choose from (the one chosen reversed), or what it is."
	| y |
	model rows doWithIndex: [:r :i |
		y := self rowTop: i.
		StrikeFont bold displayString: (r at: 1) on: Display at: (frame left + 10) @ y
			clippingBox: self insideFrame rule: Form store.
		(r at: 3) == #text ifTrue: [self displayField: i].
		(r at: 3) == #choice ifTrue: [self displayChoices: i].
		(r at: 3) == #info ifTrue: [
			StrikeFont default displayString: (model valueAt: (r at: 2)) on: Display at: self valueLeft @ y
				clippingBox: self insideFrame rule: Form store]]!
displayField: i
	| r box v |
	r := model rows at: i.
	box := (self fieldBox: i) intersect: self insideFrame.
	v := model valueAt: (r at: 2).
	Display fillWhite: box.
	Display border: box width: 1.
	StrikeFont default displayString: v on: Display at: box origin + (4 @ 3)
		clippingBox: (box insetBy: 1) rule: Form store.
	model field == (r at: 2) ifTrue: [
		Display reverse: ((box left + 5 + (StrikeFont default widthOf: v)) @ (box top + 3) extent: 1 @ 11)]!
displayChoices: i
	| r v c |
	r := model rows at: i.
	v := model valueAt: (r at: 2).
	(self choiceBoxes: i) doWithIndex: [:box :k |
		c := (r at: 4) at: k.
		Display fillWhite: box.
		Display border: box width: 1.
		StrikeFont default displayString: c on: Display at: box origin + (7 @ 3)
			clippingBox: (box insetBy: 1) rule: Form store.
		c = v ifTrue: [Display reverse: (box insetBy: 2)]]! !

!StarSheetController methodsFor: 'control'!
controlActivity
	| key |
	(Sensor anyButtonPressed and: [view topView controller starButton]) ifTrue: [^self].
	Sensor blueButtonPressed ifTrue: [^view topView controller blueButtonActivity].
	Sensor redButtonPressed ifTrue: [^self redButtonActivity].
	Sensor yellowButtonPressed ifTrue: [^Sensor waitNoButton].
	key := Sensor keyboard.
	key == nil ifFalse: [self typed: key]!
redButtonActivity
	"A click in a box to type in puts the typing there; in a choice,
	chooses it."
	| p i r |
	p := Sensor mousePoint.
	Sensor waitNoButton.
	i := view rowAt: p.
	i = 0 ifTrue: [^self].
	r := model rows at: i.
	(r at: 3) == #text ifTrue: [model field: (r at: 2)].
	(r at: 3) == #choice ifTrue: [
		(view choiceBoxes: i) doWithIndex: [:b :k |
			(b containsPoint: p) ifTrue: [model valueAt: (r at: 2) put: ((r at: 4) at: k)]]].
	view display!
typed: aCharacter
	"Typing goes into the box chosen; Return is Done, Escape Cancel."
	| code f v |
	code := aCharacter value.
	(code between: 128 and: 135) ifTrue: [^view topView controller starKey: code].
	code = 13 ifTrue: [^model done: view topView controller].
	code = 27 ifTrue: [^model cancel: view topView controller].
	f := model field.
	f == nil ifTrue: [^self].
	v := model valueAt: f.
	(code = 8 or: [code = 127])
		ifTrue: [v isEmpty ifFalse: [model valueAt: f put: (v copyFrom: 1 to: v size - 1)]]
		ifFalse: [(code between: 32 and: 126) ifTrue: [model valueAt: f put: v , (String with: aCharacter)]].
	view display! !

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
	"a thing with a window open is shown ghosted, as the Star showed it"
	((ScheduledControllers respondsTo: #isOpen:) and: [ScheduledControllers isOpen: object]) ifTrue: [
		Display fill: (self pictureOrigin extent: 48 @ 48) rule: Form and mask: Form gray].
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
	d add: self welcome column: 1 row: 1.
	d add: ((StarDocument named: 'Notes') acceptText: ''; yourself) column: 1 row: 2.
	d add: reports column: 1 row: 3.
	d add: ((StarBasket named: 'In') setIncoming: true; yourself) column: 2 row: 1.
	d add: ((StarBasket named: 'Out') setIncoming: false; yourself) column: 2 row: 2.
	d add: (StarPrinter named: 'Printer') column: 2 row: 3.
	d add: (StarCalculator named: 'Calculator') column: 1 row: 4.
	d add: self quote column: 2 row: 4.
	d add: self customers column: 1 row: 5.
	d add: self sketch column: 2 row: 5.
	d add: self history column: 1 row: 6.
	d add: self odeToJoy column: 2 row: 6.
	^d!
welcomeText
	"The Welcome document's text, with @ where its frame goes."
	^(StarDocument named: 'Welcome') richText: (StarText fromParagraphs: #(
		('Welcome' 5 1)
		('to the Star desktop, in Balloon' 2 1)
		('' 0 0)
		('Each picture is a thing in the office: a document, a folder, the baskets for mail in and out, a printer. Click one to select it, then press a key on the left of the screen (or F1 to F8) to say what to do with it.' 0 3)
		('' 0 0)
		('The keys' 5 0)
		('*OPEN* (F1, or Return): a window on it, as this one.' 0 0)
		('*PROPS* (F2): its property sheet. Change it, then Done (or Return), Apply, or Cancel.' 0 0)
		('*MOVE* (F3): then click where it is to go: a folder, the printer (to print it), a basket, or a place on the desktop.' 0 0)
		('*COPY* (F4): the same, keeping the first.' 0 0)
		('*DELETE* (F5, or Backspace): it is gone; UNDO brings it back.' 0 0)
		('*AGAIN* (F6): the last command again, on what is selected now.' 0 0)
		('*UNDO* (F7): take back the last command.' 0 0)
		('*STOP* (F8, or Escape): forget a MOVE or COPY not yet done.' 0 0)
		('' 0 0)
		('*The calculator* counts exactly, as Balloon does: 1 / 3 * 3 is 1. Click its keys, or type.' 0 0)
		('' 0 0)
		('Windows' 5 0)
		('Windows open on the right, one above another, as the Star''s did: they do not overlap. Their commands are in the header. The window you last used has its header black: the keys on the left, and what you type, go to it, until you click the desktop. A thing whose window is open is shown gray.' 0 3)
		('In a folder, choose a line, then OPEN, PROPS, DELETE, or MOVE or COPY it out onto the desktop. With a MOVE or COPY waiting, a click in a folder''s window puts the thing in it.' 0 3)
		('' 0 0)
		('Card stacks' 5 0)
		('History is a stack of cards, linked by buttons: open it, and press them. Map shows the cards and their links; Edit lets you change the buttons.' 0 3)
		('' 0 0)
		('Paintings' 5 0)
		('The Sketch is a painting: open it, choose a tool and a pattern at the left, and paint. COPY it to a document, and it is in the text; to the printer, and it prints.' 0 3)
		('' 0 0)
		('Record files' 5 0)
		('Customers is a record file: open it for its table; choose a record, and again for its sheet. Its sheet sorts it, and selects records by a condition in Smalltalk (lamps > 10). COPY the Quote to it, and there is a quote for each customer, in a folder; the folder goes to the printer.' 0 3)
		('' 0 0)
		('Fields' 5 0)
		('A field in the text shows the value of its formula, a Smalltalk expression in which the names of the other fields are their values, as in VERK on the ABC 802: open the Quote, and change its price.' 0 3)
		('' 0 0)
		('Frames' 5 0)
		('A picture in the text is a frame: it moves with the text, and prints with it. Click it to select it, click again to draw in it (PROPS: pen, line, box or eraser, its size, its border). A new one is on the yellow menu of a document.' 0 3)
		('@' 0 1)
		('' 0 0)
		('Documents' 5 0)
		('A document is shown as its pages, as it would print, and edited where it lies. Select some text and press PROPS for its looks: *bold*, italic, underlined, large, and how its paragraphs are aligned. AGAIN gives the next selection the same looks, or the same typing; UNDO takes back the last change.' 0 3)
		('This paragraph is centred,' 0 1)
		('this one is to the right,' 2 2)
		('and this one is underlined.' 8 0)
		('' 0 0)
		('Scores' 5 0)
		('Ode to Joy is a score, after Mockingbird, the music editor of PARC: open it, and Play. Choose a value on the left, and click on the staff for a note; drag a note up or down, or use the arrows, # and -. PROPS gives its clef, key, meter and tempo; STOP stops it playing. Click in the column of the note selected for a chord; the last box on the left, or v, is the second voice, and Piano on the sheet gives two staves. Roll shows its notes as played, a piano roll; a MIDI file dropped on the page becomes a score of its own, Notate writes its playing out as notes, and Export writes a MIDI file.' 0 3)
		('' 0 0)
		('Underneath' 5 0)
		('The line at the top says what is going on. The yellow or blue button on the desktop (the right or middle button, or Ctrl- or Option-click) gives the Smalltalk-80 menu: a browser, a workspace, the files, the clock. The desktop is made of Smalltalk objects: StarDesktop, StarDocument, StarText, in the categories Star.' 0 3)));
		yourself!
welcome
	"The Welcome document: what the desktop is, and how to use it, with a
	frame of a drawing in it."
	| d t i |
	d := self welcomeText.
	t := d richText.
	i := t string indexOf: $@.
	t replaceFrom: i to: i with: (StarText withFrame: self welcomeFrame).
	^d!
history
	"A stack of cards, linked by buttons: where Balloon comes from."
	^StarCardStack named: 'History' cards: #(
		('Index' (('Where Balloon comes from' 5 0) ('' 0 0) ('Each button goes to a card; < and > in the header go through them in order, and Map shows them all, with their links.' 0 3) ('' 0 0) ('@  @' 0 1) ('@  @' 0 1)) (('The Alto' 'The Alto') ('Smalltalk-80' 'Smalltalk-80') ('The Star' 'The Star') ('Balloon' 'Balloon')))
		('The Alto' (('The Alto' 5 0) ('' 0 0) ('Xerox PARC, 1973: a personal computer with a screen of pixels, a mouse with three buttons, and the Ethernet. Smalltalk was first written for it.' 0 3) ('' 0 0) ('@  @' 0 1)) (('Index' 'Index') ('Smalltalk-80' 'Smalltalk-80')))
		('Smalltalk-80' (('Smalltalk-80' 5 0) ('' 0 0) ('The Smalltalk of the Learning Research Group, made public in 1980 to 1983. The Blue Book, by Adele Goldberg and David Robson, describes the language and its virtual machine, which Balloon follows.' 0 3) ('' 0 0) ('@  @' 0 1)) (('Index' 'Index') ('The Star' 'The Star')))
		('The Star' (('The Star' 5 0) ('' 0 0) ('The Xerox 8010, 1981: an office on the screen, documents and folders as icons, property sheets, and a few keys that mean the same everywhere. It was written in Mesa, not Smalltalk.' 0 3) ('' 0 0) ('@  @' 0 1)) (('Index' 'Index') ('Balloon' 'Balloon')))
		('Balloon' (('Balloon' 5 0) ('' 0 0) ('The Blue Book''s machine, in C and WebAssembly, with the Star as a layer of Smalltalk: a what-if. This stack is made of its objects; Edit, in the header, lets you change it, and new button is on the yellow menu.' 0 3) ('' 0 0) ('@' 0 1)) (('Index' 'Index'))))!
sketch
	"A painting to begin with: a few shapes, in patterns."
	| p |
	p := StarPainting named: 'Sketch'.
	p pattern: 'Light gray'; shape: 'Filled box' from: 20 @ 40 to: 120 @ 150.
	p pattern: 'Slant'; shape: 'Filled oval' from: 90 @ 20 to: 230 @ 110.
	p pattern: 'Gray'; shape: 'Filled oval' from: 150 @ 100 to: 270 @ 185.
	p shape: 'Line' from: 10 @ 190 to: 278 @ 160.
	p tool: 'Pencil'; pattern: 'Black'.
	^p!
customers
	"A record file of customers, to fill the Quote in from: COPY the Quote
	to it."
	| f |
	f := StarRecordFile named: 'Customers' fields: #('customer' 'city' 'lamps' 'price').
	#(('Lindqvist' 'Lund' '12' '1250') ('Berg' 'Uppsala' '4' '980') ('Holm' 'Kiruna' '30' '1100') ('Ek' 'Lund' '8' '1250'))
		do: [:r | f add: r copy].
	^f!
quote
	"A quote that works itself out, as VERK's OFFERT.VRK on the ABC 802:
	change the price, the number or the discount, and the rest follows."
	| d t fields i |
	d := (StarDocument named: 'Quote') richText: (StarText fromParagraphs: #(
		('Quote' 5 0)
		('To @ in @.' 0 0)
		('' 0 0)
		('For @ desk lamps at @ each, with a discount of @ per cent, the net is @, the VAT at 25 per cent @, and the total @.' 0 3)
		('' 0 0)
		('Each number is a field: click it twice for its sheet, where its formula is, in Smalltalk. The net multiplies lamps, price and (100 - discount) / 100; the VAT is net / 4, the total net + vat; and the numbers are exact. Change the price, and the rest follows. A new field is on the yellow menu of a document.' 2 3)));
		yourself.
	fields := #(('customer' '''a customer''' '') ('city' '''a city''' '') ('lamps' '12' '###') ('price' '1250' '#####.##') ('discount' '5' '##')
		('net' 'lamps * price * (100 - discount) / 100' '######.##') ('vat' 'net / 4' '######.##')
		('total' 'net + vat' '######.##'))
			collect: [:f | StarField named: (f at: 1) formula: (f at: 2) format: (f at: 3)].
	t := d richText.
	fields do: [:f |
		i := t string indexOf: $@.
		t replaceFrom: i to: i with: (StarText withFrame: f)].
	^d!
welcomeFrame
	"A drawing of a workstation: a screen with a window and icons, a
	keyboard and a mouse."
	| f pen |
	f := StarFrame new.
	pen := f pen.
	pen place: 60 @ 10; goto: 140 @ 10; goto: 140 @ 72; goto: 60 @ 72; goto: 60 @ 10.
	pen place: 64 @ 14; goto: 136 @ 14; goto: 136 @ 68; goto: 64 @ 68; goto: 64 @ 14.
	pen place: 90 @ 20; goto: 132 @ 20; goto: 132 @ 60; goto: 90 @ 60; goto: 90 @ 20.
	pen place: 90 @ 25; goto: 132 @ 25.
	#(30 36 42 48 54) do: [:y | pen place: 94 @ y; goto: 126 @ y].
	#(20 34 48) do: [:y | pen place: 70 @ y; goto: 80 @ y; goto: 80 @ (y + 9); goto: 70 @ (y + 9); goto: 70 @ y].
	pen place: 92 @ 72; goto: 92 @ 80; goto: 108 @ 80; goto: 108 @ 72.
	pen place: 50 @ 86; goto: 150 @ 86; goto: 156 @ 104; goto: 44 @ 104; goto: 50 @ 86.
	#(92 98) do: [:y | pen place: 52 @ y; goto: 148 @ y].
	pen place: 166 @ 90; goto: 178 @ 90; goto: 178 @ 106; goto: 166 @ 106; goto: 166 @ 90.
	pen place: 172 @ 90; goto: 172 @ 84; goto: 158 @ 80.
	^f! !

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
	self add: aStarObject at: (self placeNear: aFolder).
	self say: aStarObject name , ' is on the desktop'!
placeNear: aFolder
	| by |
	by := self icons detect: [:i | i object == aFolder] ifNone: [nil].
	by == nil ifTrue: [^self gridOrigin].
	^self keepInArea: by location + (24 @ 24)!
takeOut: aStarObject from: aFolder moving: isMove
	"MOVE or COPY of a thing in a folder's window: it comes onto the
	desktop, selected; a MOVE then asks where to, as on the desktop."
	| icon |
	icon := self add: aStarObject at: (self placeNear: aFolder).
	selection := icon.
	isMove ifFalse: [
		undo := [self removeIcon: icon].
		^self say: 'Copied ' , aStarObject name , ' out of ' , aFolder name , ' onto the desktop.'].
	undo := [self removeIcon: icon. aFolder add: aStarObject].
	pending := #move.
	self say: 'MOVE ' , aStarObject name , ' to where? Click a folder, a basket, the printer, or a place on the desktop.'!
isPending
	^pending notNil!
lastCommandIs: aSymbol
	^lastCommand notNil and: [(lastCommand at: 1) == aSymbol]!
setUndo: aBlock
	undo := aBlock!
post: aString
	"Say aString, from another process: it shows when the windows next
	look (showPosted), as only their process draws the message line."
	posted := aString!
showPosted
	| m |
	posted == nil ifTrue: [^self].
	m := posted.
	posted := nil.
	message := m.
	Transcript show: m; cr.
	self displayMessage!
deselect
	selection == nil ifTrue: [^self].
	selection := nil.
	ScheduledControllers restore! !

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
	^96 @ 34!
windowArea
	"Where the Star's windows are, one above another: right of the first
	two columns of icons, or on a narrow screen, of the keys."
	Display width >= 560 ifTrue: [^256 @ 18 corner: Display extent].
	^72 @ 18 corner: Display extent! !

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
	ScheduledControllers starFocus: nil.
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
	Return, Backspace and Escape. With a window in focus, the Star's keys
	are its."
	| f |
	f := ScheduledControllers starFocus.
	f notNil ifTrue: [(code between: 128 and: 135) ifTrue: [f starKey: code]. ^self].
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
	selection == nil ifTrue: [^self say: 'Select something first: PROPS shows its properties.'].
	StarPropertySheet openOn: selection object!
start: aSymbol
	selection == nil ifTrue: [^self say: 'Select something to ' , (aSymbol == #move ifTrue: ['MOVE'] ifFalse: ['COPY']) , ' first.'].
	pending := aSymbol.
	self say: (aSymbol == #move ifTrue: ['MOVE'] ifFalse: ['COPY']) , ' ' , selection object name ,
		' to where? Click a folder, a basket, the printer, or a place on the desktop.'!
stop
	NotePlayer stopAll ifTrue: [^self say: 'Stopped the music.'].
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
finishInto: aStarObject
	"The second half of MOVE or COPY, by a click in a window: into what
	it shows."
	| sym |
	sym := pending.
	pending := nil.
	(aStarObject isKindOf: StarObject) ifFalse: [^self say: 'Stopped: nothing can go there.'].
	(selection == nil or: [selection object == aStarObject]) ifTrue: [^self say: 'Stopped: a thing cannot go into itself.'].
	^self do: sym to: aStarObject at: nil!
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
	aStarObject keepsWhatItReceives ifFalse: [
		undo := nil.
		^self say: said].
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
	tiles := OrderedCollection new.
	starFocus := nil.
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
	(active notNil and: [active isControlWanted]) ifTrue: [^active startUp].
	c := self controllerAt: Sensor mousePoint.
	c == nil ifTrue: [^self desktopActivity].
	Sensor anyButtonPressed ifFalse: [desktop lookForFiles. self saveIfIdle. ^System yield].
	self promote: c.
	c startUp!
desktopActivity
	| key |
	key := Sensor keyboard.
	key notNil ifTrue: [
		starFocus notNil ifTrue: [^starFocus keyTyped: key].
		^desktop key: key value].
	Sensor redButtonPressed ifTrue: [
		desktop redButtonAt: Sensor mousePoint.
		^Sensor waitNoButton].
	Sensor anyButtonPressed ifTrue: [^screenController startUp].
	desktop lookForFiles.
	self saveIfIdle.
	System yield!
restore
	self noteDrawing.
	self tile.
	desktop display.
	controllers do: [:c | c view display]!
openPendingDebuggers
	"Each time the windows look: what the printer has to say, too."
	super openPendingDebuggers.
	desktop == nil ifFalse: [desktop showPosted]!
unschedule: aController
	tiles == nil ifFalse: [tiles := (tiles reject: [:v | v == aController view]) asOrderedCollection].
	starFocus == aController ifTrue: [starFocus := nil].
	^super unschedule: aController!
desktop
	^desktop! !

!StarManager methodsFor: 'Star windows'!
openStarWindow: aView
	"Open a Star window. They share the right of the screen, one above
	another; with three open, the oldest closes."
	tiles == nil ifTrue: [tiles := OrderedCollection new].
	tiles size >= 3 ifTrue: [tiles first controller close].
	tiles addLast: aView.
	self tile.
	self schedule: aView controller.
	self starFocus: aView controller.
	self restore!
tile
	"Lay the Star windows out, one above another, in the window area."
	| area n h y |
	(tiles == nil or: [tiles isEmpty]) ifTrue: [^self].
	area := desktop windowArea.
	n := tiles size.
	h := area height // n.
	tiles doWithIndex: [:v :i |
		y := area top + (i - 1 * h).
		v reframe: ((area left @ y) corner: area right @ (i = n ifTrue: [area bottom] ifFalse: [y + h]))]!
tileWhere: aBlock
	"The Star window whose model aBlock answers true for, or nil."
	tiles == nil ifTrue: [^nil].
	^tiles detect: [:v | aBlock value: v model] ifNone: [nil]!
focusTile: aView
	self promote: aView controller.
	self starFocus: aView controller.
	desktop say: aView label , ' is open already.'!
isOpen: aStarObject
	^(self tileWhere: [:m | m == aStarObject]) notNil!
starFocus
	"The controller of the Star window the keys go to, or nil for the
	desktop."
	^starFocus!
starFocus: aController
	| old |
	old := starFocus.
	starFocus := aController.
	aController == nil ifFalse: [desktop deselect].
	old == aController ifTrue: [^self].
	(old notNil and: [controllers includes: old]) ifTrue: [old view displayLabel].
	aController == nil ifFalse: [aController view displayLabel]! !
