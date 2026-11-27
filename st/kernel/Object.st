"Object, nil, true and false."!

nil subclass: #Object
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Objects'!

Object subclass: #UndefinedObject
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Objects'!

Object subclass: #Boolean
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Objects'!

Boolean subclass: #True
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Objects'!

Boolean subclass: #False
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Objects'!

!Object methodsFor: 'comparing'!
== anObject
	"Answer whether the receiver and the argument are the same object."
	<primitive: 110>
	self primitiveFailed!
= anObject
	^self == anObject!
~= anObject
	^(self = anObject) == false!
~~ anObject
	^(self == anObject) == false!
hash
	^self identityHash!
identityHash
	<primitive: 75>
	self primitiveFailed! !

!Object methodsFor: 'class membership'!
class
	<primitive: 111>
	self primitiveFailed!
isKindOf: aClass
	| c |
	c := self class.
	[c == nil] whileFalse: [
		c == aClass ifTrue: [^true].
		c := c superclass].
	^false!
isMemberOf: aClass
	^self class == aClass!
respondsTo: aSymbol
	^self class canUnderstand: aSymbol! !

!Object methodsFor: 'testing'!
isNil
	^false!
notNil
	^true!
isString
	^false!
isSymbol
	^false!
isNumber
	^false!
isInteger
	^false!
isRational
	^false!
isFraction
	^false!
isFloat
	^false!
isCharacter
	^false!
isArray
	^false! !

!Object methodsFor: 'accessing'!
yourself
	^self!
at: index
	<primitive: 60>
	^self indexError: index!
at: index put: anObject
	<primitive: 61>
	^self indexError: index!
basicAt: index
	<primitive: 60>
	^self indexError: index!
basicAt: index put: anObject
	<primitive: 61>
	^self indexError: index!
size
	<primitive: 62>
	^0!
basicSize
	<primitive: 62>
	^0!
instVarAt: index
	<primitive: 73>
	^self indexError: index!
instVarAt: index put: anObject
	<primitive: 74>
	^self indexError: index!
-> anObject
	^Association key: self value: anObject! !

!Object methodsFor: 'system primitives'!
become: otherObject
	"Swap the identities of the receiver and otherObject: every reference
	to the one now refers to the other."
	<primitive: 72>
	self primitiveFailed! !

!Object methodsFor: 'evaluating'!
executeMethod: aCompiledMethod
	"Run aCompiledMethod, of no arguments, with the receiver as self,
	whatever its class: how doIts run without being installed."
	<primitive: 136>
	^self primitiveFailed!
doItReceiver
	"What self is, in code evaluated in a view of the receiver."
	^nil!
inspect
	^Inspector inspect: self! !

!Object methodsFor: 'message handling'!
perform: aSymbol
	<primitive: 83>
	^self error: 'perform: with the wrong number of arguments'!
perform: aSymbol with: anObject
	<primitive: 83>
	^self error: 'perform: with the wrong number of arguments'!
perform: aSymbol with: firstObject with: secondObject
	<primitive: 83>
	^self error: 'perform: with the wrong number of arguments'!
perform: aSymbol withArguments: anArray
	<primitive: 84>
	^self error: 'perform: with the wrong number of arguments'! !

