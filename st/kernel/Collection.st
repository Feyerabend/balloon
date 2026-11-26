"Collections: arrays, strings, symbols, sets, dictionaries, associations."!

Object subclass: #Collection
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Abstract'!

Collection subclass: #SequenceableCollection
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Abstract'!

SequenceableCollection subclass: #ArrayedCollection
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Abstract'!

ArrayedCollection variableSubclass: #Array
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Arrayed'!

ArrayedCollection variableByteSubclass: #String
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Text'!

String variableByteSubclass: #Symbol
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Text'!

SequenceableCollection subclass: #OrderedCollection
	instanceVariableNames: 'array tally'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Sequenceable'!

Collection variableSubclass: #Set
	instanceVariableNames: 'tally'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Unordered'!

Set variableSubclass: #Dictionary
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Unordered'!

Dictionary variableSubclass: #MethodDictionary
	instanceVariableNames: 'values'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-Methods'!

Dictionary variableSubclass: #SystemDictionary
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Kernel-System'!

Magnitude subclass: #LookupKey
	instanceVariableNames: 'key'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Support'!

LookupKey subclass: #Association
	instanceVariableNames: 'value'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Support'!

!Collection methodsFor: 'enumerating'!
do: aBlock
	^self subclassResponsibility!
inject: thisValue into: binaryBlock
	| result |
	result := thisValue.
	self do: [:each | result := binaryBlock value: result value: each].
	^result!
detect: aBlock
	^self detect: aBlock ifNone: [self error: 'no element is suitable']!
detect: aBlock ifNone: exceptionBlock
	self do: [:each | (aBlock value: each) ifTrue: [^each]].
	^exceptionBlock value!
do: aBlock separatedBy: separatorBlock
	| first |
	first := true.
	self do: [:each |
		first ifFalse: [separatorBlock value].
		first := false.
		aBlock value: each]! !

!Collection methodsFor: 'converting'!
asOrderedCollection
	| result |
	result := OrderedCollection new.
	self do: [:each | result add: each].
	^result!
asArray
	| result i |
	result := Array new: self size.
	i := 0.
	self do: [:each | i := i + 1. result at: i put: each].
	^result! !

!Collection methodsFor: 'sorting'!
asSortedArray
	"The elements, in order by <=, sorted by insertion."
	| a j x |
	a := self asArray.
	2 to: a size do: [:i |
		x := a at: i.
		j := i - 1.
		[j >= 1 and: [(x <= (a at: j)) and: [(x = (a at: j)) not]]] whileTrue: [
			a at: j + 1 put: (a at: j).
			j := j - 1].
		a at: j + 1 put: x].
	^a! !

!Collection methodsFor: 'testing'!
isEmpty
	^self size = 0!
notEmpty
	^self size > 0!
includes: anObject
	self do: [:each | anObject = each ifTrue: [^true]].
	^false!
occurrencesOf: anObject
	| n |
	n := 0.
	self do: [:each | anObject = each ifTrue: [n := n + 1]].
	^n! !

!Collection methodsFor: 'accessing'!
size
	| n |
	n := 0.
	self do: [:each | n := n + 1].
	^n! !

!Collection methodsFor: 'printing'!
printString
	| s |
	s := self class name , ' ('.
	self do: [:each | s := s , each printString , ' '].
	^s , ')'! !

!SequenceableCollection methodsFor: 'accessing'!
first
	^self at: 1!
last
	^self at: self size!
indexOf: anObject
	1 to: self size do: [:i | (self at: i) = anObject ifTrue: [^i]].
	^0! !

!SequenceableCollection methodsFor: 'comparing'!
= aCollection
	self class == aCollection class ifFalse: [^false].
	self size = aCollection size ifFalse: [^false].
	1 to: self size do: [:i | (self at: i) = (aCollection at: i) ifFalse: [^false]].
	^true!
hash
	^self size! !

!SequenceableCollection methodsFor: 'enumerating'!
do: aBlock
	1 to: self size do: [:i | aBlock value: (self at: i)]!
reverseDo: aBlock
	self size to: 1 by: -1 do: [:i | aBlock value: (self at: i)]!
keysAndValuesDo: aBlock
	1 to: self size do: [:i | aBlock value: i value: (self at: i)]!
doWithIndex: aBlock
	1 to: self size do: [:i | aBlock value: (self at: i) value: i]!
