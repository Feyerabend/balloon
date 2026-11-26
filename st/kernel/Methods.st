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
	| c |
	c := receiver class.
	[c == nil] whileFalse: [
		c methodDictionary keysAndValuesDo: [:selector :m |
			"(a method replaced while it ran is still the same, if not identical)"
			(m == method or: [m sameAs: method]) ifTrue: [
				^c == receiver class
					ifTrue: [c name , '>>' , selector]
					ifFalse: [receiver class name , '(' , c name , ')>>' , selector]]].
		c := c superclass].
	^'a MethodContext'! !

!Message methodsFor: 'accessing'!
selector
	^selector!
arguments
	^args! !

!Message methodsFor: 'printing'!
printString
	^'a Message with selector: ' , selector printString! !
