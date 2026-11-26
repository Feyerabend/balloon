"Classes and metaclasses. The fields of Behavior, ClassDescription, Class
and Metaclass are laid out as vm/interp.h expects: superclass, methodDict,
format, instanceVariables, organization, then name (or thisClass)."!

Object subclass: #Behavior
	instanceVariableNames: 'superclass methodDict format'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Classes'!

Behavior subclass: #ClassDescription
	instanceVariableNames: 'instanceVariables organization'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Classes'!

ClassDescription subclass: #Class
	instanceVariableNames: 'name classPool sharedPools'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Classes'!

ClassDescription subclass: #Metaclass
	instanceVariableNames: 'thisClass'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Classes'!

!Behavior methodsFor: 'instance creation'!
new
	<primitive: 70>
	^self isVariable
		ifTrue: [self new: 0]
		ifFalse: [self error: 'cannot make an instance of ' , self printString]!
new: anInteger
	<primitive: 71>
	^self error: 'cannot make an instance of ' , self printString , ' of size ' , anInteger printString!
basicNew
	<primitive: 70>
	^self primitiveFailed!
basicNew: anInteger
	<primitive: 71>
	^self primitiveFailed! !

!Behavior methodsFor: 'accessing'!
superclass
	^superclass!
methodDictionary
	^methodDict!
format
	^format!
instSize
	^format bitAnd: 4095!
isVariable
	^((format bitShift: -12) bitAnd: 1) = 1!
selectors
	^methodDict keys! !

!Behavior methodsFor: 'testing'!
includesSelector: aSymbol
	^methodDict includesKey: aSymbol!
canUnderstand: aSymbol
	| c |
	c := self.
	[c == nil] whileFalse: [
		(c includesSelector: aSymbol) ifTrue: [^true].
		c := c superclass].
	^false!
inheritsFrom: aClass
	| c |
	c := superclass.
	[c == nil] whileFalse: [
		c == aClass ifTrue: [^true].
		c := c superclass].
	^false! !

!Behavior methodsFor: 'printing'!
printString
	^self name! !

!Class methodsFor: 'accessing'!
name
	^name!
classPool
	^classPool! !

!Metaclass methodsFor: 'accessing'!
name
	^thisClass name , ' class'!
thisClass
	^thisClass!
soleInstance
	^thisClass! !