!Object methodsFor: 'dependents'!
dependents
	"The objects that depend on the receiver, kept in DependentsFields, as
	in the Blue Book, so that every object can have them."
	DependentsFields == nil ifTrue: [^#()].
	^DependentsFields at: self ifAbsent: [#()]!
addDependent: anObject
	DependentsFields == nil ifTrue: [DependentsFields := Dictionary new].
	DependentsFields at: self put: ((self dependents copyWith: anObject) asArray)!
removeDependent: anObject
	| rest |
	rest := self dependents reject: [:each | each == anObject].
	rest isEmpty
		ifTrue: [DependentsFields == nil ifFalse: [DependentsFields removeKey: self]]
		ifFalse: [DependentsFields at: self put: rest]!
changed
	self changed: self!
changed: aParameter
	self dependents do: [:each | each update: aParameter]!
update: aParameter
	"An object the receiver depends on has changed."
	^self!
release
	DependentsFields == nil ifFalse: [DependentsFields removeKey: self]! !

!Object methodsFor: 'printing'!
printString
	| name |
	name := self class name.
	^((name at: 1) isVowel ifTrue: ['an '] ifFalse: ['a ']) , name!
displayString
	^self printString!
printNl
	Transcript show: self printString; cr! !

!Object methodsFor: 'errors'!
error: aString
	"With windows open, open a debugger on the methods that were running;
	without, report the error in the Transcript, with the methods it
	happened in, and stop the machine."
	| c n h |
	"inside ifError:, the error goes to its handler instead"
	ErrorBlock == nil ifFalse: [
		h := ErrorBlock.
		ErrorBlock := nil.
		^h value: aString].
	ScheduledControllers == nil ifFalse: [^Debugger openOn: thisContext sender message: aString].
	Transcript show: 'Error: ' , aString; cr.
	"where it happened: the methods that were running, innermost first"
	c := thisContext sender.
	n := 0.
	[c == nil or: [n = 6]] whileFalse: [
		Transcript show: '  in ' , c printString; cr.
		c := c sender.
		n := n + 1].
	^self primitiveHalt!
halt
	^self error: 'halt'!
primitiveHalt
	"Stop the machine."
	<primitive: 114>!
doesNotUnderstand: aMessage
	^self error: self printString , ' does not understand #' , aMessage selector!
mustBeBoolean
	^self error: self printString , ' is not true or false'!
primitiveFailed
	^self error: 'a primitive has failed'!
indexError: index
	^self error: 'index ' , index printString , ' is out of bounds'!
subclassResponsibility
	^self error: 'a subclass should have overridden this method'! !

!UndefinedObject methodsFor: 'testing'!
isNil
	^true!
notNil
	^false!
ifNil: aBlock
	^aBlock value!
ifNotNil: aBlock
	^nil! !

!UndefinedObject methodsFor: 'printing'!
printString
	^'nil'! !

!Boolean methodsFor: 'logical operations'!
xor: aBoolean
	^(self == aBoolean) not!
eqv: aBoolean
	^self == aBoolean! !

!True methodsFor: 'controlling'!
ifTrue: trueBlock
	^trueBlock value!
ifFalse: falseBlock
	^nil!
ifTrue: trueBlock ifFalse: falseBlock
	^trueBlock value!
ifFalse: falseBlock ifTrue: trueBlock
	^trueBlock value!
and: aBlock
	^aBlock value!
or: aBlock
	^true! !

!True methodsFor: 'logical operations'!
& aBoolean
	^aBoolean!
| aBoolean
	^true!
not
	^false! !

!True methodsFor: 'printing'!
printString
	^'true'! !

!False methodsFor: 'controlling'!
ifTrue: trueBlock
	^nil!
ifFalse: falseBlock
	^falseBlock value!
ifTrue: trueBlock ifFalse: falseBlock
	^falseBlock value!
ifFalse: falseBlock ifTrue: trueBlock
	^falseBlock value!
and: aBlock
	^false!
or: aBlock
	^aBlock value! !

!False methodsFor: 'logical operations'!
& aBoolean
	^false!
| aBoolean
	^aBoolean!
not
	^true! !

!False methodsFor: 'printing'!
printString
	^'false'! !

!Object methodsFor: 'copying'!
shallowCopy
	"A new object of the receiver's class, with the same fields, and the
	same indexed ones if it has them: not copies of them."
	| c n |
	n := self class isVariable ifTrue: [self basicSize] ifFalse: [0].
	c := self class isVariable ifTrue: [self class basicNew: n] ifFalse: [self class basicNew].
	1 to: self class instSize do: [:i | c instVarAt: i put: (self instVarAt: i)].
	1 to: n do: [:i | c basicAt: i put: (self basicAt: i)].
	^c!
copy
	^self shallowCopy! !

!UndefinedObject methodsFor: 'copying'!
shallowCopy
	"There is one nil."
	^self! !

!Boolean methodsFor: 'copying'!
shallowCopy
	^self! !
