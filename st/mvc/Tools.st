"The tools of Smalltalk-80: the Inspector, the System Browser and the
Debugger, each a model with views on it in a window: lists, and text that
can be edited, evaluated in, and accepted."!

Object subclass: #Inspector
	instanceVariableNames: 'object field'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Inspector'!

Object subclass: #Browser
	instanceVariableNames: 'category className meta protocol selector'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Browser'!

Object subclass: #MessageSet
	instanceVariableNames: 'label methods index'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Browser'!

Object subclass: #FileList
	instanceVariableNames: 'names index'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-File Model'!

View subclass: #ClockView
	instanceVariableNames: 'shown'
	classVariableNames: 'Sines'
	poolDictionaries: ''
	category: 'Interface-Clock'!

Object subclass: #Prompter
	instanceVariableNames: 'answer done'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Interface-Prompter'!

Object subclass: #Debugger
	instanceVariableNames: 'message contexts frame field done process notifier'
	classVariableNames: 'Depth'
	poolDictionaries: ''
	category: 'Interface-Debugger'!

!Inspector class methodsFor: 'opening'!
inspect: anObject
	"Open a window on anObject's fields. Without windows, answer the
	Inspector."
	| inspector v name |
	inspector := self new setObject: anObject.
	ScheduledControllers == nil ifTrue: [^inspector].
	name := anObject class name.
	v := StandardSystemView label: ((name at: 1) isVowel ifTrue: ['an '] ifFalse: ['a ']) , name
		frame: (ScheduledControllers fit: (Sensor mousePoint + (8 @ 8) extent: 300 @ 160)).
	v model: inspector.
	v addSubView: (ListView on: inspector list: #fieldList selected: #fieldIndex
		changeSelected: #fieldIndex: menu: #fieldMenu) in: (0 @ 0 corner: 35 @ 100).
	v addSubView: (TextView on: inspector aspect: #fieldText change: #acceptFieldText:)
		in: (35 @ 0 corner: 100 @ 100).
	ScheduledControllers openView: v.
	^inspector! !

!Inspector methodsFor: 'fields'!
object
	^object!
fieldList
	"self, the named fields, then the indexed ones (the first 200)."
	| names |
	names := OrderedCollection with: 'self'.
	names addAll: object class allInstVarNames.
	1 to: (self indexedSize min: 200) do: [:i | names add: i printString].
	^names asArray!
indexedSize
	(object class == SmallInteger or: [object class isVariable not]) ifTrue: [^0].
	^object basicSize!
namedSize
	object class == SmallInteger ifTrue: [^0].
	^object class allInstVarNames size!
fieldIndex
	^field == nil ifTrue: [0] ifFalse: [field]!
fieldIndex: anInteger
	field := anInteger.
	self changed: #fieldIndex.
	self changed: #fieldText!
fieldValue
	| i |
	i := self fieldIndex.
	i <= 1 ifTrue: [^object].
	i <= (self namedSize + 1) ifTrue: [^object instVarAt: i - 1].
	^object basicAt: i - 1 - self namedSize!
fieldText
	self fieldIndex = 0 ifTrue: [^''].
	^self fieldValue printString!
acceptFieldText: aString
	"Evaluate aString, with the object as self, and store its value in
	the field."
	| value i |
	value := Compiler evaluate: aString for: object.
	i := self fieldIndex.
	i <= 1 ifTrue: [^self changed: #fieldText].
	i <= (self namedSize + 1)
		ifTrue: [object instVarAt: i - 1 put: value]
		ifFalse: [object basicAt: i - 1 - self namedSize put: value].
	self changed: #fieldText!
fieldMenu
	^#(('inspect' #inspectField))!
inspectField
	self fieldValue inspect!
doItReceiver
	^object! !

!Inspector methodsFor: 'private'!
setObject: anObject
	object := anObject.
	field := 0! !

!Browser class methodsFor: 'opening'!
open
	"The System Browser: categories, classes, protocols and methods,
	and the text of the one chosen; accept compiles it."
	| b v |
	b := self new.
	v := StandardSystemView label: 'System Browser'
		frame: (ScheduledControllers fit: (12 @ 12 extent: 616 @ 440)).
	v model: b.
	v addSubView: (ListView on: b list: #categoryList selected: #categoryIndex
		changeSelected: #categoryIndex: menu: #categoryMenu) in: (0 @ 0 corner: 25 @ 40).
	v addSubView: (ListView on: b list: #classList selected: #classIndex
		changeSelected: #classIndex: menu: #classMenu) in: (25 @ 0 corner: 50 @ 40).
	v addSubView: (ListView on: b list: #protocolList selected: #protocolIndex
		changeSelected: #protocolIndex: menu: #protocolMenu) in: (50 @ 0 corner: 75 @ 40).
	v addSubView: (ListView on: b list: #selectorList selected: #selectorIndex
		changeSelected: #selectorIndex: menu: #selectorMenu) in: (75 @ 0 corner: 100 @ 40).
	v addSubView: (TextView on: b aspect: #text change: #acceptText:) in: (0 @ 40 corner: 100 @ 100).
	ScheduledControllers openView: v.
	^b! !

!Browser methodsFor: 'lists'!
categoryList
	^SystemOrganization keys asSortedArray!
categoryIndex
	^self categoryList indexOf: category!
categoryIndex: i
	category := i = 0 ifTrue: [nil] ifFalse: [self categoryList at: i].
	className := protocol := selector := nil.
	self changedAll!
classList
	category == nil ifTrue: [^#()].
	^SystemOrganization at: category!
classIndex
	^self classList indexOf: className!
classIndex: i
	className := i = 0 ifTrue: [nil] ifFalse: [self classList at: i].
	protocol := selector := nil.
	self changedAll!
protocolList
	| names |
	self selectedClass == nil ifTrue: [^#()].
	names := self selectedClass organization protocolNames.
	(protocol notNil and: [(names includes: protocol) not]) ifTrue: [names := names copyWith: protocol].
	^names!
protocolIndex
	^self protocolList indexOf: protocol!
protocolIndex: i
	protocol := i = 0 ifTrue: [nil] ifFalse: [self protocolList at: i].
	selector := nil.
	self changed: #protocolIndex; changed: #selectorList; changed: #text!
selectorList
	protocol == nil ifTrue: [^#()].
	^self selectedClass organization selectorsIn: protocol!
selectorIndex
	^self selectorList indexOf: selector!
selectorIndex: i
	selector := i = 0 ifTrue: [nil] ifFalse: [self selectorList at: i].
	self changed: #selectorIndex; changed: #text!
selectedClass
	| c |
	className == nil ifTrue: [^nil].
	c := Smalltalk at: className.
	meta == true ifTrue: [^c class].
	^c! !

!Browser methodsFor: 'text'!
text
	selector == nil ifFalse: [^self selectedClass sourceCodeAt: selector].
	className == nil ifTrue: [
		category == nil ifTrue: [^''].
		^'Object subclass: #NameOfClass
	instanceVariableNames: ''one two''
	classVariableNames: ''''
	category: ''' , category , ''''].
	protocol == nil ifTrue: [^self selectedClass theNonMetaClass definition].
	^'message selector and arguments
	"comment"
	| temporaries |
	statements'!
acceptText: aString
	"Compile the text as a method of the chosen class, in the chosen
	protocol, and choose it."
	| cls sel |
	cls := self selectedClass.
	(protocol == nil and: [selector == nil]) ifTrue: [^self acceptDefinition: aString].
	sel := cls compile: aString classified: (protocol == nil ifTrue: [#'as yet unclassified'] ifFalse: [protocol]).
	protocol := cls organization protocolOf: sel.
	selector := sel.
	Transcript show: cls name , '>>' , sel , ' compiled'; cr.
	self changedAll! !

!Browser methodsFor: 'classes'!
acceptDefinition: aString
	"Evaluate a class definition, and choose the class it makes."
	| cls |
	cls := Compiler evaluate: aString.
	(cls isKindOf: Class) ifFalse: [^Transcript show: 'Not a class definition'; cr].
	SystemOrganization associationsDo: [:a | (a value includes: cls name asSymbol) ifTrue: [category := a key]].
	className := cls name asSymbol.
	meta := false.
	protocol := selector := nil.
	Transcript show: cls name , ' defined'; cr.
	self changed: #categoryList.
	self changedAll! !

!Browser methodsFor: 'menus'!
categoryMenu
	^#(('file out' #fileOutCategory))!
fileOutCategory
	category == nil ifFalse: [Smalltalk fileOutCategory: category]!
classMenu
	^#(('instance' #showInstance) ('class' #showClass) ('inspect class' #inspectClass) ('references' #browseReferences)
		('file out' #fileOutClass))!
fileOutClass
	className == nil ifFalse: [(Smalltalk at: className) fileOut]!
browseReferences
	className == nil ifTrue: [^self].
	MessageSet open: 'references to ' , className
		on: (Smalltalk sendersOf: (Smalltalk at: className))!
protocolMenu
	^#(('add protocol' #addProtocol))!
addProtocol
	"A new protocol, its name asked for, to accept a method into."
	| name |
	self selectedClass == nil ifTrue: [^self].
	name := Prompter request: 'Name of the new protocol' initialAnswer: 'as yet unclassified'.
	(name == nil or: [name isEmpty]) ifTrue: [^self].
	protocol := name asSymbol.
	selector := nil.
	self changed: #protocolList; changed: #protocolIndex; changed: #selectorList; changed: #text!
showInstance
	meta := false.
	protocol := selector := nil.
	self changedAll!
showClass
	meta := true.
	protocol := selector := nil.
	self changedAll!
inspectClass
	self selectedClass == nil ifFalse: [self selectedClass inspect]!
selectorMenu
	^#(('senders' #browseSenders) ('implementors' #browseImplementors) ('remove' #removeMethod) ('inspect method' #inspectMethod))!
browseSenders
	selector == nil ifTrue: [^self].
	MessageSet open: 'senders of ' , selector on: (Smalltalk sendersOf: selector)!
browseImplementors
	selector == nil ifTrue: [^self].
	MessageSet open: 'implementors of ' , selector on: (Smalltalk implementorsOf: selector)!
removeMethod
	selector == nil ifTrue: [^self].
	(PopUpMenu confirm: 'Remove ' , self selectedClass name , '>>' , selector , '?') ifFalse: [^self].
	self selectedClass removeSelector: selector.
	Transcript show: self selectedClass name , '>>' , selector , ' removed'; cr.
	selector := nil.
	self changed: #protocolList; changed: #protocolIndex; changed: #selectorList; changed: #selectorIndex; changed: #text!
inspectMethod
	selector == nil ifFalse: [(self selectedClass compiledMethodAt: selector) inspect]! !

!Browser methodsFor: 'private'!
changedAll
	#(#categoryIndex #classList #classIndex #protocolList #protocolIndex #selectorList #selectorIndex #text)
		do: [:aspect | self changed: aspect]! !

!Class methodsFor: 'printing'!
definition
	"The message that defines the receiver."
	| kind vars cvars cat |
	kind := self isVariable
		ifFalse: [' subclass: #']
		ifTrue: [
			(format bitShift: -13) = 2
				ifTrue: [' variableByteSubclass: #']
				ifFalse: [(format bitShift: -13) = 1
					ifTrue: [' variableWordSubclass: #']
					ifFalse: [' variableSubclass: #']]].
	vars := ''.
	instanceVariables do: [:v | vars := vars , v , ' '].
	cvars := ''.
	classPool == nil ifFalse: [classPool keysDo: [:k | cvars := cvars , k , ' ']].
	cat := ''.
	SystemOrganization associationsDo: [:a | (a value includes: name asSymbol) ifTrue: [cat := a key]].
	^(superclass == nil ifTrue: ['nil'] ifFalse: [superclass name]) , kind , name ,
		(String with: Character lf) , '	instanceVariableNames: ''' , vars , '''' ,
		(String with: Character lf) , '	classVariableNames: ''' , cvars , '''' ,
		(String with: Character lf) , '	category: ''' , cat , ''''! !

!Debugger class methodsFor: 'opening'!
openOn: aContext message: aString
	"Report the error in the Transcript, and open a debugger on the
	methods that were running, aContext and its senders; give the mouse to
	the windows, on top of them, until proceed (answer nil to whoever
	raised the error) or abandon (go back to the windows, from the
	outermost loop)."
	Transcript show: 'Error: ' , aString; cr.
	^self open: aContext label: 'Error: ' , aString!
stepped: aContext
	"A step has come to aContext's next message: open a debugger on it,
	and go on when it proceeds, steps or sends."
	^self open: aContext label: 'Step'!
open: aContext label: aString
	"In the process that runs the windows, a debugger with a loop of its
	own, on top of the methods that were running; in any other process,
	the process stops and the windows open a debugger on it."
	| d |
	(ScheduledControllers isUIProcess: Processor activeProcess) ifFalse: [
		^ScheduledControllers debug: Processor activeProcess context: aContext label: aString].
	Depth == nil ifTrue: [Depth := 0].
	Depth >= 4 ifTrue: [^ScheduledControllers recover].
	Depth := Depth + 1.
	d := self new setContext: aContext message: aString.
	d open.
	ScheduledControllers runUntil: [d isDone].
	Depth := Depth - 1.
	^nil!
reset
	Depth := 0!
leaveOne
	"A debugger's loop has been given up (restart): one fewer is open."
	Depth := Depth - 1 max: 0!
armStep: aContext into: aBoolean selector: aSymbol
	"Stop when aContext is about to send its next message, or with
	aBoolean, in the next method it sends one to, by sending aSymbol to
	the receiver with the context then."
	<primitive: 138>
	^self primitiveFailed! !

!Debugger methodsFor: 'opening'!
open
	"First a notifier, as in Smalltalk-80: the error and the top of the
	stack, to proceed, abandon, or debug."
	| v |
	notifier := true.
	v := StandardSystemView label: message
		frame: (ScheduledControllers fit: (40 @ 36 extent: 400 @ 96)).
	v model: self.
	v addSubView: (ListView on: self list: #frameList selected: #frameIndex
		changeSelected: #frameIndex: menu: #frameMenu).
	ScheduledControllers openView: v!
debug
	"From the notifier: the whole debugger, on the same frames."
	self closeWindows.
	self openDebugger!
openDebugger
	| v |
	notifier := false.
	v := StandardSystemView label: message
		frame: (ScheduledControllers fit: (40 @ 36 extent: 560 @ 420)).
	v model: self.
	v addSubView: (ListView on: self list: #frameList selected: #frameIndex
		changeSelected: #frameIndex: menu: #frameMenu) in: (0 @ 0 corner: 100 @ 30).
	v addSubView: (TextView on: self aspect: #text change: #acceptText: selection: #sourceRange) in: (0 @ 30 corner: 100 @ 70).
	v addSubView: (ListView on: self list: #fieldList selected: #fieldIndex
		changeSelected: #fieldIndex: menu: #frameMenu) in: (0 @ 70 corner: 35 @ 100).
	v addSubView: (TextView on: self aspect: #fieldText change: nil) in: (35 @ 70 corner: 100 @ 100).
	ScheduledControllers openView: v! !

!Debugger methodsFor: 'frames'!
frameList
	^contexts collect: [:c | c printString]!
frameIndex
	^frame!
frameIndex: i
	frame := i.
	field := 0.
	self changed: #frameIndex; changed: #text; changed: #fieldList; changed: #fieldIndex; changed: #fieldText!
context
	frame = 0 ifTrue: [^nil].
	^contexts at: frame!
text
	| s |
	self context == nil ifTrue: [^''].
	s := self context methodSource.
	s == nil ifTrue: [^'(no source)'].
	^s!
sourceRange
	"Where the chosen frame stands in its source, to be selected."
	self context == nil ifTrue: [^nil].
	^self context sourceRange!
acceptText: aString
	"Compile the method again; the frames that run it go on in the old one."
	| found |
	self context == nil ifTrue: [^self].
	found := self context methodClassAndSelector.
	(found == nil or: [(found at: 2) == #DoIt]) ifTrue: [^Transcript show: 'Not a method to compile'; cr].
	(found at: 1) compile: aString.
	Transcript show: (found at: 1) name , '>>' , (found at: 2) , ' compiled'; cr!
frameMenu
	notifier == true ifTrue: [^#(('proceed' #proceed) ('debug' #debug) ('abandon' #abandon))].
	^#(('proceed' #proceed) ('abandon' #abandon) ('step' #step) ('send' #send) ('restart' #restart)
		('inspect receiver' #inspectReceiver) ('inspect field' #inspectField))!
doItReceiver
	self context == nil ifTrue: [^nil].
	^self context receiver! !

!Debugger methodsFor: 'fields'!
fieldList
	| c names |
	c := self context.
	c == nil ifTrue: [^#()].
	names := OrderedCollection with: 'self'.
	c receiver class == SmallInteger ifFalse: [names addAll: c receiver class allInstVarNames].
	names addAll: c tempNames.
	^names asArray!
fieldIndex
	^field!
fieldIndex: i
	field := i.
	self changed: #fieldIndex; changed: #fieldText!
fieldValue
	| c named |
	c := self context.
	(c == nil or: [field = 0]) ifTrue: [^nil].
	field = 1 ifTrue: [^c receiver].
	named := c receiver class == SmallInteger ifTrue: [0] ifFalse: [c receiver class allInstVarNames size].
	field <= (named + 1) ifTrue: [^c receiver instVarAt: field - 1].
	^c tempAt: field - 1 - named!
fieldText
	field = 0 ifTrue: [^''].
	^self fieldValue printString! !

!Debugger methodsFor: 'control'!
isDone
	^done == true!
proceed
	"Go on from where the error happened, as if the method that raised it
	had answered nil."
	done := true.
	self close.
	process == nil ifFalse: [process resume]!
abandon
	"Give up what was being done: the process, if it is another, ends;
	else go back to the windows."
	done := true.
	self close.
	process == nil ifFalse: [^process terminate].
	ScheduledControllers recover!
step
	"Go on until the chosen frame is about to send its next message (or,
	if it returns first, its sender is), and stop there."
	self context == nil ifTrue: [^self].
	Debugger armStep: self context into: false selector: #stepped:.
	self proceed!
send
	"Go on into the next message the chosen frame sends, and stop at the
	beginning of its method."
	self context == nil ifTrue: [^self].
	Debugger armStep: self context into: true selector: #stepped:.
	self proceed!
restart
	"Begin the chosen frame's method again, from its first statement;
	the frames above it are given up."
	| c |
	c := self context.
	c == nil ifTrue: [^self].
	c := c home.
	done := true.
	self close.
	process == nil ifFalse: [
		"another process: it begins the method again when it runs"
		c reset.
		process suspendedContext: c.
		^process resume].
	Debugger leaveOne.
	c restart!
inspectReceiver
	self context == nil ifFalse: [self context receiver inspect]!
inspectField
	self fieldValue inspect!
close
	self closeWindows!
closeWindows
	(ScheduledControllers controllers select: [:c | c model == self]) do: [:c | c close]! !

!Debugger methodsFor: 'private'!
setProcess: aProcess
	"The debugger is on aProcess, stopped, not on the one running the windows."
	process := aProcess!
setContext: aContext message: aString
	| c |
	message := aString.
	contexts := OrderedCollection new.
	c := aContext.
	[c == nil or: [contexts size >= 30]] whileFalse: [
		contexts add: c.
		c := c sender].
	"the first frame worth looking at: past doesNotUnderstand: and error:"
	frame := 1.
	[frame < contexts size and: [#('Object>>error:' 'Object>>doesNotUnderstand:') includes: (self frameSelectorName: frame)]]
		whileTrue: [frame := frame + 1].
	field := 0.
	done := false!
frameSelectorName: i
	| found |
	found := (contexts at: i) methodClassAndSelector.
	found == nil ifTrue: [^''].
	^(found at: 1) name , '>>' , (found at: 2)! !

!MessageSet class methodsFor: 'opening'!
open: aString on: pairs
	"A list of Class>>selector, and the source of the one chosen; accept
	compiles it in its class."
	| m v |
	m := self new setLabel: aString methods: pairs.
	pairs isEmpty ifTrue: [^Transcript show: 'There are no ' , aString; cr].
	v := StandardSystemView label: aString , ' (' , pairs size printString , ')'
		frame: (ScheduledControllers fit: (60 @ 60 extent: 520 @ 340)).
	v model: m.
	v addSubView: (ListView on: m list: #list selected: #index changeSelected: #index: menu: #menu)
		in: (0 @ 0 corner: 100 @ 35).
	v addSubView: (TextView on: m aspect: #text change: #acceptText:) in: (0 @ 35 corner: 100 @ 100).
	ScheduledControllers openView: v.
	^m! !

!MessageSet methodsFor: 'accessing'!
list
	^methods collect: [:pair | (pair at: 1) name , '>>' , (pair at: 2)]!
index
	^index == nil ifTrue: [0] ifFalse: [index]!
index: i
	index := i.
	self changed: #index; changed: #text!
selected
	self index = 0 ifTrue: [^nil].
	^methods at: index!
text
	self selected == nil ifTrue: [^''].
	^(self selected at: 1) sourceCodeAt: (self selected at: 2)!
acceptText: aString
	self selected == nil ifTrue: [^self].
	(self selected at: 1) compile: aString.
	Transcript show: (self list at: index) , ' compiled'; cr!
menu
	^#(('senders' #browseSenders) ('implementors' #browseImplementors))!
browseSenders
	self selected == nil ifFalse: [
		MessageSet open: 'senders of ' , (self selected at: 2) on: (Smalltalk sendersOf: (self selected at: 2))]!
browseImplementors
	self selected == nil ifFalse: [
		MessageSet open: 'implementors of ' , (self selected at: 2) on: (Smalltalk implementorsOf: (self selected at: 2))]! !

!MessageSet methodsFor: 'private'!
setLabel: aString methods: pairs
	label := aString.
	methods := pairs.
	index := 0! !

!FileList class methodsFor: 'opening'!
open
	"The files on Disk, and the contents of the one chosen; accept writes
	it. The list's menu files in, exports, renames, removes, and makes a
	new file. Files dropped on the page in the browser come into the list
	at the next update."
	| f v |
	f := self new update.
	v := StandardSystemView label: 'File List'
		frame: (ScheduledControllers fit: (40 @ 40 extent: 480 @ 360)).
	v model: f.
	v addSubView: (ListView on: f list: #list selected: #index changeSelected: #index: menu: #menu)
		in: (0 @ 0 corner: 100 @ 30).
	v addSubView: (TextView on: f aspect: #text change: #acceptText:) in: (0 @ 30 corner: 100 @ 100).
	ScheduledControllers openView: v.
	^f! !

!FileList methodsFor: 'accessing'!
list
	^names!
index
	^index!
index: i
	index := i.
	self changed: #index; changed: #text!
selected
	index = 0 ifTrue: [^nil].
	^names at: index!
text
	self selected == nil ifTrue: [^''].
	^Disk contentsOf: self selected!
acceptText: aString
	self selected == nil ifTrue: [^Transcript show: 'Choose a file, or make a new one, first'; cr].
	Disk at: self selected put: aString.
	Transcript show: self selected , ' written'; cr! !

!FileList methodsFor: 'menu'!
menu
	^#(('file in' #fileIn) ('export' #export) ('rename' #rename) ('remove' #remove)
		('new file' #newFile) ('update' #update))!
fileIn
	self selected == nil ifTrue: [^self].
	Transcript show: 'filing in ' , self selected; cr.
	Disk fileIn: self selected.
	Transcript show: self selected , ' filed in'; cr!
export
	self selected == nil ifFalse: [Disk export: self selected]!
rename
	| name |
	self selected == nil ifTrue: [^self].
	name := Prompter request: 'New name for ' , self selected initialAnswer: self selected.
	(name isEmpty or: [name = self selected]) ifTrue: [^self].
	Disk rename: self selected to: name.
	self update; select: name!
remove
	self selected == nil ifTrue: [^self].
	(PopUpMenu confirm: 'Remove the file ' , self selected , '?') ifFalse: [^self].
	Disk removeKey: self selected.
	self update!
newFile
	| name |
	name := Prompter request: 'Name of the new file' initialAnswer: 'new.st'.
	name isEmpty ifTrue: [^self].
	(Disk includesKey: name) ifFalse: [Disk at: name put: ''].
	self update; select: name!
update
	"The list again, as the files are now."
	| was |
	was := names == nil ifTrue: [nil] ifFalse: [self selected].
	names := Disk fileNames.
	index := 0.
	was == nil ifFalse: [index := names indexOf: was].
	self changed: #list; changed: #index; changed: #text! !

!FileList methodsFor: 'private'!
select: aString
	self index: (names indexOf: aString)! !

!ClockView class methodsFor: 'opening'!
open
	"An analog clock in a window of its own, at the top right, kept going
	by a process in the background that draws it again every second."
	^self openAt: ((Display width - 148 max: 0) @ 22 extent: 136 @ 150)!
openAt: aRectangle
	| v clock |
	v := StandardSystemView label: 'Clock' frame: aRectangle.
	clock := self new.
	v addSubView: clock.
	ScheduledControllers openView: v.
	clock startTicking.
	^clock! !

!ClockView methodsFor: 'ticking'!
startTicking
	"Draw again when the second changes, while the window is open."
	[[self isOpen] whileTrue: [
		(Delay forMilliseconds: 100) wait.
		Time secondsOfDay = shown ifFalse: [self show]]]
		forkAt: Processor userBackgroundPriority!
isOpen
	^(ScheduledControllers controllers detect: [:c | c view == self topView] ifNone: [nil]) notNil!
show
	"Draw the receiver: at once if its window is in front, else behind
	those in front of it; not if it is collapsed."
	(Display == nil or: [frame == nil or: [self topView isCollapsed]]) ifTrue: [^self].
	(self isVisible and: [ScheduledControllers isHolding not])
		ifTrue: [self display]
		ifFalse: [ScheduledControllers redisplay: self]! !

!ClockView methodsFor: 'displaying'!
displayView
	"A dial of sixty marks, longer at the hours and longest at the
	quarters, and the hour, minute and second hands."
	| r center radius now pen minute |
	r := self insideFrame insetBy: 2.
	center := r center.
	radius := (r width min: r height) // 2 - 2.
	radius < 12 ifTrue: [^self].
	now := Time now.
	shown := now asSeconds.
	pen := Pen on: Display.
	pen clipRect: self insideFrame.
	0 to: 59 do: [:k |
		k \\ 5 = 0
			ifTrue: [
				self line: pen nib: (k \\ 15 = 0 ifTrue: [3] ifFalse: [2]) from: (self at: k radius: radius - (k \\ 15 = 0 ifTrue: [8] ifFalse: [6]) center: center)
					to: (self at: k radius: radius center: center)]
			ifFalse: [Display fillBlack: ((self at: k radius: radius center: center) extent: 1 @ 1)]].
	minute := now minutes.
	self line: pen nib: 3 from: center to: (self at: now hours \\ 12 * 5 + (minute // 12) radius: radius * 5 // 10 center: center).
	self line: pen nib: 2 from: center to: (self at: minute radius: radius * 8 // 10 center: center).
	self line: pen nib: 1 from: center to: (self at: now seconds radius: radius * 9 // 10 center: center).
	Display fillBlack: (center - (2 @ 2) extent: 5 @ 5)! !

!ClockView methodsFor: 'private'!
line: aPen nib: size from: start to: stop
	"A line with a square nib of size, centred on the points."
	| half |
	half := size - 1 // 2.
	aPen defaultNib: size.
	aPen drawFrom: start - half to: stop - half!
at: minute radius: r center: center
	"The point at r from center, towards minute of sixty: 0 up, 15 to
	the right."
	^center + ((r * (self sine: minute) + 500 // 1000) @ (0 - (r * (self sine: minute + 15) + 500 // 1000)))!
sine: minute
	"The sine of minute times 6 degrees, in thousandths."
	| k |
	Sines == nil ifTrue: [
		Sines := #(0 105 208 309 407 500 588 669 743 809 866 914 951 978 995 1000)].
	k := minute \\ 60.
	k <= 15 ifTrue: [^Sines at: k + 1].
	k <= 30 ifTrue: [^Sines at: 30 - k + 1].
	k <= 45 ifTrue: [^0 - (Sines at: k - 30 + 1)].
	^0 - (Sines at: 60 - k + 1)! !

!Prompter class methodsFor: 'asking'!
request: aString initialAnswer: answerString
	"Ask for a line of text, as Smalltalk-80's FillInTheBlank: a small
	window labelled with the question, the answer to edit; Return or
	accept answers it."
	| p v |
	ScheduledControllers == nil ifTrue: [^answerString].
	p := self new setAnswer: answerString.
	v := StandardSystemView label: aString
		frame: (ScheduledControllers fit: (Sensor mousePoint - (100 @ 20) extent: ((StrikeFont bold widthOf: aString) + 40 max: 260) @ 44)).
	v model: p.
	v addSubView: (TextView on: p aspect: #answer change: #accept:).
	ScheduledControllers openView: v.
	ScheduledControllers runUntil: [p isDone].
	^p answer!
request: aString
	^self request: aString initialAnswer: ''! !

!Prompter methodsFor: 'accessing'!
answer
	^answer!
accept: aString
	answer := aString.
	done := true.
	(ScheduledControllers controllers select: [:c | c model == self]) do: [:c | c close]!
acceptsOnReturn
	^true!
isDone
	^done == true! !

!Prompter methodsFor: 'private'!
setAnswer: aString
	answer := aString.
	done := false! !
