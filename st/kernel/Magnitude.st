"Magnitudes: numbers, characters, points. Integers beyond SmallInteger
are LargePositiveIntegers and LargeNegativeIntegers: bytes of magnitude,
least significant first. Their arithmetic is in Smalltalk, in Integer,
which the SmallInteger methods fall back on when a primitive fails.

Numbers of different kinds meet as the Blue Book has them meet: each kind
has a generality (SmallInteger 20, LargeInteger 40, Fraction 60, Float
80), and an operation that fails on a number of another kind is tried
again with the less general one coerced to the kind of the other
(retry:coercing:). Fractions and Floats are in Numbers.st."!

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

Integer variableByteSubclass: #LargePositiveInteger
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Numbers'!

LargePositiveInteger variableByteSubclass: #LargeNegativeInteger
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Numbers'!

Magnitude subclass: #Time
	instanceVariableNames: 'seconds'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Numeric-Magnitudes'!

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
raisedTo: anInteger
	"By squaring: 2 raisedTo: 1000 takes ten multiplications, not a thousand."
	| result base n |
	anInteger isInteger ifFalse: [^self error: 'raisedTo: takes an Integer'].
	anInteger < 0 ifTrue: [^(self raisedTo: anInteger negated) reciprocal].
	result := 1.
	base := self.
	n := anInteger.
	[n > 0] whileTrue: [
		n odd ifTrue: [result := result * base].
		n := n // 2.
		n > 0 ifTrue: [base := base * base]].
	^result!
reciprocal
	^1 / self!
// aNumber
	"The quotient, rounded towards negative infinity."
	^(self / aNumber) floor!
