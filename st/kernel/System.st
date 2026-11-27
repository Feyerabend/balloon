"The host's console, and the start of the image."!

Object subclass: #HostTranscript
	instanceVariableNames: 'lines current'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Support'!

Object subclass: #System
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'System-Support'!

Smalltalk at: #Transcript put: HostTranscript new!
Smalltalk at: #SymbolTable put: nil!
Smalltalk at: #DependentsFields put: nil!
Smalltalk at: #ScheduledControllers put: nil!
Smalltalk at: #ErrorBlock put: nil!

!HostTranscript methodsFor: 'output'!
show: aString
	"Write aString on the host's console (stdout, or the browser's console),
	and keep it, a line at a time, for a window to show."
	aString isString ifFalse: [^self show: aString printString].
	self record: aString.
	self write: aString.
	self changed: #contents!
cr
	self show: (String with: Character lf)!
space
	self show: ' '!
tab
	self show: (String with: Character tab)!
print: anObject
	self show: anObject printString!
display: anObject
	self show: anObject displayString! !

!HostTranscript methodsFor: 'accessing'!
lines
	"The lines shown so far, the last ones, and the one being shown."
	lines == nil ifTrue: [^Array with: self currentLine].
	^lines asArray copyWith: self currentLine!
currentLine
	current == nil ifTrue: [^''].
	^current!
contents
	"All the lines kept, as one String."
	| s all |
	s := ''.
	all := self lines.
	all doWithIndex: [:line :i |
		s := s , line.
		i < all size ifTrue: [s := s , (String with: Character lf)]].
	^s! !

!HostTranscript methodsFor: 'private'!
write: aString
	<primitive: 128>
	^self primitiveFailed!
record: aString
	lines == nil ifTrue: [lines := OrderedCollection new].
	current == nil ifTrue: [current := ''].
	aString do: [:c |
		c value = 10
			ifTrue: [
				lines add: current.
				current := ''.
				lines size > 40 ifTrue: [lines := (lines copyFrom: lines size - 29 to: lines size) asOrderedCollection]]
			ifFalse: [current := current , (String with: c)]]! !

!HostTranscript methodsFor: 'printing'!
printString
	^'a HostTranscript'! !

!System class methodsFor: 'starting'!
startUp
	"The compiler written in Smalltalk compiles every method again, the
	compiler's own too, and the image runs on its methods from then on.
	Then, if the host has a screen, the Smalltalk-80 environment opens on it."
	| result |
	self startProcesses.
	result := Compiler recompileAll.
	Transcript show: 'Balloon: compiled '; print: (result at: 1); show: ' methods in Smalltalk, ';
		show: ((result at: 2) = 0
			ifTrue: ['each the same as the bootstrap compiler''s']
			ifFalse: [(result at: 2) printString , ' different from the bootstrap compiler''s']); cr.
	(result at: 2) = 0 ifFalse: [^self error: 'the compilers differ'].
	Transcript show: 'Balloon: 3 + 4 = '; show: (Compiler evaluate: '3 + 4') printString; cr.
	Transcript show: 'Balloon: 30 factorial ='; cr; show: '  '; show: (Compiler evaluate: '30 factorial') printString; cr.
	self edition = 1 ifTrue: [^StarManager open].
	ControlManager open! !

!System class methodsFor: 'editions'!
edition
	"What the page starts: 0 Smalltalk-80, 1 the Star desktop (st/star)."
	<primitive: 157>
	^0! !

!System class methodsFor: 'host'!
yield
	"Wait for the next frame (the next slice the host runs); meanwhile
	the processes of lower priority run, and when none is ready the host
	has the rest of this frame."
	FrameSemaphore == nil ifTrue: [^self hostYield].
	FrameSemaphore wait!
hostYield
	"Give the host the rest of this frame, whatever else is ready."
	<primitive: 134>!
startProcesses
	"Make the Semaphore the machine signals at every slice, for System
	yield; again after a snapshot is resumed, as the machine forgets it."
	FrameSemaphore == nil ifTrue: [FrameSemaphore := Semaphore new].
	self frameSemaphore: FrameSemaphore!
saveRequested
	"Whether the host has asked for a snapshot (the page is being hidden
	or closed); asking forgets it."
	<primitive: 160>
	^false!
frameSemaphore: aSemaphore
	<primitive: 141>
	^self primitiveFailed!
millisecondClock
	<primitive: 133>
	^0!
progress: done of: total
	"Tell the host how far a long piece of work has come (it shows it
	while the machine starts)."
	<primitive: 135>
	^self!
quit
	<primitive: 113>! !

!SystemDictionary methodsFor: 'retrieving'!
allClassesDo: aBlock
	"Each class, and its metaclass, in order of name."
	(self keys asSortedArray) do: [:k | | c |
		c := self at: k.
		(c isKindOf: Class) ifTrue: [aBlock value: c. aBlock value: c class]]!
implementorsOf: aSymbol
	"Class>>selector of every method of that selector."
	| result |
	result := OrderedCollection new.
	self allClassesDo: [:c | (c includesSelector: aSymbol) ifTrue: [result add: (Array with: c with: aSymbol)]].
	^result asArray!
sendersOf: aSymbol
	"Class>>selector of every method that sends aSymbol (or refers to it)."
	| result |
	result := OrderedCollection new.
	self allClassesDo: [:c |
		c methodDictionary keysAndValuesDo: [:sel :m |
			(m refersTo: aSymbol) ifTrue: [result add: (Array with: c with: sel)]]].
	^result asArray! !