collect: aBlock
	| result |
	result := self species new: self size.
	1 to: self size do: [:i | result at: i put: (aBlock value: (self at: i))].
	^result!
select: aBlock
	| n result j |
	n := 0.
	self do: [:each | (aBlock value: each) ifTrue: [n := n + 1]].
	result := self species new: n.
	j := 0.
	self do: [:each | (aBlock value: each) ifTrue: [j := j + 1. result at: j put: each]].
	^result!
reject: aBlock
	^self select: [:each | (aBlock value: each) not]!
with: aCollection collect: aBlock
	| result |
	result := self species new: self size.
	1 to: self size do: [:i |
		result at: i put: (aBlock value: (self at: i) value: (aCollection at: i))].
	^result! !

!SequenceableCollection methodsFor: 'copying'!
, aCollection
	| result n |
	n := self size.
	result := self species new: n + aCollection size.
	1 to: n do: [:i | result at: i put: (self at: i)].
	1 to: aCollection size do: [:i | result at: n + i put: (aCollection at: i)].
	^result!
copyFrom: start to: stop
	| result |
	result := self species new: stop - start + 1.
	start to: stop do: [:i | result at: i - start + 1 put: (self at: i)].
	^result!
copyWith: anObject
	| result |
	result := self species new: self size + 1.
	1 to: self size do: [:i | result at: i put: (self at: i)].
	result at: result size put: anObject.
	^result!
reversed
	| result n |
	n := self size.
	result := self species new: n.
	1 to: n do: [:i | result at: i put: (self at: n + 1 - i)].
	^result!
copy
	^self copyFrom: 1 to: self size! !

!SequenceableCollection methodsFor: 'private'!
species
	^self class! !

!ArrayedCollection class methodsFor: 'instance creation'!
new
	^self new: 0!
with: anObject
	^(self new: 1) at: 1 put: anObject; yourself!
with: firstObject with: secondObject
	^(self new: 2) at: 1 put: firstObject; at: 2 put: secondObject; yourself!
with: firstObject with: secondObject with: thirdObject
	^(self new: 3) at: 1 put: firstObject; at: 2 put: secondObject; at: 3 put: thirdObject; yourself!
with: firstObject with: secondObject with: thirdObject with: fourthObject
	^(self new: 4) at: 1 put: firstObject; at: 2 put: secondObject; at: 3 put: thirdObject;
		at: 4 put: fourthObject; yourself! !

!ArrayedCollection methodsFor: 'accessing'!
size
	<primitive: 62>
	^0! !

!Array methodsFor: 'testing'!
isArray
	^true! !

!Array methodsFor: 'printing'!
printString
	| s |
	s := '('.
	self do: [:each | s := s , each printString , ' '].
	^s , ')'! !

!String methodsFor: 'accessing'!
at: index
	<primitive: 63>
	^self indexError: index!
at: index put: aCharacter
	<primitive: 64>
	aCharacter isCharacter ifFalse: [^self error: 'Strings hold only Characters'].
	^self indexError: index! !

!String methodsFor: 'comparing'!
= aString
	aString isString ifFalse: [^false].
	self size = aString size ifFalse: [^false].
	1 to: self size do: [:i | (self at: i) == (aString at: i) ifFalse: [^false]].
	^true!
< aString
	| n |
	n := self size min: aString size.
	1 to: n do: [:i |
		(self at: i) value = (aString at: i) value ifFalse: [
			^(self at: i) value < (aString at: i) value]].
	^self size < aString size!
hash
	^self stringHash!
stringHash
	"The hash of the characters, which Symbols keep too (their hash is
	their identity's). tools/stc.py computes the same, to place the
	symbols of the first image in SymbolTable."
	| h |
	h := self size.
	1 to: (self size min: 8) do: [:i | h := (h bitAnd: 16r7FFFFF) * 31 + (self at: i) value].
	^h!
sameCharactersAs: aString
	self size = aString size ifFalse: [^false].
	1 to: self size do: [:i | (self at: i) == (aString at: i) ifFalse: [^false]].
	^true! !

!String methodsFor: 'comparing'!
<= aString
	^(aString < self) not!
> aString
	^aString < self!
>= aString
	^(self < aString) not! !

!String methodsFor: 'testing'!
isString
	^true! !

