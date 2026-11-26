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

Object subclass: #ClassOrganizer
	instanceVariableNames: 'sources protocols'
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

!Behavior methodsFor: 'methods'!
compiledMethodAt: aSymbol
	^methodDict at: aSymbol ifAbsent: [nil]!
addSelector: aSymbol withMethod: aCompiledMethod
	methodDict at: aSymbol put: aCompiledMethod.
	self flushCache!
compile: source
	^self compile: source classified: nil!
compile: source classified: protocol
	"Compile source, a method, install it and keep its source, in protocol
	(or the one it was in, if nil). Answer its selector."
	| compiler method |
	compiler := Compiler new.
	method := compiler compile: source in: self.
	self addSelector: compiler selector withMethod: method.
	self sources at: compiler selector put: source.
	protocol == nil ifFalse: [self organization classify: compiler selector under: protocol].
	^compiler selector!
sourceCodeAt: aSymbol
	^self sources at: aSymbol ifAbsent: [nil]!
sources
	"Until there is a sources file, each class keeps its methods' source
	in a Dictionary, in the slot the book gives to its organization."
	^self subclassResponsibility!
flushCache
	<primitive: 89>! !

!Behavior methodsFor: 'variables'!
allInstVarNames
	^self subclassResponsibility!
classVariableAssociationAt: aString
	^self subclassResponsibility! !

!ClassDescription methodsFor: 'variables'!
allInstVarNames
	superclass == nil ifTrue: [^instanceVariables].
	^superclass allInstVarNames , instanceVariables!
sources
	^self organization sources!
organization
	"The source and the protocol of each method, in a ClassOrganizer."
	organization == nil ifTrue: [organization := ClassOrganizer new].
	^organization! !

!ClassOrganizer methodsFor: 'accessing'!
sources
	sources == nil ifTrue: [sources := Dictionary new].
	^sources!
protocols
	protocols == nil ifTrue: [protocols := Dictionary new].
	^protocols!
protocolOf: aSymbol
	^self protocols at: aSymbol ifAbsent: [#'as yet unclassified']!
classify: aSymbol under: aProtocol
	self protocols at: aSymbol put: aProtocol asSymbol!
protocolNames
	"The protocols, sorted."
	| names |
	names := OrderedCollection new.
	self sources keysDo: [:sel | | p |
		p := self protocolOf: sel.
		(names includes: p) ifFalse: [names add: p]].
	^names asSortedArray!
selectorsIn: aProtocol
	| sels |
	sels := OrderedCollection new.
	self sources keysDo: [:sel | (self protocolOf: sel) = aProtocol ifTrue: [sels add: sel]].
	^sels asSortedArray! !

!Class methodsFor: 'variables'!
classVariableAssociationAt: aString
	| c assoc |
	c := self.
	[c == nil] whileFalse: [
		c classPool == nil ifFalse: [
			assoc := c classPool associationAt: aString asSymbol.
			assoc == nil ifFalse: [^assoc]].
		c := c superclass].
	^nil!
theNonMetaClass
	^self!
isMeta
	^false! !

!Metaclass methodsFor: 'variables'!
classVariableAssociationAt: aString
	^thisClass classVariableAssociationAt: aString!
theNonMetaClass
	^thisClass!
isMeta
	^true! !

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
