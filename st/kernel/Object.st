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
	"Report the error and stop the machine. (The debugger comes in M5.)"
	Transcript show: 'Error: ' , aString; cr.
	^self halt!
halt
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