\\ aNumber
	"The remainder of //: of the sign of aNumber."
	^self - (self // aNumber * aNumber)!
quo: aNumber
	"The quotient, truncated towards zero."
	^(self / aNumber) truncated!
rem: aNumber
	^self - ((self quo: aNumber) * aNumber)!
sqrt
	^self asFloat sqrt! !

!Number methodsFor: 'truncation and round off'!
truncated
	^self subclassResponsibility!
floor
	| t |
	t := self truncated.
	(self < 0 and: [t ~= self]) ifTrue: [^t - 1].
	^t!
ceiling
	| t |
	t := self truncated.
	(self > 0 and: [t ~= self]) ifTrue: [^t + 1].
	^t!
rounded
	"The nearest Integer; halves away from zero."
	^(self + (self < 0 ifTrue: [-1 / 2] ifFalse: [1 / 2])) truncated!
asInteger
	^self truncated! !

!Number methodsFor: 'coercing'!
generality
	"How far the receiver's kind is from SmallInteger's, for retry:coercing:."
	^self subclassResponsibility!
coerce: aNumber
	"aNumber, of a kind less general than the receiver's, as one of its kind."
	^self subclassResponsibility!
retry: selector coercing: aNumber
	"The operation selector, which failed on the receiver and aNumber for
	their being of different kinds, on the two of the same kind: the more
	general of the two."
	aNumber isNumber ifFalse: [
		selector == #= ifTrue: [^false].
		selector == #~= ifTrue: [^true].
		^self error: aNumber printString , ' is not a number, for #' , selector].
	self generality > aNumber generality
		ifTrue: [^self perform: selector with: (self coerce: aNumber)].
	self generality < aNumber generality
		ifTrue: [^(aNumber coerce: self) perform: selector with: aNumber].
	^self error: 'cannot ' , selector , ' ' , self printString , ' and ' , aNumber printString! !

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
	^self error: self printString , ' ' , selector , ' ' , aNumber printString ,
		' needs Integers'! !

!Integer methodsFor: 'testing'!
isInteger
	^true!
isRational
	^true! !

!Integer methodsFor: 'accessing'!
numerator
	^self!
denominator
	^1! !

!Integer methodsFor: 'truncation and round off'!
truncated
	^self!
floor
	^self!
ceiling
	^self!
rounded
	^self! !

!Integer methodsFor: 'coercing'!
coerce: aNumber
	^aNumber!
asFloat
	"The Float nearest the receiver."
	self negative ifTrue: [^self negated asFloat negated].
	^self asFloatTimesTwoPower: 0 sticky: false! !

!Integer methodsFor: 'arithmetic'!
integerSqrt
	"The largest Integer whose square is no more than the receiver, by
	Newton's method from above."
	| x y |
	self < 0 ifTrue: [^self error: 'the square root of a negative number'].
	self = 0 ifTrue: [^0].
	x := 1 bitShift: self highBit + 1 // 2.
	[y := x + (self // x) // 2. y >= x] whileFalse: [x := y].
	^x! !

!Integer methodsFor: 'private'!
highBit
	"The position of the highest bit of the magnitude that is 1, from 1;
	0 for 0."
	| len top bit |
	len := self digitLength.
	len = 0 ifTrue: [^0].
	top := self digitAt: len.
	bit := 0.
	[top > 0] whileTrue: [top := top bitShift: -1. bit := bit + 1].
	^len - 1 * 8 + bit!
exactFloat
	"The receiver, positive and of no more than 53 bits, as a Float: each
	step is exact."
	| f |
	f := 0.0.
	self digitLength to: 1 by: -1 do: [:i | f := f * 256.0 + (self digitAt: i)].
	^f!
asFloatTimesTwoPower: exponent sticky: sticky
	"The Float nearest the receiver, positive, times 2 to the exponent;
	sticky says whether something less than the receiver's last bit was
	left out of it. Rounded to the 53 bits a Float holds, halves to even."
	| bits shift top rest half |
	bits := self highBit.
	bits <= 53 ifTrue: [^self exactFloat timesTwoPower: exponent].
	shift := bits - 53.
	top := self bitShift: shift negated.
	rest := self - (top bitShift: shift).
	half := 1 bitShift: shift - 1.
	(rest > half or: [rest = half and: [sticky or: [top odd]]]) ifTrue: [top := top + 1].
	^top exactFloat timesTwoPower: exponent + shift! !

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

!SmallInteger methodsFor: 'coercing'!
generality
	^20!
asFloat
	<primitive: 40>
	^super asFloat! !

!SmallInteger methodsFor: 'arithmetic'!
+ aNumber
	<primitive: 1>
	^super + aNumber!
- aNumber
	<primitive: 2>
	^super - aNumber!
* aNumber
	<primitive: 9>
	^super * aNumber!
/ aNumber
	<primitive: 10>
	^super / aNumber!
\\ aNumber
	<primitive: 11>
	^super \\ aNumber!
// aNumber
	<primitive: 12>
	^super // aNumber!
quo: aNumber
	<primitive: 13>
	^super quo: aNumber!
rem: aNumber
	"Not Integer's long division: SmallIntegers take their digits apart with this."
	^self - ((self quo: aNumber) * aNumber)! !

!SmallInteger methodsFor: 'comparing'!
< aNumber
	<primitive: 3>
	^super < aNumber!
> aNumber
	<primitive: 4>
	^super > aNumber!
<= aNumber
	<primitive: 5>
	^super <= aNumber!
>= aNumber
	<primitive: 6>
	^super >= aNumber!
= aNumber
	<primitive: 7>
	^super = aNumber!
~= aNumber
	<primitive: 8>
	^(super = aNumber) not! !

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
	^super bitShift: anInteger! !

!SmallInteger methodsFor: 'digits'!
digitAt: index
	"The index-th byte, from the least significant, of the receiver's
	magnitude. Negative numbers are divided towards zero, never negated:
	the smallest SmallInteger has no positive SmallInteger to become."
	| n |
	self < 0 ifFalse: [^(self bitShift: (1 - index) * 8) bitAnd: 255].
	n := self.
	index - 1 timesRepeat: [n := n quo: 256].
	^(n rem: 256) abs!
digitLength
	4 to: 1 by: -1 do: [:i | (self digitAt: i) = 0 ifFalse: [^i]].
	^0!
normalize
	^self! !

!Integer methodsFor: 'arithmetic'!
+ aNumber
	aNumber isInteger ifFalse: [^self retry: #+ coercing: aNumber].
	self negative == aNumber negative ifTrue: [^(self digitAdd: aNumber) normalize].
	^(self digitSubtract: aNumber) normalize!
- aNumber
	aNumber isInteger ifFalse: [^self retry: #- coercing: aNumber].
	self negative == aNumber negative ifTrue: [^(self digitSubtract: aNumber) normalize].
	^(self digitAdd: aNumber) normalize!
* aNumber
	aNumber isInteger ifFalse: [^self retry: #* coercing: aNumber].
	^(self digitMultiply: aNumber negative: self negative ~~ aNumber negative) normalize!
quo: aNumber
	aNumber isInteger ifFalse: [^super quo: aNumber].
	^(self quoRem: aNumber) at: 1!
rem: aNumber
	aNumber isInteger ifFalse: [^super rem: aNumber].
	^(self quoRem: aNumber) at: 2!
// aNumber
	| q |
	aNumber isInteger ifFalse: [^super // aNumber].
	q := self quo: aNumber.
	(self negative ~~ aNumber negative and: [q * aNumber ~= self]) ifTrue: [^q - 1].
	^q!
\\ aNumber
	^self - (self // aNumber * aNumber)!
/ aNumber
	"An Integer if aNumber divides the receiver, else a Fraction."
	| qr |
	aNumber isInteger ifFalse: [^self retry: #/ coercing: aNumber].
	aNumber = 0 ifTrue: [^self error: 'division by zero'].
	qr := self quoRem: aNumber.
	(qr at: 2) = 0 ifTrue: [^qr at: 1].
	^(Fraction numerator: self denominator: aNumber) reduced!
negated
	^0 - self!
bitShift: anInteger
	anInteger > 0 ifTrue: [^self * (2 raisedTo: anInteger)].
	^self // (2 raisedTo: anInteger negated)! !

!Integer methodsFor: 'comparing'!
< aNumber
	aNumber isInteger ifFalse: [^self retry: #< coercing: aNumber].
	self negative == aNumber negative ifFalse: [^self negative].
	self negative ifTrue: [^(self digitCompare: aNumber) > 0].
	^(self digitCompare: aNumber) < 0!
> aNumber
	^aNumber < self!
<= aNumber
	^(aNumber < self) not!
>= aNumber
	^(self < aNumber) not!
= aNumber
	aNumber isNumber ifFalse: [^false].
	aNumber isInteger ifFalse: [^self retry: #= coercing: aNumber].
	^self negative == aNumber negative and: [(self digitCompare: aNumber) = 0]! !

!Integer methodsFor: 'private'!
digitAdd: anInteger
	"The sum of the magnitudes, with the receiver's sign."
	| len result carry sum |
	len := (self digitLength max: anInteger digitLength) + 1.
	result := (self negative ifTrue: [LargeNegativeInteger] ifFalse: [LargePositiveInteger]) new: len.
	carry := 0.
	1 to: len do: [:i |
		sum := (self digitAt: i) + (anInteger digitAt: i) + carry.
		result digitAt: i put: (sum bitAnd: 255).
		carry := sum bitShift: -8].
	^result!
digitSubtract: anInteger
	"The difference of the magnitudes, the smaller from the larger, with
	the receiver's sign if its magnitude is the larger, else the other."
	| big small negative result borrow diff |
	(self digitCompare: anInteger) >= 0
		ifTrue: [big := self. small := anInteger. negative := self negative]
		ifFalse: [big := anInteger. small := self. negative := self negative not].
	result := (negative ifTrue: [LargeNegativeInteger] ifFalse: [LargePositiveInteger]) new: big digitLength.
	borrow := 0.
	1 to: big digitLength do: [:i |
		diff := (big digitAt: i) - (small digitAt: i) - borrow.
		diff < 0
			ifTrue: [diff := diff + 256. borrow := 1]
			ifFalse: [borrow := 0].
		result digitAt: i put: diff].
	^result!
digitMultiply: anInteger negative: negative
	| la lb result carry t k |
	la := self digitLength.
	lb := anInteger digitLength.
	result := (negative ifTrue: [LargeNegativeInteger] ifFalse: [LargePositiveInteger]) new: la + lb.
	1 to: la do: [:i |
		carry := 0.
		1 to: lb do: [:j |
			k := i + j - 1.
			t := (self digitAt: i) * (anInteger digitAt: j) + (result digitAt: k) + carry.
			result digitAt: k put: (t bitAnd: 255).
			carry := t bitShift: -8].
		k := i + lb.
		[carry > 0] whileTrue: [
			t := (result digitAt: k) + carry.
			result digitAt: k put: (t bitAnd: 255).
			carry := t bitShift: -8.
			k := k + 1]].
	^result!
digitCompare: anInteger
	"Compare the magnitudes: -1, 0 or 1."
	| a b |
	(self digitLength max: anInteger digitLength) to: 1 by: -1 do: [:i |
		a := self digitAt: i.
		b := anInteger digitAt: i.
		a = b ifFalse: [^a < b ifTrue: [-1] ifFalse: [1]]].
	^0!
quoRem: anInteger
	"The quotient truncated towards zero, and the remainder, by long
	division a bit at a time."
	| a b q r |
	anInteger isInteger ifFalse: [^self arithmeticFailed: #quo: with: anInteger].
	anInteger = 0 ifTrue: [^self error: 'division by zero'].
	a := self abs.
	b := anInteger abs.
	q := LargePositiveInteger new: a digitLength.
	r := 0.
	a digitLength to: 1 by: -1 do: [:i |
		7 to: 0 by: -1 do: [:bit |
			r := r * 2 + (((a digitAt: i) bitShift: 0 - bit) bitAnd: 1).
			r >= b ifTrue: [
				r := r - b.
				q digitAt: i put: ((q digitAt: i) bitOr: (1 bitShift: bit))]]].
	q := q normalize.
	self negative ~~ anInteger negative ifTrue: [q := q negated].
	self negative ifTrue: [r := r negated].
	^Array with: q with: r! !

!LargePositiveInteger class methodsFor: 'instance creation'!
new: length
	^self basicNew: length! !

!LargePositiveInteger methodsFor: 'digits'!
digitAt: index
	index > self basicSize ifTrue: [^0].
	^self basicAt: index!
digitAt: index put: aByte
	^self basicAt: index put: aByte!
digitLength
	self basicSize to: 1 by: -1 do: [:i | (self basicAt: i) = 0 ifFalse: [^i]].
	^0!
normalize
	"A SmallInteger, if the receiver fits in one."
	| len value |
	len := self digitLength.
	len = 0 ifTrue: [^0].
	len > 4 ifTrue: [^self].
	len = 4 ifTrue: [
		(self digitAt: 4) > 64 ifTrue: [^self].
		((self digitAt: 4) = 64 and: [self negative not or: [self digitLength > 4
			or: [(self digitAt: 1) + (self digitAt: 2) + (self digitAt: 3) > 0]]]) ifTrue: [^self]].
	value := 0.
	len to: 1 by: -1 do: [:i |
		value := self negative
			ifTrue: [value * 256 - (self digitAt: i)]
			ifFalse: [value * 256 + (self digitAt: i)]].
	^value! !

!LargePositiveInteger methodsFor: 'arithmetic'!
negated
	| result |
	result := (self negative ifTrue: [LargePositiveInteger] ifFalse: [LargeNegativeInteger]) new: self basicSize.
	1 to: self basicSize do: [:i | result digitAt: i put: (self digitAt: i)].
	^result normalize!
abs
	^self negative ifTrue: [self negated] ifFalse: [self]! !

!LargePositiveInteger methodsFor: 'coercing'!
generality
	^40! !

!LargePositiveInteger methodsFor: 'testing'!
negative
	^false! !

!LargePositiveInteger methodsFor: 'comparing'!
hash
	| h |
	h := 0.
	1 to: self digitLength do: [:i | h := (h bitAnd: 16r7FFFFF) * 31 + (self digitAt: i)].
	^h! !

!LargePositiveInteger methodsFor: 'printing'!
printString
	^self printString: 10! !

!LargeNegativeInteger methodsFor: 'testing'!
negative
	^true! !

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

!Time class methodsFor: 'instance creation'!
now
	"The time of day, where the person at the computer is."
	^self fromSeconds: self secondsOfDay!
fromSeconds: anInteger
	^self new setSeconds: anInteger \\ 86400!
secondsOfDay
	"Seconds since midnight, local time, from the host."
	<primitive: 156>
	^0! !

!Time methodsFor: 'accessing'!
hours
	^seconds // 3600!
minutes
	^seconds \\ 3600 // 60!
seconds
	^seconds \\ 60!
asSeconds
	^seconds! !

!Time methodsFor: 'comparing'!
< aTime
	^seconds < aTime asSeconds!
= aTime
	^(aTime isKindOf: Time) and: [seconds = aTime asSeconds]!
hash
	^seconds! !

!Time methodsFor: 'printing'!
printString
	^(self twoDigits: self hours) , ':' , (self twoDigits: self minutes) , ':' , (self twoDigits: self seconds)! !

!Time methodsFor: 'private'!
setSeconds: anInteger
	seconds := anInteger!
twoDigits: anInteger
	anInteger < 10 ifTrue: [^'0' , anInteger printString].
	^anInteger printString! !

!SmallInteger methodsFor: 'copying'!
shallowCopy
	^self! !

!Character methodsFor: 'copying'!
shallowCopy
	"There is one of each Character."
	^self! !
