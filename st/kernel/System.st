"The host's console, and the start of the image."!

Object subclass: #HostTranscript
	instanceVariableNames: ''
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

!HostTranscript methodsFor: 'output'!
show: aString
	"Write aString on the host's console (stdout, or the browser's console)."
	<primitive: 128>
	^self show: aString printString!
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

!HostTranscript methodsFor: 'printing'!
printString
	^'a HostTranscript'! !

!System class methodsFor: 'starting'!
startUp
	"The compiler written in Smalltalk compiles every method again, the
	compiler's own too, and the image runs on its methods from then on."
	| result |
	result := Compiler recompileAll.
	Transcript show: 'Balloon: compiled '; print: (result at: 1); show: ' methods in Smalltalk, ';
		show: ((result at: 2) = 0
			ifTrue: ['each the same as the bootstrap compiler''s']
			ifFalse: [(result at: 2) printString , ' different from the bootstrap compiler''s']); cr.
	Transcript show: 'Balloon: '; show: (Compiler evaluate: '3 + 4') printString;
		show: ', '; show: (Compiler evaluate: '30 factorial') printString; cr.
	(result at: 2) = 0 ifFalse: [^self error: 'the compilers differ']!
quit
	<primitive: 113>! !
