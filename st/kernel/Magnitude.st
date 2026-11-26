"Magnitudes: numbers, characters, points."!

Object subclass: #Magnitude
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Magnitudes'!

Magnitude subclass: #Character
	instanceVariableNames: 'value'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Collections-Text'!

Magnitude subclass: #Number
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Numbers'!

Number subclass: #Integer
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Numbers'!

Integer subclass: #SmallInteger
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Numbers'!

Object subclass: #Point
	instanceVariableNames: 'x y'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Graphics-Primitives'!

!Magnitude methodsFor: 'comparing'!
< aMagnitude
	^self subclassResponsibility!
> aMagnitude
	^aMagnitude < self!
<= aMagnitude
	^(aMagnitude < self) not!
>= aMagnitude
	^(self < aMagnitude) not!
between: min and: max
	^self >= min and: [self <= max]!
max: aMagnitude
	^self > aMagnitude ifTrue: [self] ifFalse: [aMagnitude]!
min: aMagnitude
	^self < aMagnitude ifTrue: [self] ifFalse: [aMagnitude]! !

!Number methodsFor: 'testing'!
isNumber
	^true!
isZero
	^self = 0!
negative
	^self < 0!
positive
	^self >= 0!
even
	^self \\ 2 = 0!
odd
	^(self \\ 2 = 0) not!
sign
	self > 0 ifTrue: [^1].
	self < 0 ifTrue: [^-1].
	^0! !

!Number methodsFor: 'arithmetic'!
negated
	^0 - self!
abs
	^self < 0 ifTrue: [self negated] ifFalse: [self]!
squared
	^self * self!
rem: aNumber
	^self - ((self quo: aNumber) * aNumber)! !

!Number methodsFor: 'intervals'!
to: stop do: aBlock
	| i |
	i := self.
	[i <= stop] whileTrue: [
		aBlock value: i.
		i := i + 1]!
to: stop by: step do: aBlock
	| i |
	i := self.
	step > 0
		ifTrue: [[i <= stop] whileTrue: [aBlock value: i. i := i + step]]
		ifFalse: [[i >= stop] whileTrue: [aBlock value: i. i := i + step]]!
timesRepeat: aBlock
	| i |
	i := 1.
	[i <= self] whileTrue: [
		aBlock value.
		i := i + 1]! !

!Number methodsFor: 'converting'!
@ y
	^Point x: self y: y! !