!String methodsFor: 'converting'!
substrings
	"The words of the receiver, separated by spaces, tabs and line ends."
	| words word |
	words := OrderedCollection new.
	word := ''.
	self do: [:c |
		c isSeparator
			ifTrue: [word isEmpty ifFalse: [words add: word. word := '']]
			ifFalse: [word := word , (String with: c)]].
	word isEmpty ifFalse: [words add: word].
	^words asArray!
asString
	^self!
asSymbol
	^Symbol intern: self!
asUppercase
	^self collect: [:c | c asUppercase]!
asLowercase
	^self collect: [:c | c asLowercase]! !

!String methodsFor: 'printing'!
printString
	| s |
	s := ''''.
	self do: [:c |
		s := s , (String with: c).
		c == $' ifTrue: [s := s , '''']].
	^s , ''''!
displayString
	^self! !

!Symbol class methodsFor: 'instance creation'!
intern: aString
	"The Symbol with the characters of aString, made if there is none.
	SymbolTable is an Array of Symbols, placed by their stringHash."
	| size index probe sym |
	size := SymbolTable size.
	index := aString stringHash \\ size + 1.
	[(probe := SymbolTable at: index) == nil] whileFalse: [
		(probe sameCharactersAs: aString) ifTrue: [^probe].
		index := index \\ size + 1].
	sym := self new: aString size.
	1 to: aString size do: [:i | sym basicAt: i put: (aString at: i) value].
	SymbolTable at: index put: sym.
	self growTableIfFull.
	^sym! !

!Symbol class methodsFor: 'private'!
growTableIfFull
	| n bigger index |
	n := 0.
	SymbolTable do: [:each | each == nil ifFalse: [n := n + 1]].
	n * 2 > SymbolTable size ifFalse: [^self].
	bigger := Array new: SymbolTable size * 2.
	SymbolTable do: [:each |
		each == nil ifFalse: [
			index := each stringHash \\ bigger size + 1.
			[(bigger at: index) == nil] whileFalse: [index := index \\ bigger size + 1].
			bigger at: index put: each]].
	SymbolTable := bigger! !

!Symbol methodsFor: 'comparing'!
= anObject
	^self == anObject!
hash
	^self identityHash! !

!Symbol methodsFor: 'testing'!
isSymbol
	^true!
numArgs
	| n |
	(self at: 1) isLetter ifFalse: [^1].
	n := 0.
	self do: [:c | c == $: ifTrue: [n := n + 1]].
	^n! !

!Symbol methodsFor: 'converting'!
asString
	| s |
	s := String new: self size.
	1 to: self size do: [:i | s at: i put: (self at: i)].
	^s!
asSymbol
	^self! !

!Symbol methodsFor: 'accessing'!
at: index put: aCharacter
	^self error: 'Symbols cannot be changed'! !

!Symbol methodsFor: 'printing'!
printString
	^'#' , self asString!
displayString
	^self asString! !

!Symbol methodsFor: 'private'!
species
	^String! !

!OrderedCollection class methodsFor: 'instance creation'!
new
	^self new: 8!
with: anObject
	^self new add: anObject; yourself!
new: anInteger
	^self basicNew setArray: (Array new: anInteger)! !

!OrderedCollection methodsFor: 'accessing'!
size
	^tally!
at: index
	(index < 1 or: [index > tally]) ifTrue: [^self indexError: index].
	^array at: index!
at: index put: anObject
	(index < 1 or: [index > tally]) ifTrue: [^self indexError: index].
	^array at: index put: anObject! !

!OrderedCollection methodsFor: 'adding'!
add: anObject
	^self addLast: anObject!
addLast: anObject
	tally = array size ifTrue: [self grow].
	tally := tally + 1.
	^array at: tally put: anObject!
addFirst: anObject
	tally = array size ifTrue: [self grow].
	tally to: 1 by: -1 do: [:i | array at: i + 1 put: (array at: i)].
	tally := tally + 1.
	^array at: 1 put: anObject!
addAll: aCollection
	aCollection do: [:each | self addLast: each].
	^aCollection! !

!OrderedCollection methodsFor: 'removing'!
removeFirst
	| first |
	tally = 0 ifTrue: [^self error: 'this collection is empty'].
	first := array at: 1.
	1 to: tally - 1 do: [:i | array at: i put: (array at: i + 1)].
	array at: tally put: nil.
	tally := tally - 1.
	^first!
removeLast
	| last |
	tally = 0 ifTrue: [^self error: 'this collection is empty'].
	last := array at: tally.
	array at: tally put: nil.
	tally := tally - 1.
	^last! !

!OrderedCollection methodsFor: 'converting'!
asArray
	^array copyFrom: 1 to: tally! !

!OrderedCollection methodsFor: 'private'!
setArray: anArray
	array := anArray.
	tally := 0!
grow
	| bigger |
	bigger := Array new: array size * 2 + 1.
	1 to: tally do: [:i | bigger at: i put: (array at: i)].
	array := bigger!
species
	^Array! !

!Set class methodsFor: 'instance creation'!
new
	^self new: 8!
new: anInteger
	^(self basicNew: anInteger) setTally! !

!Set methodsFor: 'accessing'!
size
	^tally! !

!Set methodsFor: 'enumerating'!
do: aBlock
	| each |
	1 to: self basicSize do: [:i |
		each := self basicAt: i.
		each == nil ifFalse: [aBlock value: each]]! !

!Set methodsFor: 'adding'!
add: anObject
	| index |
	index := self findIndex: anObject.
	(self basicAt: index) == nil ifTrue: [
		self basicAt: index put: anObject.
		tally := tally + 1.
		self growIfFull].
	^anObject! !

!Set methodsFor: 'testing'!
includes: anObject
	^(self basicAt: (self findIndex: anObject)) notNil! !

!Set methodsFor: 'private'!
setTally
	tally := 0!
keyOf: anElement
	^anElement!
findIndex: key
	| size index probe |
	size := self basicSize.
	index := key hash \\ size + 1.
	[(probe := self basicAt: index) == nil or: [(self keyOf: probe) = key]]
		whileFalse: [index := index \\ size + 1].
	^index!
growIfFull
	| bigger |
	tally * 2 > self basicSize ifFalse: [^self].
	bigger := self species new: self basicSize * 2.
	self do: [:each | bigger add: each].
	"every reference to the receiver now refers to the bigger copy"
	self become: bigger!
species
	^self class! !

!Dictionary methodsFor: 'accessing'!
at: key
	^self at: key ifAbsent: [self error: 'key not found: ' , key printString]!
at: key ifAbsent: aBlock
	| assoc |
	assoc := self basicAt: (self findIndex: key).
	assoc == nil ifTrue: [^aBlock value].
	^assoc value!
at: key put: anObject
	| index assoc |
	index := self findIndex: key.
	assoc := self basicAt: index.
	assoc == nil
		ifTrue: [
			self basicAt: index put: (Association key: key value: anObject).
			tally := tally + 1.
			self growIfFull]
		ifFalse: [assoc value: anObject].
	^anObject!
associationAt: key
	^self basicAt: (self findIndex: key)!
keys
	| result i |
	result := Array new: tally.
	i := 0.
	self associationsDo: [:a | i := i + 1. result at: i put: a key].
	^result! !

!Dictionary methodsFor: 'removing'!
removeKey: key
	"Remove the key's Association, if there is one, and put the ones
	after it, up to the next empty slot, where findIndex: will look."
	| index assoc size |
	index := self findIndex: key.
	(self basicAt: index) == nil ifTrue: [^nil].
	self basicAt: index put: nil.
	tally := tally - 1.
	size := self basicSize.
	index := index \\ size + 1.
	[(assoc := self basicAt: index) == nil] whileFalse: [
		self basicAt: index put: nil.
		tally := tally - 1.
		self add: assoc.
		index := index \\ size + 1].
	^key! !

!Dictionary methodsFor: 'testing'!
includesKey: key
	^(self basicAt: (self findIndex: key)) notNil!
includes: anObject
	self do: [:each | anObject = each ifTrue: [^true]].
	^false! !

!Dictionary methodsFor: 'enumerating'!
associationsDo: aBlock
	super do: aBlock!
do: aBlock
	self associationsDo: [:a | aBlock value: a value]!
keysDo: aBlock
	self associationsDo: [:a | aBlock value: a key]! !

!Dictionary methodsFor: 'adding'!
add: anAssociation
	| index |
	index := self findIndex: anAssociation key.
	(self basicAt: index) == nil ifTrue: [tally := tally + 1].
	self basicAt: index put: anAssociation.
	self growIfFull.
	^anAssociation! !

!Dictionary methodsFor: 'private'!
keyOf: anAssociation
	^anAssociation key!
growIfFull
	| bigger |
	tally * 2 > self basicSize ifFalse: [^self].
	bigger := self species new: self basicSize * 2.
	self associationsDo: [:a | bigger add: a].
	self become: bigger! !

!MethodDictionary methodsFor: 'accessing'!
at: selector ifAbsent: aBlock
	| index |
	index := self findIndex: selector.
	(self basicAt: index) == nil ifTrue: [^aBlock value].
	^values at: index!
keys
	| result i |
	result := Array new: tally.
	i := 0.
	1 to: self basicSize do: [:k |
		(self basicAt: k) == nil ifFalse: [i := i + 1. result at: i put: (self basicAt: k)]].
	^result! !

!MethodDictionary class methodsFor: 'instance creation'!
new: anInteger
	^(self basicNew: anInteger) setValues: (Array new: anInteger)! !

!MethodDictionary methodsFor: 'adding'!
at: selector put: aCompiledMethod
	| index |
	index := self findIndex: selector.
	(self basicAt: index) == nil
		ifTrue: [
			self basicAt: index put: selector.
			values at: index put: aCompiledMethod.
			tally := tally + 1.
			self growIfFull]
		ifFalse: [values at: index put: aCompiledMethod].
	^aCompiledMethod! !

!MethodDictionary methodsFor: 'removing'!
removeKey: selector
	"Made again without selector, and become the receiver."
	| smaller |
	(self includesKey: selector) ifFalse: [^nil].
	smaller := self species new: self basicSize.
	self keysAndValuesDo: [:sel :m | sel == selector ifFalse: [smaller at: sel put: m]].
	self become: smaller.
	^selector! !

!MethodDictionary methodsFor: 'enumerating'!
keysAndValuesDo: aBlock
	1 to: self basicSize do: [:i |
		(self basicAt: i) == nil ifFalse: [aBlock value: (self basicAt: i) value: (values at: i)]]! !

!MethodDictionary methodsFor: 'testing'!
includesKey: selector
	^(self basicAt: (self findIndex: selector)) notNil! !

!MethodDictionary methodsFor: 'private'!
keyOf: aSymbol
	^aSymbol!
setValues: anArray
	tally := 0.
	values := anArray!
growIfFull
	| bigger |
	tally * 2 > self basicSize ifFalse: [^self].
	bigger := self species new: self basicSize * 2.
	self keysAndValuesDo: [:selector :method | bigger at: selector put: method].
	self become: bigger! !

!SystemDictionary methodsFor: 'snapshots'!
snapshot
	"Save the whole machine, as it is now: its objects, its windows, the
	methods that are running. Answer false here, and true when the
	snapshot is resumed (the machine has started again from it), or nil
	if the host keeps no snapshots."
	| resumed |
	resumed := self primitiveSnapshot.
	resumed == true ifTrue: [self resumed].
	^resumed!
primitiveSnapshot
	<primitive: 97>
	^nil!
resumed
	"The machine has started again from a snapshot."
	System startProcesses.
	Transcript show: 'Balloon: the saved image is back'; cr.
	ScheduledControllers == nil ifFalse: [ScheduledControllers resumeOnScreen]!
forgetSnapshot
	"Have the host forget the snapshot it keeps: the next start is afresh."
	<primitive: 139>
	^nil! !

!SystemDictionary methodsFor: 'printing'!
printString
	^'Smalltalk'! !

!LookupKey methodsFor: 'accessing'!
key
	^key!
key: anObject
	key := anObject! !

!LookupKey methodsFor: 'comparing'!
< aLookupKey
	^key < aLookupKey key!
= aLookupKey
	^(aLookupKey isKindOf: LookupKey) and: [key = aLookupKey key]!
hash
	^key hash! !

!Association class methodsFor: 'instance creation'!
key: aKey value: aValue
	^self new key: aKey value: aValue! !

!Association methodsFor: 'accessing'!
value
	^value!
value: anObject
	value := anObject!
key: aKey value: aValue
	key := aKey.
	value := aValue! !

!Association methodsFor: 'printing'!
printString
	^key printString , '->' , value printString! !
