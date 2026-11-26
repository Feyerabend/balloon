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
	Transcript show: 'Balloon: '; show: Smalltalk size printString; show: ' globals, 3 + 4 = ';
		print: 3 + 4; show: ', 20 factorial needs LargeIntegers, 12 factorial = '; print: 12 factorial; cr!
quit
	<primitive: 113>! !