!Number methodsFor: 'private'!
arithmeticFailed: selector with: aNumber
	aNumber isNumber ifFalse: [
		^self error: aNumber printString , ' is not a number, for #' , selector].
	(selector = #/ and: [aNumber = 0]) ifTrue: [^self error: 'division by zero'].
	^self error: self printString , ' ' , selector , ' ' , aNumber printString ,
		' needs LargeIntegers or Fractions, which are not here yet'! !

!Integer methodsFor: 'testing'!
isInteger
	^true! !

!Integer methodsFor: 'arithmetic'!
factorial
	self < 0 ifTrue: [^self error: 'factorial of a negative number'].
	self = 0 ifTrue: [^1].
	^self * (self - 1) factorial!
gcd: anInteger
	| a b t |
	a := self abs.
	b := anInteger abs.
	[b = 0] whileFalse: [
		t := a \\ b.
		a := b.
		b := t].
	^a!
lcm: anInteger
	^(self // (self gcd: anInteger)) * anInteger! !

!Integer methodsFor: 'printing'!
printString
	^self printString: 10!
printString: base
	"Negative numbers are taken apart without negating them first: the
	smallest SmallInteger has no positive SmallInteger to become."
	| digit |
	digit := String with: (Character digitValue: (self rem: base) abs).
	(self < base and: [self > base negated]) ifTrue: [
		^self < 0 ifTrue: ['-' , digit] ifFalse: [digit]].
	^((self quo: base) printString: base) , digit! !

!Integer methodsFor: 'comparing'!
hash
	^self! !

!SmallInteger methodsFor: 'arithmetic'!
+ aNumber
	<primitive: 1>
	^self arithmeticFailed: #+ with: aNumber!
- aNumber
	<primitive: 2>
	^self arithmeticFailed: #- with: aNumber!
* aNumber
	<primitive: 9>
	^self arithmeticFailed: #* with: aNumber!
/ aNumber
	<primitive: 10>
	^self arithmeticFailed: #/ with: aNumber!
\\ aNumber
	<primitive: 11>
	^self arithmeticFailed: #\\ with: aNumber!
// aNumber
	<primitive: 12>
	^self arithmeticFailed: #// with: aNumber!
quo: aNumber
	<primitive: 13>
	^self arithmeticFailed: #quo: with: aNumber! !

!SmallInteger methodsFor: 'comparing'!
< aNumber
	<primitive: 3>
	^self arithmeticFailed: #< with: aNumber!
> aNumber
	<primitive: 4>
	^self arithmeticFailed: #> with: aNumber!
<= aNumber
	<primitive: 5>
	^self arithmeticFailed: #<= with: aNumber!
>= aNumber
	<primitive: 6>
	^self arithmeticFailed: #>= with: aNumber!
= aNumber
	<primitive: 7>
	^false!
~= aNumber
	<primitive: 8>
	^true! !

!SmallInteger methodsFor: 'bit manipulation'!
bitAnd: anInteger
	<primitive: 14>
	^self arithmeticFailed: #bitAnd: with: anInteger!
bitOr: anInteger
	<primitive: 15>
	^self arithmeticFailed: #bitOr: with: anInteger!
bitXor: anInteger
	<primitive: 16>
	^self arithmeticFailed: #bitXor: with: anInteger!
bitShift: anInteger
	<primitive: 17>
	^self arithmeticFailed: #bitShift: with: anInteger! !

!Character class methodsFor: 'instance creation'!
value: anInteger
	^CharacterTable at: anInteger + 1!
digitValue: anInteger
	^'0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ' at: anInteger + 1!
cr
	^self value: 13!
lf
	^self value: 10!
tab
	^self value: 9!
space
	^self value: 32! !

!Character methodsFor: 'accessing'!
value
	^value!
asInteger
	^value!
asCharacter
	^self!
digitValue
	value <= 57 ifTrue: [^value - 48].
	^value - 55! !

!Character methodsFor: 'comparing'!
< aCharacter
	^value < aCharacter asInteger!
= aCharacter
	^self == aCharacter!
hash
	^value! !

!Character methodsFor: 'testing'!
isCharacter
	^true!
isVowel
	^'aeiouAEIOU' includes: self!
isLetter
	^self isUppercase or: [self isLowercase]!
isDigit
	^value >= 48 and: [value <= 57]!
isUppercase
	^value >= 65 and: [value <= 90]!
isLowercase
	^value >= 97 and: [value <= 122]!
isSeparator
	^value = 32 or: [value = 9 or: [value = 10 or: [value = 13]]]! !

!Character methodsFor: 'converting'!
asUppercase
	^self isLowercase ifTrue: [Character value: value - 32] ifFalse: [self]!
asLowercase
	^self isUppercase ifTrue: [Character value: value + 32] ifFalse: [self]!
asString
	^String with: self!
asSymbol
	^self asString asSymbol! !

!Character methodsFor: 'printing'!
printString
	^'$' , (String with: self)! !

!Point class methodsFor: 'instance creation'!
x: xValue y: yValue
	^self new setX: xValue y: yValue! !

!Point methodsFor: 'accessing'!
x
	^x!
y
	^y! !

!Point methodsFor: 'arithmetic'!
+ arg
	arg isNumber ifTrue: [^(x + arg) @ (y + arg)].
	^(x + arg x) @ (y + arg y)!
- arg
	arg isNumber ifTrue: [^(x - arg) @ (y - arg)].
	^(x - arg x) @ (y - arg y)!
* arg
	arg isNumber ifTrue: [^(x * arg) @ (y * arg)].
	^(x * arg x) @ (y * arg y)! !

!Point methodsFor: 'comparing'!
= aPoint
	(aPoint isKindOf: Point) ifFalse: [^false].
	^x = aPoint x and: [y = aPoint y]!
hash
	^(x hash bitShift: 8) bitXor: y hash! !

!Point methodsFor: 'printing'!
printString
	^x printString , '@' , y printString! !

!Point methodsFor: 'private'!
setX: xValue y: yValue
	x := xValue.
	y := yValue! !
