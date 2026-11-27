"Methods, contexts, blocks and messages. The fields of the contexts are
laid out as vm/interp.h expects: sender (or caller), instruction pointer,
stack pointer, then method, receiver map and receiver, or argument count,
starting pc and home; then the temporaries and the stack."!

Object variableByteSubclass: #CompiledMethod
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Methods'!

Object variableSubclass: #ContextPart
	instanceVariableNames: 'sender instructionPointer stackPointer'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Methods'!

ContextPart variableSubclass: #MethodContext
	instanceVariableNames: 'method receiverMap receiver'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Methods'!

ContextPart variableSubclass: #BlockContext
	instanceVariableNames: 'nargs startpc home'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Methods'!

Object subclass: #Message
	instanceVariableNames: 'selector args'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Methods'!

!CompiledMethod class methodsFor: 'instance creation'!
newMethod: numberOfBytes header: headerWord
	<primitive: 79>
	^self primitiveFailed! !

!CompiledMethod methodsFor: 'accessing'!
header
	^self objectAt: 1!
objectAt: index
	<primitive: 68>
	^self indexError: index!
objectAt: index put: anObject
	<primitive: 69>
	^self indexError: index!
numArgs
	^(self header bitShift: -10) bitAnd: 31!
numTemps
	^(self header bitShift: -15) bitAnd: 63!
numLiterals
	^(self header bitShift: -22) bitAnd: 255!
primitive
	^self header bitAnd: 1023!
literalAt: index
	^self objectAt: index + 1! !

!CompiledMethod methodsFor: 'testing'!
refersTo: anObject
	"Whether anObject is one of the literals (as a selector sent, a symbol,
	a global's Association) or in an Array that is. Sends of the special
	selectors (+, at:, ...) have no literal, and are not found so."
	1 to: self numLiterals do: [:i | | lit |
		lit := self literalAt: i.
		(lit == anObject or: [(lit isKindOf: Association) and: [lit value == anObject]]) ifTrue: [^true].
		(lit isArray and: [lit includes: anObject]) ifTrue: [^true]].
	^false! !

!CompiledMethod methodsFor: 'printing'!
printString
	^'a CompiledMethod'! !

!ContextPart methodsFor: 'accessing'!
sender
	^sender! !

!ContextPart methodsFor: 'blocks'!
blockCopy: numberOfArguments
	"Answer a BlockContext for the block whose code follows this send.
	The compiler sends this for every block that is not inlined."
	<primitive: 80>
	^self primitiveFailed! !

!ContextPart methodsFor: 'controlling'!
cannotReturn: value
	^self error: 'a block cannot return: its method has already returned'! !

!MethodContext methodsFor: 'accessing'!
method
	^method!
receiver
	^receiver!
home
	^self! !

!BlockContext methodsFor: 'evaluating'!
value
	<primitive: 81>
	^self wrongNumberOfArguments: 0!
value: arg
	<primitive: 81>
	^self wrongNumberOfArguments: 1!
value: arg1 value: arg2
	<primitive: 81>
	^self wrongNumberOfArguments: 2!
value: arg1 value: arg2 value: arg3
	<primitive: 81>
	^self wrongNumberOfArguments: 3!
valueWithArguments: anArray
	<primitive: 82>
	^self wrongNumberOfArguments: anArray size! !

!BlockContext methodsFor: 'errors'!
ifError: handler
	"The value of the receiver; or if an error happens while it runs
	(error:, a message not understood, a division by zero), the value of
	handler, a one-argument block, with the error's description, and the
	methods that were running are let go."
	| old result |
	old := ErrorBlock.
	ErrorBlock := [:message | ErrorBlock := old. ^handler value: message].
	result := self value.
	ErrorBlock := old.
	^result! !

!BlockContext methodsFor: 'controlling'!
whileTrue: aBlock
	^[self value] whileTrue: [aBlock value]!
whileFalse: aBlock
	^[self value] whileFalse: [aBlock value]!
whileTrue
	^[self value] whileTrue!
whileFalse
	^[self value] whileFalse!
repeat
	[true] whileTrue: [self value]! !

!BlockContext methodsFor: 'accessing'!
numArgs
	^nargs!
home
	^home! !

!BlockContext methodsFor: 'private'!
wrongNumberOfArguments: n
	^self error: 'a block of ' , nargs printString , ' arguments was given ' , n printString! !

!BlockContext methodsFor: 'printing'!
printString
	^'[] in ' , home printString! !

!MethodContext methodsFor: 'printing'!
printString
	"Class>>selector, with the class the method was found in."
	| found |
	found := self methodClassAndSelector.
	found == nil ifTrue: [^'a MethodContext'].
	(found at: 1) == receiver class ifTrue: [^(found at: 1) name , '>>' , (found at: 2)].
	^receiver class name , '(' , (found at: 1) name , ')>>' , (found at: 2)! !

!MethodContext methodsFor: 'debugging'!
methodClassAndSelector
	"The class the method is in and its selector, found by looking for it
	in the receiver's class and its superclasses; a doIt is DoIt."
	| c |
	c := receiver class.
	[c == nil] whileFalse: [
		c methodDictionary keysAndValuesDo: [:selector :m |
			"(a method replaced while it ran is still the same, if not identical)"
			(m == method or: [m sameAs: method]) ifTrue: [^Array with: c with: selector]].
		c := c superclass].
	method == Compiler lastDoIt ifTrue: [^Array with: receiver class with: #DoIt].
	^nil!
methodSource
	| found |
	method == Compiler lastDoIt ifTrue: [^Compiler lastDoItSource].
	found := self methodClassAndSelector.
	found == nil ifTrue: [^nil].
	^(found at: 1) sourceCodeAt: (found at: 2)!
tempNames
	"The names of the temporaries, as the compiler declared them."
	| c |
	c := self analysis.
	c == nil ifTrue: [^#()].
	^c tempNames!
analysis
	"The compiler, having compiled the method's source again."
	| source found |
	source := self methodSource.
	source == nil ifTrue: [^nil].
	method == Compiler lastDoIt ifTrue: [^Compiler analyze: source in: receiver class doIt: true].
	found := self methodClassAndSelector.
	^Compiler analyze: source in: (found at: 1) doIt: false!
tempAt: index
	^self basicAt: index!
tempAt: index put: anObject
	^self basicAt: index put: anObject! !

!ContextPart methodsFor: 'debugging'!
pc
	^instructionPointer!
restart
	"Begin the method again (a MethodContext on the running chain): the
	contexts above it are given up."
	<primitive: 137>
	^self error: 'only a method that is running can be restarted'!
reset
	"Set the method to begin again, its arguments kept, when the process
	it is in runs again (a process that is suspended)."
	<primitive: 140>
	^self primitiveFailed!
sourceRange
	"Where in its method's source the receiver stands: an Array, first
	and last index, or nil."
	| c |
	(instructionPointer isNil or: [(c := self home analysis) == nil]) ifTrue: [^nil].
	^c sourceRangeAt: instructionPointer! !

!BlockContext methodsFor: 'debugging'!
receiver
	^home receiver!
method
	^home method!
methodSource
	^home methodSource!
methodClassAndSelector
	^home methodClassAndSelector!
tempNames
	^home tempNames!
tempAt: index
	^home tempAt: index! !

!Message methodsFor: 'accessing'!
selector
	^selector!
arguments
	^args! !

!Message methodsFor: 'printing'!
printString
	^'a Message with selector: ' , selector printString! !
